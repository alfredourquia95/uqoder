#!/usr/bin/env bash
# Build libuqoder_ffi.so for Android ABIs using the NDK linkers directly.
# cargo-ndk está instalado pero su symlink apunta a un directorio /tmp ya borrado,
# así que configuramos las variables de entorno de cargo a mano.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NDK="${ANDROID_NDK_HOME:-/home/jcode/android-sdk/ndk/28.2.13676358}"
CLANG_DIR="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
LLVM_AR="$CLANG_DIR/llvm-ar"

# El NDK solo trae binarios para host linux-x86_64. En hosts aarch64 (o si
# ld.lld no se puede ejecutar) usamos rust-lld de la toolchain de Rust.
HOST_ARCH="$(uname -m)"
RUST_LLD_DIR="$(rustc --print sysroot)/lib/rustlib/$(rustc -vV | grep host | cut -d' ' -f2)/bin/gcc-ld"

if [[ "$HOST_ARCH" == "x86_64" && -x "$CLANG_DIR/lld" ]]; then
  # Host x86_64: el lld del NDK funciona; crear symlink ld.lld si falta.
  if [[ ! -x "$CLANG_DIR/ld.lld" ]]; then
    ln -s lld "$CLANG_DIR/ld.lld"
  fi
  export PATH="$CLANG_DIR:$PATH"
elif [[ -x "$RUST_LLD_DIR/ld.lld" ]]; then
  # Host aarch64 u otro: usar rust-lld (siempre disponible con Rust).
  export PATH="$RUST_LLD_DIR:$PATH"
  echo "INFO: host $HOST_ARCH — usando rust-lld de Rust como linker"
else
  echo "ERROR: no se encontró un linker lld usable para host $HOST_ARCH" >&2
  exit 1
fi

# target → (ABI dir, clang prefix, rust target)
declare -a TARGETS=(
  "aarch64-linux-android|arm64-v8a|aarch64-linux-android21-clang"
  "armv7-linux-androideabi|armeabi-v7a|armv7a-linux-androideabi21-clang"
  "x86_64-linux-android|x86_64|x86_64-linux-android21-clang"
)

cd "$ROOT"

for entry in "${TARGETS[@]}"; do
  IFS='|' read -r rust_target abi clang <<< "$entry"

  linker="$CLANG_DIR/$clang"
  if [[ ! -x "$linker" ]]; then
    echo "ERROR: linker no encontrado: $linker" >&2
    exit 1
  fi

  echo "=== Building $rust_target → $abi ==="

  # Cargo env var names use UPPERCASE with underscores (no hyphens).
  target_env=${rust_target//-/_}
  target_env=${target_env^^}
  export CARGO_TARGET_${target_env}_LINKER="$linker"
  export CC_${target_env}="$linker"
  export CXX_${target_env}="$linker"
  export AR_${target_env}="$LLVM_AR"

  # NDK sysroot libs so the linker finds -llog / -lunwind.
  SYSROOT_LIB="$NDK/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib"
  case "$rust_target" in
    aarch64-linux-android)
      export CARGO_TARGET_AARCH64_LINUX_ANDROID_RUSTFLAGS="-C link-arg=-L$SYSROOT_LIB/aarch64-linux-android/21"
      ;;
    armv7-linux-androideabi)
      export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_RUSTFLAGS="-C link-arg=-L$SYSROOT_LIB/arm-linux-androideabi/21"
      ;;
    x86_64-linux-android)
      export CARGO_TARGET_X86_64_LINUX_ANDROID_RUSTFLAGS="-C link-arg=-L$SYSROOT_LIB/x86_64-linux-android/21"
      ;;
  esac

  cargo build --release --target "$rust_target" \
    -p uqoder-ffi \
    --manifest-path crates/uqoder-ffi/Cargo.toml

  out_dir="app/android/app/src/main/jniLibs/$abi"
  mkdir -p "$out_dir"
  cp "target/$rust_target/release/libuqoder_ffi.so" "$out_dir/libuqoder_ffi.so"
  echo "   → $out_dir/libuqoder_ffi.so"
done

echo "=== Listo: .so compilados para $(echo "${TARGETS[@]}" | tr ' ' '\n' | cut -d'|' -f2 | tr '\n' ' ') ==="
