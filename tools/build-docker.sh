#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
set -CeEuo pipefail
IFS=$'\n\t'
trap -- 's=$?; printf >&2 "%s\n" "${0##*/}:${LINENO}: \`${BASH_COMMAND}\` exit with ${s}"; exit ${s}' ERR
CDPATH='' cd -P -- "$(dirname -- "$0")"/..

# USAGE:
#    ./tools/build-docker.sh [TARGET]...

x() {
  if [[ -n "${dry_run}" ]]; then
    (
      IFS=' '
      printf '+ %s\n' "$*"
    )
  else
    (
      set -x
      "$@"
    )
  fi
}
retry() {
  for i in {1..10}; do
    if "$@"; then
      return 0
    else
      sleep "${i}"
    fi
  done
  "$@"
}
bail() {
  printf >&2 'error: %s\n' "$*"
  exit 1
}

if [[ "${1:-}" == "-"* ]]; then
  cat <<EOF
USAGE:
    $0 [TARGET]...
EOF
  exit 1
fi
# shellcheck source-path=SCRIPTDIR/..
. tools/target-list-shared.sh
dry_run=''
if [[ $# -gt 0 ]]; then
  targets=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run) dry_run=1 ;;
      -*) bail "unknown argument '$1'" ;;
      linux-gnu) targets+=(${linux_gnu_targets[@]+"${linux_gnu_targets[@]}"}) ;;
      linux-musl) targets+=(${linux_musl_targets[@]+"${linux_musl_targets[@]}"}) ;;
      linux-uclibc) targets+=(${linux_uclibc_targets[@]+"${linux_uclibc_targets[@]}"}) ;;
      android) targets+=(${android_targets[@]+"${android_targets[@]}"}) ;;
      macos) targets+=(${macos_targets[@]+"${macos_targets[@]}"}) ;;
      ios) targets+=(${ios_targets[@]+"${ios_targets[@]}"}) ;;
      tvos) targets+=(${tvos_targets[@]+"${tvos_targets[@]}"}) ;;
      watchos) targets+=(${watchos_targets[@]+"${watchos_targets[@]}"}) ;;
      visionos) targets+=(${visionos_targets[@]+"${visionos_targets[@]}"}) ;;
      freebsd) targets+=(${freebsd_targets[@]+"${freebsd_targets[@]}"}) ;;
      netbsd) targets+=(${netbsd_targets[@]+"${netbsd_targets[@]}"}) ;;
      openbsd) targets+=(${openbsd_targets[@]+"${openbsd_targets[@]}"}) ;;
      dragonfly) targets+=(${dragonfly_targets[@]+"${dragonfly_targets[@]}"}) ;;
      solaris) targets+=(${solaris_targets[@]+"${solaris_targets[@]}"}) ;;
      illumos) targets+=(${illumos_targets[@]+"${illumos_targets[@]}"}) ;;
      windows-msvc) targets+=(${windows_msvc_targets[@]+"${windows_msvc_targets[@]}"}) ;;
      windows-gnu) targets+=(${windows_gnu_targets[@]+"${windows_gnu_targets[@]}"}) ;;
      wasi) targets+=(${wasi_targets[@]+"${wasi_targets[@]}"}) ;;
      emscripten) targets+=(${emscripten_targets[@]+"${emscripten_targets[@]}"}) ;;
      redox) targets+=(${redox_targets[@]+"${redox_targets[@]}"}) ;;
      fuchsia) targets+=(${fuchsia_targets[@]+"${fuchsia_targets[@]}"}) ;;
      none) targets+=(${none_targets[@]+"${none_targets[@]}"}) ;;
      *) targets+=("$1") ;;
    esac
    shift
  done
fi
if [[ ${#targets[@]} -eq 0 ]]; then
  bail "no target to build"
fi

export DOCKER_BUILDKIT=1
export BUILDKIT_STEP_LOG_MAX_SIZE=10485760

owner="${OWNER:-taiki-e}"
repository="ghcr.io/${owner}/rust-cross-toolchain"
revision=$(git rev-parse HEAD)
arch="${HOST_ARCH:-"$(uname -m)"}"
case "${arch}" in
  x86_64 | x86-64 | x64 | amd64)
    arch=x86_64
    docker_arch=amd64
    platform=linux/amd64
    ;;
  aarch64 | arm64)
    arch=aarch64
    docker_arch=arm64v8
    platform=linux/arm64/v8
    ;;
  *) bail "unsupported host architecture '${arch}'" ;;
esac
time=$(date -u '+%Y-%m-%d-%H-%M-%S')

github_tag="dev"
is_release=''
if [[ "${GITHUB_REF_TYPE:-}" == "tag" ]]; then
  github_tag="${GITHUB_REF_NAME}"
  is_release=1
fi

__build() {
  local tag="$1"
  shift

  if [[ -n "${PUSH_TO_GHCR:-}" ]]; then
    x docker buildx build --provenance=false --push "$@" || (printf 'info: build log saved at %s\n' "${log_dir}/build-docker-${time}.log" && exit 1)
    x retry docker pull "${tag}"
    x docker history "${tag}"
  else
    x docker buildx build --provenance=false --load "$@" || (printf 'info: build log saved at %s\n' "${log_dir}/build-docker-${time}.log" && exit 1)
    x docker history "${tag}"
  fi
}

host_libc() {
  awk -F ' *[|] *' -v target="$1" -v arch="${arch}" '
    /^### / { platform = "" }
    $2 == "libc" || $2 == "target" { column = $(NF - 1) == "host" ? NF - 1 : 0; next }
    column && /^\| / && $2 !~ /^[-`]/ { platform = $column }
    index($2, "`" target "`") == 1 || index($0, "- `" target "`") == 1 {
      host = column && /^\|/ ? $column : platform
      n = split(host, entries, " / ")
      for (i = 1; i <= n; i++) {
        if (entries[i] == "Linux (any arch, any libc)") {
          print "any libc"
        } else if (split(entries[i], parts, / Linux \(/) == 2 &&
                   index("/" parts[1] "/", "/" arch "/") && sub(/\)$/, "", parts[2])) {
          print parts[2]
        }
      }
    }
  ' README.md
}

build() {
  local base="$1"
  local target="$2"
  shift
  shift

  local dockerfile="docker/${base}.Dockerfile"
  local libc
  libc=$(host_libc "${target}")
  if [[ -z "${libc}" || "${libc}" == *$'\n'* ]]; then
    bail "expected one host libc requirement in README.md for ${target} on ${arch}"
  fi
  local build_args=(
    # https://specs.opencontainers.org/image-spec/annotations/
    --label "org.opencontainers.image.source=https://github.com/${owner}/rust-cross-toolchain"
    --label "org.opencontainers.image.revision=${revision}"
    --label "org.opencontainers.image.documentation=https://github.com/${owner}/rust-cross-toolchain/blob/${revision}/README.md"
    --file "${dockerfile}" docker/
    --platform "${platform}"
    --build-arg "RUST_TARGET=${target}"
    --build-arg "HOST_ARCH=${docker_arch}"
    --build-arg "HOST_LIBC=${libc}"
  )
  local tag="${repository}:${target}"
  log_dir="tmp/log/${base}/${target}"
  if [[ -n "${1:-}" ]] && [[ "${1:-}" != "--"* ]]; then
    local sys_version="$1"
    local default_sys_version="$2"
    shift
    shift
    if [[ "${sys_version}" == "${default_sys_version}" ]]; then
      if [[ -n "${is_release}" ]]; then
        build_args+=(--tag "${tag}-${docker_arch}")
      fi
      build_args+=(--tag "${tag}-${github_tag}-${docker_arch}")
    fi
    tag+="${sys_version}"
    log_dir+="${sys_version}"
  fi
  if [[ -n "${is_release}" ]]; then
    build_args+=(--tag "${tag}-${docker_arch}")
  fi
  tag+="-${github_tag}-${docker_arch}"
  build_args+=(--tag "${tag}")

  mkdir -p -- "${log_dir}"
  __build "${tag}" "${build_args[@]}" "$@" 2>&1 | tee -- "${log_dir}/build-docker-${time}.log"
  printf 'info: build log saved at %s\n' "${log_dir}/build-docker-${time}.log"
}

for target in "${targets[@]}"; do
  # NB: When updating this, the reminder to update tools/update-manifest.sh.
  case "${target}" in
    *-linux-gnu*)
      ubuntu_version=18.04
      case "${target}" in
        # aarch64_be-*|armeb-*|arm-*hf|csky-*|loongarch64-*|riscv32*: Toolchains for these targets are not available on non-x86_64 host.
        # powerpc64-*|powerpc-*spe: gcc-(powerpc64-linux-gnu|powerpc-linux-gnuspe) for arm64 host is not available on 24.04.
        aarch64_be-* | armeb-* | arm-*hf | csky-* | loongarch64-* | riscv32* | powerpc64-* | powerpc-*spe)
          case "${arch}" in
            x86_64) ;;
            *) continue ;;
          esac
          case "${target}" in
            powerpc*) ;;
            *) ubuntu_version=24.04 ;;
          esac
          ;;
      esac
      case "${target}" in
        # old file command doesn't support csky/loongarch64
        csky-* | loongarch64-*) ubuntu_version=22.04 ;;
      esac
      case "${arch}" in
        # Note: gcc-powerpc-linux-gnuspe is not available in ubuntu 20.04 because GCC 9 removed support for this target: https://gcc.gnu.org/gcc-8/changes.html.
        x86_64)
          case "${target}" in
            # g++-mipsisa(32|64)r6(el)-linux-gnu(abi64) is not available in ubuntu 18.04.
            mipsisa32r6* | mipsisa64r6*) ubuntu_version=20.04 ;;
          esac
          ;;
        aarch64)
          case "${target}" in
            # gcc-(mips|mipsel|mips64|mips64el|mipsisa32r6|mipsisa32r6el)-linux-gnu for arm64 host is available on ubuntu 21.04+.
            mips*) ubuntu_version=22.04 ;;
            # gcc-(powerpc|sparc64)-linux-gnu for arm64 host is available on ubuntu 23.10+.
            powerpc-* | sparc-* | sparc64-*) ubuntu_version=24.04 ;;
          esac
          ;;
      esac
      build "linux-gnu" "${target}" \
        --build-arg "DISTRO_VERSION=${ubuntu_version}"
      ;;
    *-linux-musl*)
      if [[ -n "${MUSL_VERSION:-}" ]]; then
        musl_versions=("${MUSL_VERSION}")
      else
        # https://musl.libc.org/releases.html
        # https://github.com/rust-lang/libc/issues/1848
        # NB: When updating this, the reminder to update docker/base/build-docker.sh and README.md.
        musl_versions=("1.2")
      fi
      default_musl_version="1.2"
      for musl_version in "${musl_versions[@]}"; do
        build "linux-musl" "${target}" "${musl_version}" "${default_musl_version}" \
          --build-arg "MUSL_VERSION=${musl_version}"
      done
      ;;
    *-linux-uclibc*) build "linux-uclibc" "${target}" ;;
    *-android*)
      # https://github.com/rust-lang/rust/blob/1.81.0/src/ci/docker/host-x86_64/dist-android/Dockerfile#L9
      # TODO: updated in Rust 1.82 https://github.com/rust-lang/rust/commit/8bf9aeaa80fcb9d30fa2dfab85f323d38ea9c6f2
      # NB: When updating this, the reminder to update tools/docker-manifest.sh and README.md.
      default_ndk_version="r25b"
      case "${target}" in
        # https://github.com/google/android-riscv64/commit/304c0c5ba6a2552fe17f6460ab27aaf4fabfe1aa
        riscv64*) default_ndk_version="r27-beta1" ;;
      esac
      ndk_version="${NDK_VERSION:-"${default_ndk_version}"}"
      build "android" "${target}" "${ndk_version}" "${default_ndk_version}" \
        --build-arg "NDK_VERSION=${ndk_version}"
      ;;
    *-freebsd*)
      if [[ -n "${FREEBSD_VERSION:-}" ]]; then
        freebsd_versions=("${FREEBSD_VERSION}")
      else
        # FreeBSD have binary compatibility with previous releases.
        # Therefore, the default is the minimum supported version.
        # However, we don't support old FreeBSD for the following targets:
        # - powerpc,powerpc64: FreeBSD 12 uses GCC instead of Clang.
        # - powerpc64le,riscv64: available on FreeBSD 13+.
        # See also https://www.freebsd.org/releases/13.0R/announce.
        #
        # Supported releases: https://www.freebsd.org/security/#sup
        # FreeBSD 11 was EoL on 2021-09-30.
        # FreeBSD 12 was EoL on 2023-12-31.
        # FreeBSD 13 was EoL on 2026-04-30.
        # https://www.freebsd.org/security/unsupported
        # https://endoflife.date/freebsd
        # NB: When updating this, the reminder to update tools/docker-manifest.sh and README.md.
        freebsd_versions=("14.5")
        case "${target}" in
          i?86-* | powerpc-*) ;; # FreeBSD 15 dropped 32-bit targets other than armv7.
          *) freebsd_versions+=("15.1") ;;
        esac
      fi
      default_freebsd_version=14
      for freebsd_version in "${freebsd_versions[@]}"; do
        build "freebsd" "${target}" "${freebsd_version%%.*}" "${default_freebsd_version}" \
          --build-arg "FREEBSD_VERSION=${freebsd_version}"
      done
      ;;
    *-netbsd*)
      if [[ -n "${NETBSD_VERSION:-}" ]]; then
        netbsd_versions=("${NETBSD_VERSION}")
      elif [[ "${target}" == riscv64* ]]; then
        netbsd_versions=("11")
      else
        # NetBSD have binary compatibility with previous releases.
        # Therefore, the default is the minimum supported version.
        # However, we cannot support old NetBSD for the following targets:
        # - aarch64: available on NetBSD 9+ https://www.netbsd.org/releases/formal-9/NetBSD-9.0.html
        # - aarch64_be: available on NetBSD 10+ https://www.netbsd.org/releases/formal-10/NetBSD-10.0.html
        #
        # Supported releases: https://www.netbsd.org/releases
        # NetBSD 7 was EoL on 2020-06-30.
        # NetBSD 8 was EoL on 2024-04-28.
        # NetBSD 9 was EoL on 2026-08-31.
        # https://www.netbsd.org/releases/formal.html
        # https://endoflife.date/netbsd
        # NB: When updating this, the reminder to update docker/base/build-docker.sh, tools/docker-manifest.sh, and README.md.
        netbsd_versions=("10" "11")
      fi
      case "${target}" in
        riscv64*) default_netbsd_version=11 ;;
        *) default_netbsd_version=10 ;;
      esac
      for netbsd_version in "${netbsd_versions[@]}"; do
        build "netbsd" "${target}" "${netbsd_version%%.*}" "${default_netbsd_version}" \
          --build-arg "NETBSD_VERSION=${netbsd_version}"
      done
      ;;
    *-openbsd*)
      if [[ -n "${OPENBSD_VERSION:-}" ]]; then
        openbsd_versions=("${OPENBSD_VERSION}")
      else
        # OpenBSD does not have binary compatibility with previous releases.
        # For now, we select the oldest supported version as default version.
        # https://github.com/rust-lang/libc/issues/570
        # https://github.com/golang/go/issues/15227
        # https://github.com/golang/go/wiki/OpenBSD
        # https://github.com/golang/go/wiki/MinimumRequirements#openbsd
        # The latest two releases are supported.
        # https://www.openbsd.org/faq/faq5.html#Flavors
        # https://en.wikipedia.org/wiki/OpenBSD#Releases
        # https://endoflife.date/openbsd
        # NB: When updating this, the reminder to update tools/docker-manifest.sh and README.md.
        # Since nightly-2026-11-05 (https://github.com/rust-lang/rust/pull/163393),
        # std requires getexecpath(3), introduced in OpenBSD 8.0.
        openbsd_versions=("8.0")
      fi
      default_openbsd_version="8.0"
      for openbsd_version in "${openbsd_versions[@]}"; do
        build "openbsd" "${target}" "${openbsd_version}" "${default_openbsd_version}" \
          --build-arg "OPENBSD_VERSION=${openbsd_version}"
      done
      ;;
    *-dragonfly*)
      # https://mirror-master.dragonflybsd.org/iso-images
      # NB: When updating this, the reminder to update tools/docker-manifest.sh and README.md.
      dragonfly_version="${DRAGONFLY_VERSION:-"6.4.2"}"
      default_dragonfly_version="6"
      build "dragonfly" "${target}" "${dragonfly_version%%.*}" "${default_dragonfly_version}" \
        --build-arg "DRAGONFLY_VERSION=${dragonfly_version}"
      ;;
    *-solaris*) build "solaris" "${target}" ;;
    *-illumos*) build "illumos" "${target}" ;;
    *-redox*) build "redox" "${target}" ;;
    *-fuchsia*) build "fuchsia" "${target}" ;;
    *-wasi*) build "wasi" "${target}" ;;
    *-emscripten*)
      case "${arch}" in
        aarch64) build "emscripten" "${target}" --build-arg "HOST_SUFFIX=-arm64" ;;
        *) build "emscripten" "${target}" ;;
      esac
      ;;
    *-windows-gnu*)
      case "${target}" in
        *-gnullvm*) build "windows-gnullvm" "${target}" ;;
        *) build "windows-gnu" "${target}" ;;
      esac
      ;;
    *-none*)
      case "${target}" in
        riscv*)
          # Toolchains for these targets are not available on non-x86_64 host.
          case "${arch}" in
            x86_64) ;;
            *) continue ;;
          esac
          ;;
      esac
      build "none" "${target}"
      ;;
    *) bail "unrecognized target '${target}'" ;;
  esac
done

x docker images "${repository}"
