#!/usr/bin/env bash
# Build libuqoder_ffi.so para Android arm64-v8a usando el NDK.
# Diseñado para GitHub Actions (ubuntu-latest, x86_64) pero funciona
# localmente si el NDK tiene binarios para tu host.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NDK="${ANDROID_NDK_HOME:-/home/jcode/android-sdk/ndk/28.2.13676358}"
CLANG_DIR="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
LINKER="$CLANG_DIR/aarch64-linux-android21-clang"

if [[ ! -x "$LINKER" ]]; then
  echo "ERROR: linker no encontrado: $LINKER" >&2
  echo "  Instala el NDK o ajusta ANDROID_NDK_HOME" >&2
  exit 1
fi

# clang busca ld.lld; el NDK solo trae lld.
[[ -x "$CLANG_DIR/ld.lld" ]] || ln -s lld "$CLANG_DIR/ld.lld"
export PATH="$CLANG_DIR:$PATH"

export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$LINKER"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_AR="$CLANG_DIR/llvm-ar"

cd "$ROOT"
echo "=== Building aarch64-linux-android → arm64-v8a ==="
cargo build --release --target aarch64-linux-android -p uqoder-ffi

out_dir="app/android/app/src/main/jniLibs/arm64-v8a"
mkdir -p "$out_dir"
cp target/aarch64-linux-android/release/libuqoder_ffi.so "$out_dir/"
echo "   → $out_dir/libuqoder_ffi.so"
