#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
set -CeEuo pipefail
IFS=$'\n\t'
trap -- 's=$?; printf >&2 "%s\n" "${0##*/}:${LINENO}: \`${BASH_COMMAND}\` exit with ${s}"; exit ${s}' ERR

set -x

export CC="gcc -static --static"
export CXX="g++ -static --static"
export LDFLAGS="-s -static --static ${LDFLAGS:-}"

export CFLAGS="-g0 -O2 -fPIC ${CFLAGS:-}"
export CXXFLAGS="-g0 -O2 -fPIC ${CXXFLAGS:-}"

mkdir -p -- /tmp/binutils-build
CDPATH='' cd -P -- /tmp/binutils-build
set +C
/tmp/binutils-src/configure \
  --prefix="${TOOLCHAIN_DIR}" \
  --target="${CC_TARGET}" \
  --with-sysroot="${SYSROOT_DIR}" \
  --with-debug-prefix-map="${PWD}"= \
  --disable-nls \
  &>build.log || (tail <build.log -5000 && exit 1)
make -j"$(nproc)" &>build.log || (tail <build.log -5000 && exit 1)
make -p "${TOOLCHAIN_DIR}" &>build.log || (tail <build.log -5000 && exit 1)
make install &>build.log || (tail <build.log -5000 && exit 1)
