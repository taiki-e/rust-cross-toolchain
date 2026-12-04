# syntax=docker/dockerfile:1
# SPDX-License-Identifier: Apache-2.0 OR MIT

# Refs:
# - https://github.com/richfelker/musl-cross-make
# - https://musl.cc
# - https://github.com/rust-lang/rust/blob/1.84.0/src/ci/docker/scripts/musl-toolchain.sh

# TODO: enable debuginfo https://github.com/rust-lang/rust/pull/90733
# TODO: https://github.com/rust-lang/rust/pull/130471

ARG UBUNTU_VERSION=20.04

# Use the fork that contains a patch to fix CVE-2020-28928 for musl 1.1 and add some hashes for riscv.
# https://github.com/taiki-e/musl-cross-make/tree/dev
ARG MUSL_CROSS_MAKE_REV=966bee4397acebc00dcb63754c0594ae91d08e9a
# Available versions: https://github.com/taiki-e/musl-cross-make/tree/dev/hashes
# Default: https://github.com/taiki-e/musl-cross-make/tree/dev/Makefile
ARG BINUTILS_VERSION=2.33.1
ARG GCC_VERSION=9.4.0
ARG MUSL_VERSION
ARG LINUX_VERSION=headers-4.19.88-2

FROM ghcr.io/taiki-e/build-base:ubuntu-"${UBUNTU_VERSION}"-slim AS builder
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG MUSL_CROSS_MAKE_REV
RUN mkdir -p -- /musl-cross-make
RUN curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-connrefused "https://github.com/richfelker/musl-cross-make/archive/${MUSL_CROSS_MAKE_REV}.tar.gz" \
        | tar xzf - --strip-components 1 -C /musl-cross-make

ARG RUST_TARGET
ARG TOOLCHAIN_DIR="/${RUST_TARGET}"
ARG SYSROOT_DIR="${TOOLCHAIN_DIR}/${RUST_TARGET}"
RUN mkdir -p -- "${TOOLCHAIN_DIR}"

# NB: When updating this, the reminder to update docker/linux-musl.Dockerfile.
RUN <<EOF
case "${RUST_TARGET}" in
    arm*hf | thumb*hf) cc_target=arm-linux-musleabihf ;;
    arm* | thumb*) cc_target=arm-linux-musleabi ;;
    hexagon-*) cc_target="${RUST_TARGET}" ;;
    # https://github.com/rust-lang/rust/blob/1.84.0/compiler/rustc_target/src/spec/targets/mips_unknown_linux_musl.rs#L7
    # https://github.com/rust-lang/rust/blob/1.84.0/compiler/rustc_target/src/spec/targets/mipsel_unknown_linux_musl.rs#L6
    mips-*) cc_target=mips-linux-muslsf ;;
    mipsel-*) cc_target=mipsel-linux-muslsf ;;
    riscv??gc-*) cc_target="${RUST_TARGET/gc-unknown/}" ;;
    *) cc_target="${RUST_TARGET/-unknown/}" ;;
esac
printf '%s\n' "${cc_target}" >/CC_TARGET
EOF

ARG BINUTILS_VERSION
ARG GCC_VERSION
ARG MUSL_VERSION
ARG LINUX_VERSION
# https://gcc.gnu.org/install/configure.html
# https://github.com/richfelker/musl-cross-make/blob/0f22991b8d47837ef8dd60a0c43cf40fcf76217a/config.mak.dist
# https://conf.musl.cc/plain_20210301_10-2-1.txt
# See also cc-rs for target flags: https://github.com/rust-lang/cc-rs/blob/1.0.73/src/lib.rs#L1649
# Use GCC 8 for powerpcspe GCC 9 removed support for this target: https://gcc.gnu.org/gcc-8/changes.html
# Use binutils 2.42 for riscv because zmmul support for LLVM 19 and the TLS relocation fix for static PIE: https://sourceware.org/pipermail/binutils-cvs/2023-May/062001.html
# Use GCC 13 for riscv because linker error "relocation R_RISCV_JAL against `__udivsi3' which may bind externally can not be used when making a shared object; recompile with -fPIC"
# Use musl 1.2.5 for riscv32/loongarch64 because support for them has been added in 1.2.5: https://git.musl-libc.org/cgit/musl/tree/WHATSNEW?h=v1.2.5#n2411
RUN <<EOF
cc_target=$(</CC_TARGET)
case "${RUST_TARGET}" in
    powerpc-*spe)
        GCC_VERSION=8.5.0
        gcc_config=' --enable-obsolete'
        ;;
    riscv*)
        BINUTILS_VERSION=2.42
        GCC_VERSION=13.3.0
        ;;
esac
if [[ "${MUSL_VERSION}" == "1.2.3" ]]; then
    case "${RUST_TARGET}" in
        riscv32* | loongarch64-*) MUSL_VERSION=1.2.5 ;;
    esac
fi
export CFLAGS="-fPIC -g1 ${CFLAGS:-}"
cd -- musl-cross-make
cat >./config.mak <<EOF2
OUTPUT = ${TOOLCHAIN_DIR}
TARGET = ${cc_target}
BINUTILS_VER = ${BINUTILS_VERSION}
GCC_VER = ${GCC_VERSION}
MUSL_VER = ${MUSL_VERSION}
LINUX_VER = ${LINUX_VERSION}
DL_CMD = curl -fsSL --retry 10 --retry-connrefused -C - -o
COMMON_CONFIG += CC="gcc -static --static" CXX="g++ -static --static"
# Use -g1: https://github.com/rust-lang/rust/pull/90733
COMMON_CONFIG += CFLAGS="-g1 -O2" CXXFLAGS="-g1 -O2" LDFLAGS="-s -static --static"
COMMON_CONFIG += --disable-nls
COMMON_CONFIG += --with-debug-prefix-map=\$(CURDIR)=
GCC_CONFIG += --enable-default-pie --enable-static-pie
GCC_CONFIG += --enable-languages=c,c++,fortran
GCC_CONFIG += --disable-libquadmath --disable-libquadmath-support --disable-decimal-float
GCC_CONFIG += --disable-multilib${gcc_config:-}
EOF2
case "${RUST_TARGET}" in
    arm-*hf) common_config="--with-arch=armv6 --with-fpu=vfp --with-float=hard --with-mode=arm" ;;
    arm-*) common_config="--with-arch=armv6 --with-float=soft --with-mode=arm" ;;
    armv5te-*) common_config="--with-arch=armv5te --with-float=soft --with-mode=arm" ;;
    armv7-*hf) common_config="--with-arch=armv7-a --with-fpu=vfpv3-d16 --with-float=hard --with-mode=arm" ;;
    armv7-*) common_config="--with-arch=armv7-a --with-float=softfp --with-mode=arm" ;;
    mips-*) common_config="--with-arch=mips32r2" ;;
    mips64-*) common_config="--with-arch=mips64r2" ;;
    mips64el-*) common_config="--with-arch=mips64r2" ;;
    mipsel-*) common_config="--with-arch=mips32r2" ;;
    # https://github.com/buildroot/buildroot/blob/2022.02/package/gcc/gcc.mk#L229-L234
    powerpc-*) common_config="--without-long-double-128 --enable-secureplt" ;;
    # https://github.com/buildroot/buildroot/blob/2022.02/package/gcc/gcc.mk#L229-L244
    powerpc64-*) common_config="--with-abi=elfv2 --without-long-double-128 --enable-secureplt" ;;
    powerpc64le-*) common_config="--with-abi=elfv2 --without-long-double-128 --enable-secureplt" ;;
    riscv32*) common_config="--with-arch=rv32gc --with-abi=ilp32d --with-cmodel=medany" ;;
    riscv64*) common_config="--with-arch=rv64gc --with-abi=lp64d --with-cmodel=medany" ;;
    thumbv7neon-*) common_config="--with-arch=armv7-a --with-fpu=neon-vfpv4 --with-float=hard --with-mode=thumb" ;;
esac
printf '%s\n' "${common_config:+"COMMON_CONFIG += ${common_config}"}" >>./config.mak
cat -- ./config.mak
make install -j"$(nproc)" &>build.log || (tail <build.log -5000 && exit 1)
EOF

RUN --mount=type=bind,source=./common.sh,target=/tmp/common.sh \
    /tmp/common.sh

# Default ld-musl-*.so.1 is broken symbolic link to /lib/libc.so.
RUN <<EOF
case "${RUST_TARGET}" in
    aarch64-*) ldso_arch=aarch64 ;;
    aarch64_be-*) ldso_arch=aarch64_be ;;
    arm*hf | thumb*hf) ldso_arch=armhf ;;
    arm* | thumb*) ldso_arch=arm ;;
    hexagon-*) ldso_arch=hexagon ;;
    i?86-*) ldso_arch=i386 ;;
    mips-*) ldso_arch=mips-sf ;;
    mips64-*) ldso_arch=mips64 ;;
    mips64el-*) ldso_arch=mips64el ;;
    mipsel-*) ldso_arch=mipsel-sf ;;
    powerpc-*spe) ldso_arch=powerpc-sf ;;
    powerpc-*) ldso_arch=powerpc ;;
    powerpc64-*) ldso_arch=powerpc64 ;;
    powerpc64le-*) ldso_arch=powerpc64le ;;
    riscv32*) ldso_arch=riscv32 ;;
    riscv64*) ldso_arch=riscv64 ;;
    s390x*) ldso_arch=s390x ;;
    x86_64*) ldso_arch=x86_64 ;;
    *) printf >&2 'unrecognized target %s\n' "'${RUST_TARGET}'" && exit 1 ;;
esac
cd -- "${SYSROOT_DIR}/lib"
# shellcheck disable=SC2010
ls | grep -F '.so'
ln -sf -- libc.so "ld-musl-${ldso_arch}.so.1"
EOF

FROM ubuntu:"${UBUNTU_VERSION}" AS final
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
COPY --from=builder /"${RUST_TARGET}" /"${RUST_TARGET}"
ENV PATH="/${RUST_TARGET}/bin:$PATH"
