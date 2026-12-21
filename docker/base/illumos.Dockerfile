# syntax=docker/dockerfile:1
# SPDX-License-Identifier: Apache-2.0 OR MIT

# Refs:
# - https://github.com/rust-lang/rust/blob/57dc51ee0d820dddb830ae2d56aab10c847a2388/src/ci/docker/scripts/illumos-toolchain.sh
# - https://github.com/illumos/sysroot

ARG UBUNTU_VERSION=24.04

# https://github.com/illumos/sysroot/releases
ARG SYSROOT_VERSION=20210501-e0b4275f34-v0
# Match the GCC target used by rust-lang/rust for illumos.
ARG SOLARIS_VERSION=2.10
# https://ftp.gnu.org/gnu/binutils
ARG BINUTILS_VERSION=2.40
# https://ftp.gnu.org/gnu/gcc
ARG GCC_VERSION=8.5.0

FROM ghcr.io/taiki-e/downloader AS binutils-src
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG BINUTILS_VERSION
RUN mkdir -p -- /binutils-src
RUN curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://ftp.gnu.org/gnu/binutils/binutils-${BINUTILS_VERSION}.tar.xz" \
        | tar xJf - --strip-components 1 -C /binutils-src
FROM ghcr.io/taiki-e/downloader AS gcc-src
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG GCC_VERSION
RUN mkdir -p -- /gcc-src
RUN curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://ftp.gnu.org/gnu/gcc/gcc-${GCC_VERSION}/gcc-${GCC_VERSION}.tar.xz" \
        | tar xJf - --strip-components 1 -C /gcc-src

FROM ghcr.io/taiki-e/downloader AS sysroot
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG SYSROOT_VERSION
RUN mkdir -p -- /sysroot
RUN <<EOF
curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://ci-mirrors.rust-lang.org/rustc/illumos-sysroot-i386-${SYSROOT_VERSION}.tar.gz" -o /sysroot.tar.gz
sha256sum -c - <<<"28d8f4f6d84331ff1e99ac3d68b917cf8174897a5c00171c5e493253eb1587f6  /sysroot.tar.gz"
tar xf /sysroot.tar.gz -C /sysroot
EOF

FROM ghcr.io/taiki-e/build-base:ubuntu-"${UBUNTU_VERSION}"-slim AS builder
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get -o Acquire::Retries=10 update -qq && apt-get -o Acquire::Retries=10 -o Dpkg::Use-Pty=0 install -y --no-install-recommends \
    libgmp-dev \
    libmpc-dev \
    libmpfr-dev

ARG RUST_TARGET
ARG TOOLCHAIN_DIR="/${RUST_TARGET}"
ARG SYSROOT_DIR="${TOOLCHAIN_DIR}/${RUST_TARGET}"
RUN mkdir -p -- "${TOOLCHAIN_DIR}"
ARG SOLARIS_VERSION
RUN <<EOF
cc_target=x86_64-pc-solaris${SOLARIS_VERSION}
printf '%s\n' "${cc_target}" >/CC_TARGET
CDPATH='' cd -P -- "${TOOLCHAIN_DIR}"
mkdir -p -- "${cc_target}"
ln -s -- "${cc_target}" "${RUST_TARGET}"
EOF

RUN --mount=type=bind,from=binutils-src,source=/binutils-src,target=/tmp/binutils-src \
    --mount=type=bind,source=./build-binutils.sh,target=/tmp/build-binutils.sh \
    CC_TARGET="$(</CC_TARGET)" /tmp/build-binutils.sh

COPY --from=sysroot /sysroot/. "${SYSROOT_DIR}"

ARG GCC_VERSION
# https://gcc.gnu.org/install/configure.html
RUN --mount=type=bind,from=gcc-src,source=/gcc-src,target=/tmp/gcc-src <<EOF
export CFLAGS="-g0 -O2 -fPIC"
export CXXFLAGS="-g0 -O2 -fPIC"
export CFLAGS_FOR_TARGET="-g1 -O2 -fPIC"
export CXXFLAGS_FOR_TARGET="-g1 -O2 -fPIC"
export CC="gcc -static --static"
export CXX="g++ -static --static"
export LDFLAGS="-s -static --static"
mkdir -p -- /tmp/gcc-build
CDPATH='' cd -P -- /tmp/gcc-build
set +C
/tmp/gcc-src/configure \
    --prefix="${TOOLCHAIN_DIR}" \
    --target="$(</CC_TARGET)" \
    --with-sysroot="${SYSROOT_DIR}" \
    --with-debug-prefix-map="${PWD}"= \
    --with-gnu-as \
    --with-gnu-ld \
    --disable-bootstrap \
    --disable-libada \
    --disable-libcilkrts \
    --disable-libgomp \
    --disable-libquadmath \
    --disable-libquadmath-support \
    --disable-libsanitizer \
    --disable-libssp \
    --disable-libvtv \
    --disable-multilib \
    --disable-nls \
    --disable-shared \
    --enable-languages=c,c++,fortran \
    --enable-tls \
    &>build.log || (tail <build.log -5000 && exit 1)
make -j"$(nproc)" &>build.log || (tail <build.log -5000 && exit 1)
make -p "${TOOLCHAIN_DIR}" &>build.log || (tail <build.log -5000 && exit 1)
make install &>build.log || (tail <build.log -5000 && exit 1)
EOF

RUN --mount=type=bind,source=./common.sh,target=/tmp/common.sh \
    /tmp/common.sh

FROM ubuntu:"${UBUNTU_VERSION}" AS final
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
COPY --from=builder /"${RUST_TARGET}" /"${RUST_TARGET}"
ENV PATH="/${RUST_TARGET}/bin:$PATH"
