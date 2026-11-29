#!/bin/bash
# mpv + FFmpeg com LCEVC (LCEVCdec/V-Nova), MPEG-H 3D Audio (mpeghdec/Fraunhofer)
# e VVC/H.266 (decoder nativo "vvc" do FFmpeg), nativo no Windows via MSYS2 UCRT64.
#
# Uso (em um terminal MSYS2 UCRT64, na raiz do repositorio):
#   bash fork/build-msys2.sh
#
# Variaveis opcionais:
#   FFMPEG_REF   branch/tag do FFmpeg (padrao: master)
#   LCEVC_REF    tag do LCEVCdec (padrao: branch padrao do repositorio)
#   MPEGH_REF    tag do mpeghdec (padrao: branch padrao do repositorio)
#   BUILD_DIR    pasta de trabalho (padrao: ./fork-build)
#   JOBS         paralelismo (padrao: nproc)
#   LCEVC_VULKAN 1 inclui a pipeline Vulkan do LCEVCdec (experimental, quebra em
#                execucao no Windows); a pipeline padrao continua sendo a CPU.
#
# Saida: $BUILD_DIR/dist (mpv.exe + DLLs, pronto para uso).
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${BUILD_DIR:-$ROOT/fork-build}"
SRC="$BUILD_DIR/src"
PREFIX="$BUILD_DIR/prefix"
DIST="$BUILD_DIR/dist"
JOBS="${JOBS:-$(nproc)}"
FFMPEG_REF="${FFMPEG_REF:-master}"
LCEVC_VULKAN="${LCEVC_VULKAN:-0}"
if [ "$LCEVC_VULKAN" = "1" ]; then VN_VULKAN=ON; else VN_VULKAN=OFF; fi

if [ "${MSYSTEM:-}" != "UCRT64" ]; then
  echo "Execute em um terminal MSYS2 UCRT64 (MSYSTEM=$MSYSTEM)." >&2
  exit 1
fi

mkdir -p "$SRC" "$PREFIX" "$DIST"
trap 'echo "### ERRO na linha $LINENO: $BASH_COMMAND" >&2' ERR
step() { echo; echo "=================== $* =================="; }

clone() { # clone <url> <dir> [ref]
  if [ ! -d "$2/.git" ]; then
    if [ -n "${3:-}" ]; then
      git clone --depth 1 --branch "$3" "$1" "$2"
    else
      git clone --depth 1 "$1" "$2"
    fi
  fi
}

P=mingw-w64-ucrt-x86_64
step "1/5 Dependencias (pacman)"
pacman -S --needed --noconfirm \
  git make diffutils \
  $P-gcc $P-cmake $P-ninja $P-meson $P-nasm $P-pkgconf $P-python \
  $P-zlib $P-bzip2 $P-xz $P-libiconv \
  $P-libx264 $P-x265 $P-dav1d $P-libvpx $P-opus $P-lame $P-libvorbis \
  $P-libass $P-freetype $P-fribidi $P-harfbuzz $P-lcms2 \
  $P-libplacebo $P-shaderc $P-spirv-cross $P-vulkan-loader $P-vulkan-headers \
  $P-luajit $P-uchardet $P-libarchive $P-libjpeg-turbo $P-libbluray $P-zimg \
  $P-rubberband $P-curl 2>&1 | tail -n 5

PREFIX="$(cygpath -m "$PREFIX")"
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig;$PREFIX/share/pkgconfig"
export PATH="$PREFIX/bin:$PATH"

cd "$SRC"

step "2/5 LCEVCdec (V-Nova)"
clone https://github.com/v-novaltd/LCEVCdec.git LCEVCdec "${LCEVC_REF:-}"
cmake -S LCEVCdec -B LCEVCdec/build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
  -DBUILD_SHARED_LIBS=OFF \
  -DVN_SDK_EXECUTABLES=OFF -DVN_SDK_UNIT_TESTS=OFF -DVN_SDK_SAMPLE_SOURCE=OFF \
  -DVN_SDK_JSON_CONFIG=OFF -DVN_SDK_FFMPEG_LIBS_PACKAGE= \
  -DVN_SDK_PIPELINE_VULKAN="$VN_VULKAN"
cmake --build LCEVCdec/build -j"$JOBS"
cmake --install LCEVCdec/build
sed -i -E '/^Libs:/ { s/ -lstdc\+\+//g; s/$/ -lstdc++/ }' "$PREFIX/lib/pkgconfig/lcevc_dec.pc"
sed -i -E 's/ glfw3//' "$PREFIX/lib/pkgconfig/lcevc_dec.pc"
sed -i -E 's/-lvulkan( |$)/-lvulkan-1\1/' "$PREFIX/lib/pkgconfig/lcevc_dec.pc"

step "3/5 mpeghdec (Fraunhofer)"
clone https://github.com/Fraunhofer-IIS/mpeghdec.git mpeghdec "${MPEGH_REF:-}"
cmake -S mpeghdec -B mpeghdec/build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
  -DBUILD_SHARED_LIBS=OFF \
  -Dmpeghdec_BUILD_BINARIES=OFF -Dmpeghdec_BUILD_DOC=OFF
cmake --build mpeghdec/build -j"$JOBS"
cmake --install mpeghdec/build
sed -i -E '/^Libs:/ { s/ -lstdc\+\+//g; s/$/ -lstdc++/ }' "$PREFIX/share/pkgconfig/mpeghdec.pc"
sed -i 's/__declspec(dllimport)//g' "$PREFIX"/include/mpeghdec/*.h

step "4/5 FFmpeg ($FFMPEG_REF) com liblcevc-dec e libmpeghdec"
if [ ! -d ffmpeg/.git ]; then
  git clone --depth 1 --branch "$FFMPEG_REF" https://github.com/FFmpeg/FFmpeg.git ffmpeg
fi
(
  cd ffmpeg
  [ -f config.h ] && make distclean >/dev/null 2>&1 || true
  for p in "$ROOT"/fork/patches/*.patch; do
    [ -f "$p" ] && git apply --check "$p" 2>/dev/null && git apply "$p" && echo "patch: $(basename "$p")"
  done
  ./configure \
    --prefix="$PREFIX" \
    --extra-version="mpvfork" \
    --pkg-config-flags="--static" \
    --enable-shared --disable-static \
    --disable-doc --disable-debug --disable-ffplay \
    --enable-gpl --enable-version3 --enable-nonfree \
    --enable-liblcevc-dec \
    --enable-libmpeghdec \
    --enable-zlib --enable-bzlib --enable-lzma --enable-iconv \
    --enable-schannel \
    --enable-d3d11va --enable-dxva2 \
    --enable-libx264 --enable-libx265 --enable-libdav1d --enable-libvpx \
    --enable-libopus --enable-libmp3lame --enable-libvorbis \
    --enable-libass --enable-libfreetype --enable-libfribidi --enable-libharfbuzz \
    --enable-libzimg
  make -j"$JOBS"
  make install
)

step "5/5 mpv"
cd "$ROOT"
rm -rf "$BUILD_DIR/mpv-build"
meson setup "$BUILD_DIR/mpv-build" \
  --prefix="$DIST" \
  --buildtype=release \
  -Dgpl=true \
  -Dlibmpv=false \
  -Dlua=luajit \
  -Dd3d11=enabled -Dd3d-hwaccel=enabled -Dwin32-smtc=disabled \
  -Dlcms2=enabled -Dlibarchive=enabled -Dlibbluray=enabled \
  -Duchardet=enabled -Dzimg=enabled -Drubberband=enabled -Djpeg=enabled \
  -Dshaderc=enabled -Dspirv-cross=enabled \
  -Dmanpage-build=disabled -Dhtml-build=disabled -Dpdf-build=disabled \
  -Dtests=false
meson compile -C "$BUILD_DIR/mpv-build"

step "Empacotando"
cp "$BUILD_DIR/mpv-build/dtvplus.exe" "$BUILD_DIR/mpv-build/dtvplus.com" "$DIST/" 2>/dev/null || cp "$BUILD_DIR/mpv-build/dtvplus.exe" "$DIST/"
cp "$PREFIX"/bin/*.dll "$DIST/"
ldd "$DIST/dtvplus.exe" | awk '{print $3}' | grep -i 'ucrt64' | sort -u | while read -r dll; do
  [ -f "$dll" ] && cp -n "$dll" "$DIST/" || true
done || true
cp -r "$ROOT/fork/portable_config" "$DIST/"
echo "Pronto: $DIST/dtvplus.exe"
"$DIST/dtvplus.exe" --no-config --version

step "Instalador (NSIS)"
pacman -S --needed --noconfirm $P-nsis 2>&1 | tail -n 1
makensis -V2 -DDIST="$(cygpath -w "$DIST")" -DOUTFILE="$(cygpath -w "$BUILD_DIR/dtvplus-player-setup.exe")" "$(cygpath -w "$ROOT/fork/installer.nsi")"
echo "Instalador: $BUILD_DIR/dtvplus-player-setup.exe"
