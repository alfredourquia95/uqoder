#!/usr/bin/env bash
# Build the Android arm64 Rust library without modifying the installed NDK.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"

if [[ -z "$NDK" && -n "${ANDROID_HOME:-}" && -d "$ANDROID_HOME/ndk" ]]; then
  NDK="$(find "$ANDROID_HOME/ndk" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
fi
if [[ -z "$NDK" || ! -d "$NDK" ]]; then
  echo "ERROR: define ANDROID_NDK_HOME con un NDK válido (ruta actual: '${NDK:-<vacía>}')." >&2
  exit 1
fi

PREBUILT_DIR="$NDK/toolchains/llvm/prebuilt"
case "$(uname -s)-$(uname -m)" in
  Linux-*) CANDIDATES=(linux-x86_64 linux-aarch64) ;;
  Darwin-arm64) CANDIDATES=(darwin-x86_64) ;;
  Darwin-*) CANDIDATES=(darwin-x86_64) ;;
  *) CANDIDATES=() ;;
esac

# El nombre del host no siempre coincide con la arquitectura del proceso:
# algunos entornos ARM ejecutan el toolchain x86_64 mediante traducción.
CLANG_DIR=""
for HOST_TAG in "${CANDIDATES[@]}"; do
  CANDIDATE="$PREBUILT_DIR/$HOST_TAG/bin"
  if [[ -x "$CANDIDATE/aarch64-linux-android21-clang" && -x "$CANDIDATE/llvm-ar" ]]; then
    CLANG_DIR="$CANDIDATE"
    break
  fi
done
if [[ -z "$CLANG_DIR" ]]; then
  echo "ERROR: toolchain NDK arm64 no encontrado en: $PREBUILT_DIR" >&2
  exit 1
fi
LINKER="$CLANG_DIR/aarch64-linux-android21-clang"
ARCHIVER="$CLANG_DIR/llvm-ar"

# Algunas distribuciones del NDK incluyen lld pero no el alias ld.lld; en
# hosts ARM el binario x86_64 puede existir y, aun así, no ser ejecutable.
# El shim vive en target/, nunca se escribe en la instalación del SDK.
SHIM_DIR="$ROOT/target/android-ndk-shim"
mkdir -p "$SHIM_DIR"
LLD=""
for CANDIDATE in "$CLANG_DIR/ld.lld" "$CLANG_DIR/lld"; do
  if [[ -x "$CANDIDATE" ]] && "$CANDIDATE" --version >/dev/null 2>&1; then
    LLD="$CANDIDATE"
    break
  fi
done
if [[ -z "$LLD" ]]; then
  LLD="$(find "$(rustc --print sysroot)" -type f -name rust-lld -print -quit)"
fi
if [[ -z "$LLD" || ! -x "$LLD" ]]; then
  echo "ERROR: no hay un enlazador LLD ejecutable para Android." >&2
  exit 1
fi
ln -sfn "$LLD" "$SHIM_DIR/ld.lld"

# No se depende de que clang deduzca estas rutas: algunas instalaciones
# reempaquetadas usan el clang del sistema detrás del wrapper del NDK.
SYSROOT="$PREBUILT_DIR/$HOST_TAG/sysroot"
ANDROID_LIB_DIR="$SYSROOT/usr/lib/aarch64-linux-android"
API_LIB_DIR="$ANDROID_LIB_DIR/21"
if [[ ! -f "$API_LIB_DIR/crtbegin_so.o" || ! -f "$API_LIB_DIR/libc.so" ]]; then
  echo "ERROR: sysroot Android API 21 incompleto: $API_LIB_DIR" >&2
  exit 1
fi
LINKER_SHIM="$SHIM_DIR/aarch64-linux-android21-clang"
cat > "$LINKER_SHIM" <<EOF
#!/usr/bin/env bash
exec "$LINKER" --sysroot="$SYSROOT" -B"$API_LIB_DIR" -L"$API_LIB_DIR" -L"$ANDROID_LIB_DIR" "\$@"
EOF
chmod +x "$LINKER_SHIM"

# No se antepone CLANG_DIR: los build scripts de Cargo se compilan para el
# host y deben seguir usando sus propias herramientas de ensamblado/enlace.
export PATH="$SHIM_DIR:$PATH"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$LINKER_SHIM"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_AR="$ARCHIVER"

cd "$ROOT"
echo "=== uqoder-ffi: aarch64-linux-android (arm64-v8a) ==="
cargo build --release --target aarch64-linux-android -p uqoder-ffi

OUT_DIR="app/android/app/src/main/jniLibs/arm64-v8a"
mkdir -p "$OUT_DIR"
cp target/aarch64-linux-android/release/libuqoder_ffi.so "$OUT_DIR/"
echo "   → $OUT_DIR/libuqoder_ffi.so"
