#!/usr/bin/env bash
set -e

PKG_NAME="easy-structgen"
VERSION="2.2.0"
ARCH="all"
BUILD_DIR="build_pkg"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR/DEBIAN"
mkdir -p "$BUILD_DIR/data/data/com.termux/files/usr/bin"
mkdir -p "$BUILD_DIR/data/data/com.termux/files/usr/lib/sforge"

cp bin/sforge "$BUILD_DIR/data/data/com.termux/files/usr/bin/sforge"
chmod 755 "$BUILD_DIR/data/data/com.termux/files/usr/bin/sforge"
ln -sf sforge "$BUILD_DIR/data/data/com.termux/files/usr/bin/git-sforge"
cp lib/*.sh "$BUILD_DIR/data/data/com.termux/files/usr/lib/sforge/"

cat << CONTROL > "$BUILD_DIR/DEBIAN/control"
Package: $PKG_NAME
Version: $VERSION
Architecture: $ARCH
Maintainer: Dias Valente <diasval96>
Depends: bash, coreutils, findutils, grep, sed, tar
Description: Deterministic zero-dependency project structure forge (sforge)
CONTROL

chmod 755 "$BUILD_DIR/DEBIAN"
dpkg-deb --build "$BUILD_DIR" "${PKG_NAME}_${VERSION}_${ARCH}.deb"
rm -rf "$BUILD_DIR"
echo "[forge] Built ${PKG_NAME}_${VERSION}_${ARCH}.deb successfully!"
