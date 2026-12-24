#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
set -CeEuo pipefail
IFS=$'\n\t'
trap -- 's=$?; printf >&2 "%s\n" "${0##*/}:${LINENO}: \`${BASH_COMMAND}\` exit with ${s}"; exit ${s}' ERR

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

set -x

qemu_version=11.2.0-patched.1

dpkg_arch=$(dpkg --print-architecture)
case "${dpkg_arch##*-}" in
  arm64)
    host_arch=aarch64
    qemu_system_hash='8aeb26825c6a7b35417b7b7f2ac12eafc6b2c555664c2a990677e1ebba835d2a'
    qemu_user_hash='9c92d0d81e1ab1f9d2855d5767f492bc3180a5bb40ef33a23ed28925aaa80626'
    ;;
  amd64)
    host_arch=x86_64
    qemu_system_hash='ce97c7d9e7dc693ed8ab2427c113e8998ba7dc143ed19b89e66b9a378a5574d4'
    qemu_user_hash='6d665d18b966af494ab46a01ca644d032e936451985e54119cf343288c309188'
    ;;
  *) bail "unsupported host architecture '${dpkg_arch}'" ;;
esac

if [[ -n "${SYSTEM:-}" ]]; then
  retry curl --proto '=https' --tlsv1.2 -fsSL --retry 10 -o qemu-system.tar.zst \
    "https://github.com/taiki-e/qemu/releases/download/v${qemu_version}/qemu-system-${host_arch}-linux.tar.zst"
  sha256sum -c - >/dev/null <<<"${qemu_system_hash} *qemu-system.tar.zst"
  zstd -dc qemu-system.tar.zst | tar xf -
  cp -R -- qemu/. /usr/local/
  rm -rf -- ./qemu ./qemu-system.tar.zst
fi

if [[ -n "${USER:-}" ]]; then
  retry curl --proto '=https' --tlsv1.2 -fsSL --retry 10 -o qemu-user.tar.zst \
    "https://github.com/taiki-e/qemu/releases/download/v${qemu_version}/qemu-user-${host_arch}-linux.tar.zst"
  sha256sum -c - >/dev/null <<<"${qemu_user_hash} *qemu-user.tar.zst"
  zstd -dc qemu-user.tar.zst | tar xf -
  mkdir -p -- "${TOOLCHAIN_DIR}"/{bin,share/doc}
  mv -- qemu-user/bin/qemu-* "${TOOLCHAIN_DIR}"/bin/
  mv -- qemu-user/share/doc/qemu "${TOOLCHAIN_DIR}/share/doc/qemu-user"
  rm -rf -- ./qemu-user ./qemu-user.tar.zst
fi
