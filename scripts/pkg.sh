#!/bin/bash
# build.sh の成果物からインストーラ(.pkg)を作る。先に ./scripts/build.sh を実行すること。
#   ./scripts/pkg.sh
# 任意の環境変数:
#   INSTALLER_IDENTITY  pkgの署名に使う証明書。未指定ならキーチェーンの Developer ID Installer（無ければ署名なし）
#   NOTARY_PROFILE      `xcrun notarytool store-credentials` で保存したプロファイル名。指定すると公証する
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/build/azooKey-Desktop"
DIST="$ROOT/dist"
APP="$DIST/azooKeyMac-atok/azooKeyMac.app"
PKG="$DIST/azooKeyMac-atok-arm64.pkg"
IDENTIFIER="dev.ensan.inputmethod.azooKeyMac"

[ -d "$APP" ] || { echo "先に ./scripts/build.sh を実行してください" >&2; exit 1; }
codesign --verify --deep --strict "$APP"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/root" "$WORK/scripts"
ditto "$APP" "$WORK/root/azooKeyMac.app"
cp "$SRC/pkg-scripts/postinstall" "$SRC/Tools/remove_converter_server_launch_agent.sh" "$WORK/scripts/"
chmod +x "$WORK/scripts/"*

pkgbuild --root "$WORK/root" --scripts "$WORK/scripts" --component-plist "$SRC/pkg.plist" \
    --identifier "$IDENTIFIER" --version 0 --install-location "/Library/Input Methods" \
    "$WORK/azooKey-tmp.pkg"

# Apple Silicon 向けビルドなので、対象アーキテクチャを arm64 に絞る
sed -e 's/hostArchitectures="[^"]*"/hostArchitectures="arm64"/' \
    -e 's|<title>azooKey</title>|<title>azooKey (ATOK風キー割り当て・非公式)</title>|' \
    "$SRC/distribution.xml" > "$WORK/distribution.xml"
productbuild --distribution "$WORK/distribution.xml" --package-path "$WORK" "$WORK/product.pkg"

INSTALLER="${INSTALLER_IDENTITY:-$(security find-identity -v | awk -F'"' '/Developer ID Installer/ {print $2; exit}')}"
if [ -n "$INSTALLER" ]; then
    productsign --sign "$INSTALLER" "$WORK/product.pkg" "$PKG"
else
    cp "$WORK/product.pkg" "$PKG"
    echo "注意: pkg は署名していません"
fi

if [ -n "${NOTARY_PROFILE:-}" ]; then
    [ -n "$INSTALLER" ] || { echo "公証には Developer ID Installer 証明書が必要です" >&2; exit 1; }
    xcrun notarytool submit "$PKG" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$PKG"
fi
echo "完成: $PKG"
