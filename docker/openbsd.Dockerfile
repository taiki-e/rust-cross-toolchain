# syntax=docker/dockerfile:1
# SPDX-License-Identifier: Apache-2.0 OR MIT

# Refs:
# - https://github.com/rust-lang/rust/blob/1.84.0/src/doc/rustc/src/platform-support/openbsd.md

ARG UBUNTU_VERSION=24.04

# See tools/build-docker.sh
ARG OPENBSD_VERSION
# https://ftp.gnu.org/gnu/binutils
ARG BINUTILS_VERSION=2.37

FROM ghcr.io/taiki-e/downloader AS binutils-src
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG BINUTILS_VERSION
RUN mkdir -p -- /binutils-src
RUN curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://ftp.gnu.org/gnu/binutils/binutils-${BINUTILS_VERSION}.tar.xz" \
        | tar xJf - --strip-components 1 -C /binutils-src

FROM ghcr.io/taiki-e/downloader AS sysroot
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG RUST_TARGET
ARG OPENBSD_VERSION
RUN mkdir -p -- /sysroot
# Download OpenBSD libraries and header files.
# https://cdn.openbsd.org/pub/OpenBSD
# https://www.openbsd.org/plat.html
RUN <<EOF
case "${RUST_TARGET}" in
    aarch64-*) openbsd_arch=arm64 ;;
    armv7-*) openbsd_arch=armv7 ;;
    i?86-*) openbsd_arch=i386 ;;
    mips64-*) openbsd_arch=octeon ;;
    powerpc-*) openbsd_arch=macppc ;;
    powerpc64-*) openbsd_arch=powerpc64 ;;
    riscv64*) openbsd_arch=riscv64 ;;
    sparc64-*) openbsd_arch=sparc64 ;;
    x86_64*) openbsd_arch=amd64 ;;
    *) printf >&2 'unrecognized target %s\n' "'${RUST_TARGET}'" && exit 1 ;;
esac
curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://cdn.openbsd.org/pub/OpenBSD/${OPENBSD_VERSION}/${openbsd_arch}/base${OPENBSD_VERSION/./}.tgz" \
    | tar xzf - -C /sysroot ./usr/include ./usr/lib
curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://cdn.openbsd.org/pub/OpenBSD/${OPENBSD_VERSION}/${openbsd_arch}/comp${OPENBSD_VERSION/./}.tgz" \
    | tar xzf - -C /sysroot ./usr/include ./usr/lib
EOF

FROM ghcr.io/taiki-e/build-base:ubuntu-"${UBUNTU_VERSION}" AS builder
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
ARG TOOLCHAIN_DIR="/${RUST_TARGET}"
ARG SYSROOT_DIR="${TOOLCHAIN_DIR}/${RUST_TARGET}"
RUN mkdir -p -- "${TOOLCHAIN_DIR}"
ARG OPENBSD_VERSION
RUN <<EOF
case "${RUST_TARGET}" in
    riscv??gc-*) cc_target="${RUST_TARGET/gc/}${OPENBSD_VERSION}" ;;
    *) cc_target="${RUST_TARGET}${OPENBSD_VERSION}" ;;
esac
printf '%s\n' "${cc_target}" >/CC_TARGET
CDPATH='' cd -P -- "${TOOLCHAIN_DIR}"
mkdir -p -- "${cc_target}"
ln -s -- "${cc_target}" "${RUST_TARGET}"
EOF

COPY --from=sysroot /sysroot/. "${SYSROOT_DIR}"

RUN --mount=type=bind,source=./clang-cross.sh,target=/tmp/clang-cross.sh <<EOF
# OpenBSD ships only versioned shared libraries. Without .so links,
# LLD picks libc.a even when building a dynamic executable.
for lib in "${SYSROOT_DIR}"/usr/lib/lib*.so.[0-9]*; do
    ln -s -- "${lib##*/}" "${lib%.so.*}.so"
done
COMMON_FLAGS="-fuse-ld=lld -L\"\${toolchain_dir}\"/${RUST_TARGET}/usr/lib" \
    /tmp/clang-cross.sh
EOF

FROM ghcr.io/taiki-e/build-base:ubuntu-26.04 AS test-base
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
RUN --mount=type=bind,source=./test-base.sh,target=/tmp/test-base.sh \
    /tmp/test-base.sh
ARG RUST_TARGET
RUN --mount=type=bind,source=./test-base,target=/test-base \
    /test-base/target.sh
COPY /test /test

FROM test-base AS test-relocated
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
COPY --from=builder /"${RUST_TARGET}"/. /usr/local/
RUN /test/test.sh clang
RUN printf '' >/DONE

FROM test-base AS test
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
COPY --from=builder /"${RUST_TARGET}" /"${RUST_TARGET}"
ENV PATH="/${RUST_TARGET}/bin:$PATH"
ARG HOST_LIBC
RUN /test/check.sh
RUN /test/test.sh clang
# COPY --from=test-relocated /DONE /

FROM ubuntu:"${UBUNTU_VERSION}" AS final
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
COPY --from=test /"${RUST_TARGET}" /"${RUST_TARGET}"
ENV PATH="/${RUST_TARGET}/bin:$PATH"
