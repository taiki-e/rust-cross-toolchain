#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
set -CeEuo pipefail
IFS=$'\n\t'
trap -- 's=$?; printf >&2 "%s\n" "${0##*/}:${LINENO}: \`${BASH_COMMAND}\` exit with ${s}"; exit ${s}' ERR
CDPATH='' cd -P -- "$(dirname -- "$0")"/../..

# USAGE:
#    ./docker/base/build-docker.sh <TARGET>

x() {
  (
    set -x
    "$@"
  )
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

if [[ "${1:-}" == "-"* ]] || [[ $# -ne 1 ]]; then
  cat <<EOF
USAGE:
    $0 <TARGET>
EOF
  exit 1
fi
target="$1"

export DOCKER_BUILDKIT=1
export BUILDKIT_STEP_LOG_MAX_SIZE=10485760

owner="${OWNER:-taiki-e}"
repository="ghcr.io/${owner}/rust-cross-toolchain"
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
  *) bail "unsupported architecture '${arch}'" ;;
esac
time=$(date -u '+%Y-%m-%d-%H-%M-%S')

github_tag="dev"
if [[ "${GITHUB_REF_TYPE:-}" == "tag" ]]; then
  github_tag="${GITHUB_REF_NAME#base-}"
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

build() {
  local base="$1"
  local target="$2"
  shift
  shift

  local dockerfile="docker/base/${base}.Dockerfile"
  local build_args=(
    --label "org.opencontainers.image.source=https://github.com/${owner}/rust-cross-toolchain"
    --label "org.opencontainers.image.revision=$(git rev-parse HEAD)"
    --file "${dockerfile}" docker/base
    --platform "${platform}"
    --build-arg "RUST_TARGET=${target}"
  )
  local tag="${repository}:${target}"
  log_dir="tmp/log/base/${base}/${target}"
  if [[ "${1:-}" =~ ^[0-9]+ ]]; then
    local sys_version="$1"
    shift
    tag+="${sys_version}"
    log_dir+="${sys_version}"
  fi
  tag+="-base-${github_tag}-${docker_arch}"
  build_args+=(--tag "${tag}")

  mkdir -p -- "${log_dir}"
  __build "${tag}" "${build_args[@]}" "$@" 2>&1 | tee -- "${log_dir}/build-docker-${time}.log"
  printf 'info: build log saved at %s\n' "${log_dir}/build-docker-${time}.log"
}

case "${target}" in
  hexagon-unknown-linux-musl)
    musl_version=1.2
    build "linux-musl-hexagon" "${target}" "${musl_version}"
    ;;
  *-linux-musl*)
    if [[ -n "${MUSL_VERSION:-}" ]]; then
      musl_versions=("${MUSL_VERSION}")
    else
      # NB: When updating this, the reminder to update tools/build-docker.sh.
      musl_versions=(
        "1.2.5"
      )
    fi
    for musl_version in "${musl_versions[@]}"; do
      build "linux-musl" "${target}" "${musl_version%.*}" \
        --build-arg "MUSL_VERSION=${musl_version}"
    done
    ;;
  *-netbsd*)
    if [[ -n "${NETBSD_VERSION:-}" ]]; then
      netbsd_versions=("${NETBSD_VERSION}")
    elif [[ "${target}" == riscv64gc-unknown-netbsd ]]; then
      netbsd_versions=("11.1")
    else
      # NB: When updating this, the reminder to update tools/build-docker.sh.
      netbsd_versions=("10.2" "11.1")
    fi
    for netbsd_version in "${netbsd_versions[@]}"; do
      if [[ "${target}" == riscv64gc-unknown-netbsd && "${netbsd_version%%.*}" -lt 11 ]]; then
        bail "${target} requires NetBSD 11 or later"
      fi
      build "netbsd" "${target}" "${netbsd_version%%.*}" \
        --build-arg "NETBSD_VERSION=${netbsd_version}"
    done
    ;;
  *-solaris*) build "solaris" "${target}" ;;
  *-illumos*) build "illumos" "${target}" ;;
  various)
    targets=(
      aarch64-none-elf
      arm-none-eabi
      riscv32-unknown-elf
      riscv64-unknown-elf
    )
    for target in "${targets[@]}"; do
      case "${target}" in
        riscv*)
          # Toolchains for these targets are not available on non-x86_64 host.
          case "${arch}" in
            x86_64) ;;
            *) continue ;;
          esac
          ;;
      esac
      build "various" "${target}" --build-arg "TARGET=${target}"
    done
    ;;
  *) bail "unrecognized target '${target}'" ;;
esac

x docker images "${repository}"
