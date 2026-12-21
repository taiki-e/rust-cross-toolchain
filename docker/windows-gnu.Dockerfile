# syntax=docker/dockerfile:1
# SPDX-License-Identifier: Apache-2.0 OR MIT

# NB: When updating this, the reminder to update GCC/Mingw version in README.md.
ARG UBUNTU_VERSION=24.04

FROM ghcr.io/taiki-e/build-base:ubuntu-"${UBUNTU_VERSION}" AS builder
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
ARG TOOLCHAIN_DIR="/${RUST_TARGET}"
# Ubuntu 24.04's i686 GCC already uses DWARF2 exceptions.
RUN <<EOF
arch="${RUST_TARGET%%-*}"
mkdir -p -- "${TOOLCHAIN_DIR}" "${TOOLCHAIN_DIR}-deb"
CDPATH='' cd -P -- "${TOOLCHAIN_DIR}-deb"
apt-get -o Acquire::Retries=10 -qq update
# shellcheck disable=SC2046
apt-get -o Acquire::Retries=10 -o Dpkg::Use-Pty=0 download $(apt-cache depends --recurse --no-recommends --no-suggests --no-conflicts --no-breaks --no-replaces --no-enhances \
    "g++-mingw-w64-${arch/_/-}-posix" \
    "gfortran-mingw-w64-${arch/_/-}-posix" \
    | grep -E '^\w' \
    | grep -F mingw)
for deb in *.deb; do
    dpkg -x "${deb}" /tmp/toolchain
done
mv -- /tmp/toolchain/usr/* "${TOOLCHAIN_DIR}"
printf '%s\n' "${arch}-w64-mingw32" >/CC_TARGET
EOF

RUN --mount=type=bind,source=./base/common.sh,target=/tmp/common.sh \
    /tmp/common.sh

RUN <<EOF
set +x
CDPATH='' cd -P -- "${TOOLCHAIN_DIR}/bin"
for tool in "${RUST_TARGET}"-*-posix "$(</CC_TARGET)"-*-posix; do
    link="${tool%-posix}"
    [[ -e "${link}" ]] || ln -s -- "${tool}" "${link}"
done
EOF

# TODO cannot find -lgcc: No such file or directory
# RUN --mount=type=bind,source=./clang-cross.sh,target=/tmp/clang-cross.sh <<EOF
# gcc_version=$(gcc --version | sed -En '1 s/^.*\) //p')
# COMMON_FLAGS="--gcc-toolchain=\"\${toolchain_dir}\" -B\"\${toolchain_dir}\"/${RUST_TARGET}/bin -L\"\${toolchain_dir}\"/${RUST_TARGET}/lib -L${TOOLCHAIN_DIR}/lib/gcc-cross/${RUST_TARGET}/${gcc_version%%.*}" \
#     CFLAGS="-I\"\${toolchain_dir}\"/${RUST_TARGET}/include" \
#     CXXFLAGS="-I\"\${toolchain_dir}\"/${RUST_TARGET}/include -I\"\${toolchain_dir}\"/${RUST_TARGET}/include/c++/${gcc_version%%.*}/${RUST_TARGET}" \
#     SYSROOT=none \
#     /tmp/clang-cross.sh
# EOF

FROM ghcr.io/taiki-e/build-base:ubuntu-"${UBUNTU_VERSION}" AS test-base
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ENV HOME=/tmp/home
RUN --mount=type=bind,source=./test-base.sh,target=/tmp/test-base.sh \
    /tmp/test-base.sh
RUN <<EOF
dpkg_arch=$(dpkg --print-architecture)
case "${dpkg_arch##*-}" in
    amd64) dpkg --add-architecture i386 ;;
    arm64)
        # dpkg --add-architecture armhf
        # TODO: do not skip if actual host is arm64
        exit 0
        ;;
    *) printf >&2 'unsupported architecture %s\n' "'${dpkg_arch}'" && exit 1 ;;
esac
# Install the latest wine: https://wiki.winehq.org/Ubuntu
codename=$(grep -E '^VERSION_CODENAME=' /etc/os-release | cut -d= -f2)
# shellcheck disable=SC2174
mkdir -pm755 -- /etc/apt/keyrings
curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors https://dl.winehq.org/wine-builds/winehq.key \
    | tee -- /etc/apt/keyrings/winehq-archive.key >/dev/null
curl --proto '=https' --tlsv1.2 -fsSLR --retry 10 --retry-all-errors "https://dl.winehq.org/wine-builds/ubuntu/dists/${codename}/winehq-${codename}.sources" \
    | tee -- "/etc/apt/sources.list.d/winehq-${codename}.sources" >/dev/null
apt-get -o Acquire::Retries=10 -qq update && apt-get -o Acquire::Retries=10 -o Dpkg::Use-Pty=0 install -y --no-install-recommends \
    winehq-stable
# apt-get -o Acquire::Retries=10 -qq update && apt-get -o Acquire::Retries=10 -o Dpkg::Use-Pty=0 install -y --no-install-recommends \
#     wine \
#     wine32 \
#     wine64
wine --version
EOF
ARG RUST_TARGET
RUN --mount=type=bind,source=./test-base,target=/test-base \
    /test-base/target.sh
COPY /test /test

FROM test-base AS test-relocated
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
COPY --from=builder /"${RUST_TARGET}"/. /usr/local/
RUN /test/test.sh gcc
# TODO cannot find -lgcc: No such file or directory
# RUN /test/test.sh clang
RUN printf '' >/DONE

FROM test-base AS test
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
COPY --from=builder /"${RUST_TARGET}" /"${RUST_TARGET}"
ENV PATH="/${RUST_TARGET}/bin:$PATH"
ARG HOST_LIBC
RUN /test/check.sh
# TODO: test both thread=posix and thread=win32
RUN /test/test.sh gcc
# TODO cannot find -lgcc: No such file or directory
# RUN /test/test.sh clang
# COPY --from=test-relocated /DONE /

FROM ubuntu:"${UBUNTU_VERSION}" AS final
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
COPY --from=test /"${RUST_TARGET}" /"${RUST_TARGET}"
COPY --from=builder /"${RUST_TARGET}-deb" /"${RUST_TARGET}-deb"
ENV PATH="/${RUST_TARGET}/bin:$PATH"
