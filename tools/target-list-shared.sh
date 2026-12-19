#!/bin/false
# SPDX-License-Identifier: Apache-2.0 OR MIT
# shellcheck shell=bash # not executable
# shellcheck disable=SC2034

# TODO: auto generate from target-list-unsupported list?

# Linux (glibc)
linux_gnu_targets=(
  # aarch64-oe-linux-gnu # tier3
  aarch64-unknown-linux-gnu
  # aarch64-unknown-linux-gnu_ilp32 # tier3
  # aarch64-vega-linux-gnu # tier3
  aarch64_be-unknown-linux-gnu # tier3
  # aarch64_be-unknown-linux-gnu_ilp32 # tier3
  arm-unknown-linux-gnueabi
  arm-unknown-linux-gnueabihf
  armeb-unknown-linux-gnueabi # tier3
  # armv4t-unknown-linux-gnueabi # tier3, need to build armv4 libraries
  armv5te-unknown-linux-gnueabi
  # armv7-oe-linux-gnueabihf # tier3
  armv7-unknown-linux-gnueabi
  armv7-unknown-linux-gnueabihf
  # armv7-vega-linux-gnueabihf # tier3
  csky-unknown-linux-gnuabiv2   # tier3
  csky-unknown-linux-gnuabiv2hf # tier3
  i586-unknown-linux-gnu
  # i686-oe-linux-gnu # tier3
  i686-unknown-linux-gnu
  loongarch64-unknown-linux-gnu
  # m68k-unknown-linux-gnu # tier3, build fail: https://github.com/rust-lang/rust/issues/89498, maybe fixed in LLVM 20 https://github.com/llvm/llvm-project/issues/107939
  mips-unknown-linux-gnu               # tier3
  mips64-unknown-linux-gnuabi64        # tier3
  mips64el-unknown-linux-gnuabi64      # tier3
  mipsel-unknown-linux-gnu             # tier3
  mipsisa32r6-unknown-linux-gnu        # tier3
  mipsisa32r6el-unknown-linux-gnu      # tier3
  mipsisa64r6-unknown-linux-gnuabi64   # tier3
  mipsisa64r6el-unknown-linux-gnuabi64 # tier3
  powerpc-unknown-linux-gnu
  powerpc-unknown-linux-gnuspe # tier3
  # powerpc64-oe-linux-gnu # tier3
  powerpc64-unknown-linux-gnu
  # powerpc64-unknown-linux-gnuelfv2 # tier3
  # powerpc64le-oe-linux-gnu # tier3
  powerpc64le-unknown-linux-gnu
  riscv32gc-unknown-linux-gnu # tier3
  # riscv64-oe-linux-gnu # tier3
  riscv64a23-unknown-linux-gnu
  riscv64gc-unknown-linux-gnu
  s390x-unknown-linux-gnu
  # sparc-unknown-linux-gnu # tier3, TODO: relocations in generic ELF (EM: 18) fixed in https://github.com/rust-lang/rust/pull/153537?
  sparc64-unknown-linux-gnu
  thumbv7neon-unknown-linux-gnueabihf
  # x86_64-oe-linux-gnu # tier3
  x86_64-unknown-linux-gnu
  # x86_64-unknown-linux-gnuasan
  # x86_64-unknown-linux-gnumsan
  # x86_64-unknown-linux-gnutsan
  x86_64-unknown-linux-gnux32
  # x86_64-vega-linux-gnu # tier3
)
# Linux (musl)
linux_musl_targets=(
  aarch64-unknown-linux-musl
  # aarch64-unknown-linux-pauthtest # tier3
  aarch64_be-unknown-linux-musl # tier3
  arm-unknown-linux-musleabi
  arm-unknown-linux-musleabihf
  armv5te-unknown-linux-musleabi
  armv7-unknown-linux-musleabi
  armv7-unknown-linux-musleabihf
  hexagon-unknown-linux-musl # tier3
  i586-unknown-linux-musl
  i686-unknown-linux-musl
  # loongarch64-unknown-linux-musl # TODO: https://github.com/rust-lang/rust/pull/126298
  mips-unknown-linux-musl # tier3
  # mips64-openwrt-linux-musl # tier3, TODO: https://github.com/rust-lang/rust/pull/92300
  mips64-unknown-linux-muslabi64   # tier3
  mips64el-unknown-linux-muslabi64 # tier3
  mipsel-unknown-linux-musl        # tier3
  powerpc-unknown-linux-musl       # tier3
  powerpc-unknown-linux-muslspe    # tier3
  # powerpc64-unknown-linux-musl # tier3, TODO: ABI version 1 is not compatible with ABI version 2 output
  powerpc64le-unknown-linux-musl
  riscv32gc-unknown-linux-musl # tier3
  riscv64gc-unknown-linux-musl
  s390x-unknown-linux-musl             # tier3
  thumbv7neon-unknown-linux-musleabihf # tier3
  # wasm32-wali-linux-musl # tier3, TODO
  # x86_64-unikraft-linux-musl # tier3, TODO
  x86_64-unknown-linux-musl
)
# Linux (uClibc)
linux_uclibc_targets=(
  armv5te-unknown-linux-uclibceabi # tier3
  armv7-unknown-linux-uclibceabi   # tier3
  armv7-unknown-linux-uclibceabihf # tier3
  mips-unknown-linux-uclibc        # tier3
  mipsel-unknown-linux-uclibc      # tier3
)
# Linux (OpenHarmony)
linux_ohos_targets=(
  # aarch64-unknown-linux-ohos
  # armv7-unknown-linux-ohos
  # loongarch64-unknown-linux-ohos # tier3
  # x86_64-unknown-linux-ohos
)
# Linux (no libc)
linux_none_targets=(
  # x86_64-unknown-linux-none # tier3
)
# Android
android_targets=(
  aarch64-linux-android
  arm-linux-androideabi
  armv7-linux-androideabi
  i686-linux-android
  riscv64-linux-android # tier3
  thumbv7neon-linux-androideabi
  x86_64-linux-android
)
# macOS
macos_targets=(
  # aarch64-apple-darwin
  # arm64e-apple-darwin # tier3
  # i686-apple-darwin # tier3
  # x86_64-apple-darwin
  # x86_64h-apple-darwin # tier3
)
# iOS
ios_targets=(
  # aarch64-apple-ios
  # aarch64-apple-ios-macabi
  # aarch64-apple-ios-sim
  # arm64e-apple-ios # tier3
  # armv7s-apple-ios # tier3
  # i386-apple-ios # tier3
  # x86_64-apple-ios
  # x86_64-apple-ios-macabi
)
# tvOS
tvos_targets=(
  # aarch64-apple-tvos
  # aarch64-apple-tvos-sim
  # arm64e-apple-tvos # tier3
  # x86_64-apple-tvos # tier3
)
# watchOS
watchos_targets=(
  # aarch64-apple-watchos
  # aarch64-apple-watchos-sim
  # arm64_32-apple-watchos # tier3
  # armv7k-apple-watchos # tier3
  # x86_64-apple-watchos-sim # tier3
)
# visionOS
visionos_targets=(
  # aarch64-apple-visionos
  # aarch64-apple-visionos-sim
)
# FreeBSD
freebsd_targets=(
  aarch64-unknown-freebsd
  # armv6-unknown-freebsd # tier3, as of 14.1, base.txz for armv{6,7} is not distributed.
  # armv7-unknown-freebsd # tier3, as of 14.1, base.txz for armv{6,7} is not distributed.
  i686-unknown-freebsd
  powerpc-unknown-freebsd     # tier3
  powerpc64-unknown-freebsd   # tier3
  powerpc64le-unknown-freebsd # tier3
  riscv64gc-unknown-freebsd   # tier3
  x86_64-unknown-freebsd
)
# NetBSD
netbsd_targets=(
  aarch64-unknown-netbsd      # tier3
  aarch64_be-unknown-netbsd   # tier3
  armv6-unknown-netbsd-eabihf # tier3
  armv7-unknown-netbsd-eabihf # tier3
  i586-unknown-netbsd         # tier3
  i686-unknown-netbsd         # tier3
  mipsel-unknown-netbsd       # tier3
  powerpc-unknown-netbsd      # tier3
  # riscv64gc-unknown-netbsd # tier3 # TODO: not found in NetBSD 8/9/10
  sparc64-unknown-netbsd # tier3
  x86_64-unknown-netbsd
)
# OpenBSD
openbsd_targets=(
  aarch64-unknown-openbsd   # tier3
  i686-unknown-openbsd      # tier3
  powerpc-unknown-openbsd   # tier3
  powerpc64-unknown-openbsd # tier3
  riscv64gc-unknown-openbsd # tier3
  sparc64-unknown-openbsd   # tier3
  x86_64-unknown-openbsd    # tier3
)
# DragonFly BSD
dragonfly_targets=(
  x86_64-unknown-dragonfly # tier3
)
# Solaris
solaris_targets=(
  # TODO: undefined reference to `__sysconf_xpg7'/'__xnet7_socket'
  # sparcv9-sun-solaris
  # x86_64-pc-solaris
)
# illumos
illumos_targets=(
  # aarch64-unknown-illumos # tier3, TODO: https://github.com/rust-lang/rust/pull/112936#issuecomment-1867038646
  x86_64-unknown-illumos
)
# Windows (MSVC)
windows_msvc_targets=(
  # aarch64-pc-windows-msvc
  # aarch64-uwp-windows-msvc # tier3
  # arm64ec-pc-windows-msvc
  # i686-pc-windows-msvc
  # i686-uwp-windows-msvc # tier3
  # i686-win7-windows-msvc # tier3
  # thumbv7a-pc-windows-msvc # tier3
  # thumbv7a-uwp-windows-msvc # tier3
  # x86_64-pc-windows-msvc
  # x86_64-uwp-windows-msvc # tier3
  # x86_64-win7-windows-msvc # tier3
)
# Windows (MinGW)
windows_gnu_targets=(
  aarch64-pc-windows-gnullvm
  # arm64ec-pc-windows-gnullvm # tier3, TODO
  i686-pc-windows-gnu
  i686-pc-windows-gnullvm
  # i686-uwp-windows-gnu # tier3
  # i686-win7-windows-gnu # tier3
  x86_64-pc-windows-gnu
  x86_64-pc-windows-gnullvm
  # x86_64-uwp-windows-gnu # tier3
  # x86_64-win7-windows-gnu # tier3
)
# WASI
wasi_targets=(
  wasm32-wasip1
  wasm32-wasip1-threads
  wasm32-wasip2
  # wasm32-wasip3 # TODO
)
web_targets=(
  # wasm32-webp2 # tier3, TODO
)
# Emscripten
emscripten_targets=(
  wasm32-unknown-emscripten
  # wasm64-unknown-emscripten # tier3, TODO
)
# WebAssembly (unknown OS)
wasm_unknown_targets=(
  # wasm32-unknown-unknown
  # wasm64-unknown-unknown # tier3
)
# AIX
aix_targets=(
  # powerpc64-ibm-aix # tier3
)
# AMD GPU
amdhsa_targets=(
  # amdgcn-amd-amdhsa # tier3
)
# CUDA
cuda_targets=(
  # nvptx64-nvidia-cuda
)
# Cygwin
cygwin_targets=(
  # x86_64-pc-cygwin # tier3
)
# ESP-IDF
espidf_targets=(
  # TODO: https://github.com/rust-lang/rust/blob/1.84.0/src/doc/rustc/src/platform-support/esp-idf.md#cross-compilation-toolchains-and-c-code
  # riscv32imac-esp-espidf # tier3
  # riscv32imafc-esp-espidf # tier3
  # riscv32imc-esp-espidf # tier3
  # xtensa-esp32-espidf # tier3
  # xtensa-esp32s2-espidf # tier3
  # xtensa-esp32s3-espidf # tier3
)
# Fuchsia
fuchsia_targets=(
  # aarch64-unknown-fuchsia
  # riscv64gc-unknown-fuchsia # tier3
  # x86_64-unknown-fuchsia
)
# Haiku
haiku_targets=(
  # i686-unknown-haiku # tier3
  # x86_64-unknown-haiku # tier3
)
# HelenOS
helenos_targets=(
  # aarch64-unknown-helenos # tier3
  # i686-unknown-helenos # tier3
  # powerpc-unknown-helenos # tier3
  # sparc64-unknown-helenos # tier3
  # x86_64-unknown-helenos # tier3
)
# Hermit
hermit_targets=(
  # aarch64-unknown-hermit # tier3
  # aarch64_be-unknown-hermit # tier3
  # riscv64gc-unknown-hermit # tier3
  # x86_64-unknown-hermit # tier3
)
# Horizon
horizon_targets=(
  # aarch64-nintendo-switch-freestanding # tier3
  # armv6k-nintendo-3ds # tier3
)
# GNU Hurd
hurd_targets=(
  # i686-unknown-hurd-gnu # tier3
  # x86_64-unknown-hurd-gnu # tier3
)
# Hyperlight
hyperlight_targets=(
  # aarch64-unknown-hyperlight # tier3
  # x86_64-unknown-hyperlight  # tier3
)
# L4Re
l4re_targets=(
  # TODO: https://l4re.org/download/snapshots/toolchain/
  # aarch64-unknown-l4re-uclibc # tier3
  # x86_64-unknown-l4re-uclibc # tier3
)
lynxos178_targets=(
  # x86_64-lynx-lynxos178 # tier3
)
managarm_targets=(
  # aarch64-unknown-managarm-mlibc # tier3
  # riscv64gc-unknown-managarm-mlibc # tier3
  # x86_64-unknown-managarm-mlibc # tier3
)
motor_targets=(
  # x86_64-unknown-motor # tier3
)
# QNX Neutrino
nto_targets=(
  # aarch64-unknown-nto-qnx700 # tier3
  # aarch64-unknown-nto-qnx710 # tier3
  # aarch64-unknown-nto-qnx710_iosock # tier3
  # i686-pc-nto-qnx700 # tier3
  # x86_64-pc-nto-qnx710 # tier3
  # x86_64-pc-nto-qnx710_iosock # tier3
)
nuttx_targets=(
  # TODO: https://github.com/rust-lang/rust/blob/1.84.0/src/doc/rustc/src/platform-support/nuttx.md#building-the-target
  # aarch64-unknown-nuttx # tier3
  # armv7a-nuttx-eabi # tier3
  # armv7a-nuttx-eabihf # tier3
  # riscv32imac-unknown-nuttx-elf # tier3
  # riscv32imafc-unknown-nuttx-elf # tier3
  # riscv32imc-unknown-nuttx-elf # tier3
  # riscv64gc-unknown-nuttx-elf # tier3
  # riscv64imac-unknown-nuttx-elf # tier3
  # thumbv6m-nuttx-eabi # tier3
  # thumbv7a-nuttx-eabi # tier3
  # thumbv7a-nuttx-eabihf # tier3
  # thumbv7em-nuttx-eabi # tier3
  # thumbv7em-nuttx-eabihf # tier3
  # thumbv7m-nuttx-eabi # tier3
  # thumbv8m.base-nuttx-eabi # tier3
  # thumbv8m.main-nuttx-eabi # tier3
  # thumbv8m.main-nuttx-eabihf # tier3
)
ps3_targets=(
  # powerpc64-sony-ps3 # tier3
)
# Sony PlayStation Portable (PSP)
psp_targets=(
  # mipsel-sony-psp # tier3
)
# Sony PlayStation 1 (PSX)
psx_targets=(
  # mipsel-sony-psx # tier3
)
# QNX
qnx_targets=(
  # aarch64-unknown-qnx # tier3
  # x86_64-pc-qnx # tier3
)
qtee_targets=(
  # aarch64-unknown-qtee # tier3
)
qurt_targets=(
  # hexagon-unknown-qurt # tier3
)
# Redox
redox_targets=(
  # aarch64-unknown-redox # tier3
  # i586-unknown-redox # tier3
  # riscv64gc-unknown-redox # tier3
  x86_64-unknown-redox
)
# RTEMS
rtems_targets=(
  # armv7-rtems-eabihf # tier3
)
serenity_targets=(
  # aarch64-unknown-serenity # tier3
  # x86_64-unknown-serenity # tier3
)
# SGX
sgx_targets=(
  # x86_64-fortanix-unknown-sgx
)
# SOLID
solid_asp3_targets=(
  # aarch64-kmc-solid_asp3 # tier3
  # armv7a-kmc-solid_asp3-eabi # tier3
  # armv7a-kmc-solid_asp3-eabihf # tier3
)
teeos_targets=(
  # aarch64-unknown-teeos # tier3
)
trusty_targets=(
  # aarch64-unknown-trusty # tier3
  # armv7-unknown-trusty # tier3
  # x86_64-unknown-trusty # tier3
)
# UEFI
uefi_targets=(
  # aarch64-unknown-uefi
  # i686-unknown-uefi
  # x86_64-unknown-uefi
)
vexos_targets=(
  # thumbv7a-vex-v5 # tier3
)
vita_targets=(
  # armv7-sony-vita-newlibeabihf # tier3
)
# VxWorks
vxworks_targets=(
  # aarch64-wrs-vxworks # tier3
  # armv7-wrs-vxworks-eabihf # tier3
  # i686-wrs-vxworks # tier3
  # powerpc-wrs-vxworks # tier3
  # powerpc-wrs-vxworks-spe # tier3
  # powerpc64-wrs-vxworks # tier3
  # riscv32-wrs-vxworks # tier3
  # riscv64-wrs-vxworks # tier3
  # x86_64-wrs-vxworks # tier3
)
xous_targets=(
  # riscv32imac-unknown-xous-elf # tier3
)
zkvm_targets=(
  # riscv32im-risc0-zkvm-elf # tier3
)
# no-std
none_targets=(
  aarch64-unknown-none
  aarch64-unknown-none-softfloat
  # aarch64_be-unknown-none-softfloat # tier3, TODO https://github.com/rust-lang/rust/pull/144962
  # aarch64v8r-unknown-none # tier3, TODO
  # aarch64v8r-unknown-none-softfloat # tier3, TODO
  armebv7r-none-eabi   # tier3
  armebv7r-none-eabihf # tier3
  # armv4t-none-eabi # tier3
  armv5te-none-eabi # tier3
  # armv6-none-eabi # tier3, TODO
  # armv6-none-eabihf # tier3, TODO
  armv7a-none-eabi
  armv7a-none-eabihf
  armv7r-none-eabi
  armv7r-none-eabihf
  # armv8r-none-eabihf
  # avr-none # tier3
  # bpfeb-unknown-none # tier3
  # bpfel-unknown-none # tier3
  # hexagon-unknown-none-elf # tier3
  # i686-unknown-none # tier3
  # loongarch32-unknown-none
  # loongarch32-unknown-none-softfloat
  # loongarch64-unknown-none
  # loongarch64-unknown-none-softfloat
  # m68k-unknown-none-elf # tier3
  # mips-mti-none-elf # tier3
  # mipsel-mti-none-elf # tier3
  # mipsel-unknown-none # tier3
  # msp430-none-elf # tier3
  # riscv32e-unknown-none-elf   # tier3, TODO
  # riscv32em-unknown-none-elf  # tier3, TODO
  # riscv32emc-unknown-none-elf # tier3, TODO
  riscv32i-unknown-none-elf
  riscv32im-unknown-none-elf
  # riscv32ima-unknown-none-elf # tier3, TODO
  riscv32imac-unknown-none-elf
  # riscv32imafc-unknown-none-elf # TODO: mis-matched ISA version 2.0 for 'i' extension, the output version is 2.1
  riscv32imc-unknown-none-elf
  # riscv32imfc-unknown-none-elf # tier3, TODO
  riscv64gc-unknown-none-elf
  # riscv64im-unknown-none-elf # tier3, TODO
  riscv64imac-unknown-none-elf
  # s390x-unknown-none-softfloat # tier3
  # sparc-unknown-none-elf # tier3
  # thumbv4t-none-eabi # tier3
  thumbv5te-none-eabi # tier3
  # thumbv6-none-eabi # tier3, TODO
  thumbv6m-none-eabi
  # thumbv7a-none-eabi, TODO
  # thumbv7a-none-eabihf, TODO
  thumbv7em-none-eabi
  thumbv7em-none-eabihf
  thumbv7m-none-eabi
  # thumbv7r-none-eabi # TODO
  # thumbv7r-none-eabihf # TODO
  thumbv8m.base-none-eabi
  thumbv8m.main-none-eabi
  thumbv8m.main-none-eabihf
  # thumbv8r-none-eabihf # TODO
  # wasm32-none-component # tier3
  # wasm32v1-none
  # x86_64-unknown-none
  # xtensa-esp32-none-elf # tier3
  # xtensa-esp32s2-none-elf # tier3
  # xtensa-esp32s3-none-elf # tier3
)
targets=(
  ${linux_gnu_targets[@]+"${linux_gnu_targets[@]}"}
  ${linux_musl_targets[@]+"${linux_musl_targets[@]}"}
  ${linux_uclibc_targets[@]+"${linux_uclibc_targets[@]}"}
  ${linux_ohos_targets[@]+"${linux_ohos_targets[@]}"}
  ${linux_none_targets[@]+"${linux_none_targets[@]}"}
  ${android_targets[@]+"${android_targets[@]}"}
  ${macos_targets[@]+"${macos_targets[@]}"}
  ${ios_targets[@]+"${ios_targets[@]}"}
  ${tvos_targets[@]+"${tvos_targets[@]}"}
  ${watchos_targets[@]+"${watchos_targets[@]}"}
  ${visionos_targets[@]+"${visionos_targets[@]}"}
  ${freebsd_targets[@]+"${freebsd_targets[@]}"}
  ${netbsd_targets[@]+"${netbsd_targets[@]}"}
  ${openbsd_targets[@]+"${openbsd_targets[@]}"}
  ${dragonfly_targets[@]+"${dragonfly_targets[@]}"}
  ${solaris_targets[@]+"${solaris_targets[@]}"}
  ${illumos_targets[@]+"${illumos_targets[@]}"}
  ${windows_msvc_targets[@]+"${windows_msvc_targets[@]}"}
  ${windows_gnu_targets[@]+"${windows_gnu_targets[@]}"}
  ${wasi_targets[@]+"${wasi_targets[@]}"}
  ${web_targets[@]+"${web_targets[@]}"}
  ${emscripten_targets[@]+"${emscripten_targets[@]}"}
  ${wasm_unknown_targets[@]+"${wasm_unknown_targets[@]}"}
  ${aix_targets[@]+"${aix_targets[@]}"}
  ${amdhsa_targets[@]+"${amdhsa_targets[@]}"}
  ${cuda_targets[@]+"${cuda_targets[@]}"}
  ${cygwin_targets[@]+"${cygwin_targets[@]}"}
  ${espidf_targets[@]+"${espidf_targets[@]}"}
  ${fuchsia_targets[@]+"${fuchsia_targets[@]}"}
  ${haiku_targets[@]+"${haiku_targets[@]}"}
  ${helenos_targets[@]+"${helenos_targets[@]}"}
  ${hermit_targets[@]+"${hermit_targets[@]}"}
  ${horizon_targets[@]+"${horizon_targets[@]}"}
  ${hurd_targets[@]+"${hurd_targets[@]}"}
  ${hyperlight_targets[@]+"${hyperlight_targets[@]}"}
  ${l4re_targets[@]+"${l4re_targets[@]}"}
  ${lynxos178_targets[@]+"${lynxos178_targets[@]}"}
  ${managarm_targets[@]+"${managarm_targets[@]}"}
  ${motor_targets[@]+"${motor_targets[@]}"}
  ${nto_targets[@]+"${nto_targets[@]}"}
  ${nuttx_targets[@]+"${nuttx_targets[@]}"}
  ${ps3_targets[@]+"${ps3_targets[@]}"}
  ${psp_targets[@]+"${psp_targets[@]}"}
  ${psx_targets[@]+"${psx_targets[@]}"}
  ${qnx_targets[@]+"${qnx_targets[@]}"}
  ${qtee_targets[@]+"${qtee_targets[@]}"}
  ${qurt_targets[@]+"${qurt_targets[@]}"}
  ${redox_targets[@]+"${redox_targets[@]}"}
  ${rtems_targets[@]+"${rtems_targets[@]}"}
  ${serenity_targets[@]+"${serenity_targets[@]}"}
  ${sgx_targets[@]+"${sgx_targets[@]}"}
  ${solid_asp3_targets[@]+"${solid_asp3_targets[@]}"}
  ${teeos_targets[@]+"${teeos_targets[@]}"}
  ${trusty_targets[@]+"${trusty_targets[@]}"}
  ${uefi_targets[@]+"${uefi_targets[@]}"}
  ${vexos_targets[@]+"${vexos_targets[@]}"}
  ${vita_targets[@]+"${vita_targets[@]}"}
  ${vxworks_targets[@]+"${vxworks_targets[@]}"}
  ${xous_targets[@]+"${xous_targets[@]}"}
  ${zkvm_targets[@]+"${zkvm_targets[@]}"}
  ${none_targets[@]+"${none_targets[@]}"}
)
