#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
set -CeEuo pipefail
IFS=$'\n\t'
trap -- 's=$?; printf >&2 "%s\n" "${0##*/}:${LINENO}: \`${BASH_COMMAND}\` exit with ${s}"; exit ${s}' ERR

# Check the toolchain.
# This does not include building the source code and checking its output.

bail() {
  printf >&2 'error: %s\n' "$*"
  exit 1
}

# shellcheck disable=SC2016 # Match literal Markdown backticks.
glibc_re='^glibc ([0-9]+\.[0-9]+)\+(, ([0-9]+\.[0-9]+)\+ for (`[^`]+`( and `[^`]+`)*))?$'
if [[ -z "${HOST_LIBC:-}" ]]; then
  bail 'missing HOST_LIBC build argument (see tools/build-docker.sh)'
elif [[ "${HOST_LIBC}" == 'any libc' ]]; then
  host_glibc=''
elif [[ "${HOST_LIBC}" =~ ${glibc_re} ]]; then
  host_glibc="${BASH_REMATCH[1]}"
  tool_glibc="${BASH_REMATCH[3]:-}"
  tools="${BASH_REMATCH[4]:-}"
else
  bail "invalid host libc requirement in README.md: ${HOST_LIBC}"
fi

check_glibc() {
  local path="$1" required limit="${host_glibc}"
  # Read version needs. GLIBC_ABI_DT_RELR was introduced in glibc 2.36.
  required=$(LC_ALL=C readelf -VW "${path}" \
    | awk '
      $2 == "Name:" && $3 ~ /^GLIBC_[0-9.]+$/ { print substr($3, 7) }
      $2 == "Name:" && $3 == "GLIBC_ABI_DT_RELR" { print "2.36" }
    ' \
    | LC_ALL=C sort -Vu | tail -n 1)
  printf '%s: %s\n' "${path}" "${required}"
  if [[ -z "${required}" ]]; then
    return 0
  fi
  if [[ -z "${limit}" ]]; then
    bail "${path} requires glibc ${required}, but README.md specifies any libc"
  fi
  if [[ "${tools}" == *"\`${path##*/}\`"* ]]; then
    limit="${tool_glibc}"
  fi
  if ! dpkg --compare-versions "${required}" le "${limit}"; then
    bail "${path} requires glibc ${required}, but README.md specifies glibc ${limit}+"
  fi
}

set -x

toolchain_dir="/${RUST_TARGET}"

# In Ubuntu's binutils-* packages, ${toolchain}/${target}/bin/* are symlinks to ${toolchain}/bin/*.
if [[ -e "${toolchain_dir}/${RUST_TARGET}/bin" ]]; then
  pushd -- "${toolchain_dir}/${RUST_TARGET}/bin" >/dev/null
  set +x
  for path in "${toolchain_dir}/${RUST_TARGET}/bin"/*; do
    tool="${path##*/}"
    if [[ ! -L "${tool}" ]] && [[ -e ../../bin/"${RUST_TARGET}-${tool}" ]]; then
      ln -sf -- ../../bin/"${RUST_TARGET}-${tool}" "${tool}"
    fi
  done
  set -x
  popd >/dev/null
fi

# NB: Sync with base/common.sh
for bin_dir in "${toolchain_dir}/bin" "${toolchain_dir}/${RUST_TARGET}/bin"; do
  if [[ -e "${bin_dir}" ]]; then
    set +x
    for path in "${bin_dir}"/*; do
      file_info=$(file "${path}")
      if grep -Fq 'not stripped' <<<"${file_info}"; then
        strip "${path}"
      fi
      if grep -Fq 'dynamically linked' <<<"${file_info}"; then
        case "${RUST_TARGET}" in
          hexagon-unknown-linux-musl) ;;
          *-linux-musl* | *-solaris* | *-illumos*)
            printf '%s\n' "${file_info}"
            bail "binaries must be statically linked: ${path}"
            ;;
          *-freebsd* | *-openbsd*)
            case "${path}" in
              *clang | *clang++) ;; # symlink to host Clang
              *)
                printf '%s\n' "${file_info}"
                bail "binaries must be statically linked: ${path}"
                ;;
            esac
            ;;
        esac
        check_glibc "${path}"
      fi
    done
    set -x
    file "${bin_dir}"/*
  fi
done

du -h "${toolchain_dir}"

find "${toolchain_dir}" -name "${RUST_TARGET}*" | LC_ALL=C sort
find "${toolchain_dir}" -name 'libstdc++*'
find "${toolchain_dir}" -name 'libc++*'
find "${toolchain_dir}" -name 'pkgconfig'

for cc in "${RUST_TARGET}-gcc" "${RUST_TARGET}-g++" "${RUST_TARGET}-gfortran" "${RUST_TARGET}-clang" "${RUST_TARGET}-clang++" emcc; do
  if type -P "${cc}"; then
    "${cc}" --version
  fi
done
if [[ -e "${toolchain_dir}/bin/${RUST_TARGET}-clang" ]] && [[ ! -x "${toolchain_dir}/bin/${RUST_TARGET}-clang" ]]; then
  tail -n +1 "${toolchain_dir}/bin/${RUST_TARGET}-clang" "${toolchain_dir}/bin/${RUST_TARGET}-clang++"
fi
