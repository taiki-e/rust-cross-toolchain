# syntax=docker/dockerfile:1
# SPDX-License-Identifier: Apache-2.0 OR MIT

# Refs:
# - https://github.com/rust-lang/rust/blob/8ae7ca0a51be90c1cd330b90fb331f7c77538d80/src/ci/docker/scripts/solaris-toolchain.sh

ARG UBUNTU_VERSION=24.04

ARG SOLARIS_VERSION=2.11
# https://ftp.gnu.org/gnu/binutils
ARG BINUTILS_VERSION=2.44
# https://ftp.gnu.org/gnu/gcc
ARG GCC_VERSION=8.5.0

FROM ghcr.io/taiki-e/downloader AS binutils-src
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG BINUTILS_VERSION
RUN mkdir -p -- /binutils-src
RUN <<EOF
curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://ci-mirrors.rust-lang.org/rustc/binutils-${BINUTILS_VERSION}.tar.xz" -o /binutils.tar.xz
sha256sum -c - <<<"ce2017e059d63e67ddb9240e9d4ec49c2893605035cd60e92ad53177f4377237  /binutils.tar.xz"
tar xf /binutils.tar.xz --strip-components 1 -C /binutils-src
# Apply Rust's workaround for https://github.com/rust-lang/rust/issues/137997.
sed -i 's/|| (vernum > 1$/|| (vernum > 1 \&\& strcmp(name, "logb") != 0/' /binutils-src/bfd/elflink.c
grep -Fq '|| (vernum > 1 && strcmp(name, "logb") != 0' /binutils-src/bfd/elflink.c
EOF
FROM ghcr.io/taiki-e/downloader AS gcc-src
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG GCC_VERSION
RUN mkdir -p -- /gcc-src
RUN curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://ftp.gnu.org/gnu/gcc/gcc-${GCC_VERSION}/gcc-${GCC_VERSION}.tar.xz" \
        | tar xJf - --strip-components 1 -C /gcc-src

FROM ghcr.io/taiki-e/downloader AS sysroot
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG RUST_TARGET
RUN mkdir -p -- /sysroot
RUN <<EOF
case "${RUST_TARGET}" in
    x86_64-pc-solaris)
        mach=i386
        sha256=e82b78c14464cc2dc71f3cdab312df3dd63441d7c23eeeaf34d41d8b947688d3
        ;;
    sparcv9-sun-solaris)
        mach=sparc
        sha256=e249a7ef781b9b3297419bd014fa0574800703981d84e113d6af3a897a8b4ffc
        ;;
    *) printf >&2 'unrecognized target %s\n' "'${RUST_TARGET}'" && exit 1 ;;
esac
curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://ci-mirrors.rust-lang.org/rustc/solaris-11.4.42.111.0-${mach}-sysroot-v2025-02-21.tar.bz2" -o /sysroot.tar.bz2
sha256sum -c - <<<"${sha256}  /sysroot.tar.bz2"
tar xf /sysroot.tar.bz2 -C /sysroot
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
cc_target="${RUST_TARGET%%-*}-pc-solaris${SOLARIS_VERSION}"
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
    --disable-lto \
    --disable-multilib \
    --disable-nls \
    --disable-shared \
    --enable-languages=c,c++,fortran \
    --enable-tls \
    &>build.log || (tail <build.log -5000 && exit 1)
make -j"$(nproc)" &>build.log || (tail <build.log -5000 && exit 1)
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
