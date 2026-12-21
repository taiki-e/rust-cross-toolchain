# syntax=docker/dockerfile:1
# SPDX-License-Identifier: Apache-2.0 OR MIT

# Refs:
# - https://github.com/WebAssembly/wasi-sdk

ARG UBUNTU_VERSION=24.04

# https://github.com/WebAssembly/wasi-sdk/releases
# NB: When updating this, the reminder to update wasi-sdk version in README.md.
ARG WASI_SDK_VERSION=34.0
# https://github.com/bytecodealliance/wasmtime/releases
ARG WASMTIME_VERSION=52.0.0
# Use maintained pre-47 version on wasi-threads: https://github.com/bytecodealliance/wasmtime/pull/13558
ARG WASI_THREADS_WASMTIME_VERSION=36.0.25

FROM ghcr.io/taiki-e/downloader AS wasi-sdk
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG RUST_TARGET
RUN mkdir -p -- /wasi-sdk
ARG WASI_SDK_VERSION
RUN <<EOF
dpkg_arch=$(dpkg --print-architecture)
case "${dpkg_arch##*-}" in
    amd64) sdk_arch=x86_64 ;;
    arm64) sdk_arch=arm64 ;;
    *) printf >&2 'unsupported architecture %s\n' "'${dpkg_arch}'" && exit 1 ;;
esac
curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://github.com/WebAssembly/wasi-sdk/releases/download/wasi-sdk-${WASI_SDK_VERSION%%.*}/wasi-sdk-${WASI_SDK_VERSION}-${sdk_arch}-linux.tar.gz" \
    | tar xzf - --strip-components 1 -C /wasi-sdk
EOF
RUN <<EOF
CDPATH='' cd -P -- /wasi-sdk
ln -s -- share/wasi-sysroot "${RUST_TARGET}"
EOF

FROM ghcr.io/taiki-e/build-base:ubuntu-"${UBUNTU_VERSION}" AS builder
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
ARG RUST_TARGET
ARG TOOLCHAIN_DIR="/${RUST_TARGET}"
ARG SYSROOT_DIR="${TOOLCHAIN_DIR}/${RUST_TARGET}"
COPY --from=wasi-sdk /wasi-sdk "${TOOLCHAIN_DIR}"

RUN --mount=type=bind,source=./base/common.sh,target=/tmp/common.sh \
    /tmp/common.sh

# Do not use prefixed clang: https://github.com/taiki-e/setup-cross-toolchain-action/commit/fd352f3ffabd00daf2759ab4a3276729e52eeb10
# RUN --mount=type=bind,source=./clang-cross.sh,target=/tmp/clang-cross.sh \
#     COMMON_FLAGS="-L\"\${toolchain_dir}\"/lib -L\"\${toolchain_dir}\"/${RUST_TARGET}/lib/${RUST_TARGET}" \
#     /tmp/clang-cross.sh

FROM ghcr.io/taiki-e/build-base:ubuntu-"${UBUNTU_VERSION}" AS test-base
SHELL ["/bin/bash", "-CeEuxo", "pipefail", "-c"]
ARG DEBIAN_FRONTEND=noninteractive
RUN --mount=type=bind,source=./test-base.sh,target=/tmp/test-base.sh \
    /tmp/test-base.sh
ARG WASMTIME_VERSION
ARG WASI_THREADS_WASMTIME_VERSION
ARG RUST_TARGET
RUN <<EOF
if [[ "${RUST_TARGET}" == 'wasm32-wasip1-threads' ]]; then
    WASMTIME_VERSION="${WASI_THREADS_WASMTIME_VERSION}"
fi
dpkg_arch=$(dpkg --print-architecture)
case "${dpkg_arch##*-}" in
    amd64) wasmtime_arch=x86_64 ;;
    arm64) wasmtime_arch=aarch64 ;;
    *) printf >&2 'unsupported architecture %s\n' "'${dpkg_arch}'" && exit 1 ;;
esac
curl --proto '=https' --tlsv1.2 -fsSL --retry 10 --retry-all-errors "https://github.com/bytecodealliance/wasmtime/releases/download/v${WASMTIME_VERSION}/wasmtime-v${WASMTIME_VERSION}-${wasmtime_arch}-linux.tar.xz" \
    | tar xJf - --strip-components 1 -C /usr/local/bin "wasmtime-v${WASMTIME_VERSION}-${wasmtime_arch}-linux/wasmtime"
EOF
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
