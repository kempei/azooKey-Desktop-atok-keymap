#!/bin/bash
# 本家 azooKey-Desktop を取得し、ATOK風キー割り当てのパッチを当ててビルドする。
#   ./scripts/build.sh            ビルドして dist/ に配布用zipを作る
#   ./scripts/build.sh --test     ビルド前にキーバインドのテストを実行する
#   ./scripts/build.sh --test-only  テストだけ実行する
# 本家の版は UPSTREAM_REF（タグやコミット）、出力先の名前は BUILD_NAME で指定する。例:
#   UPSTREAM_REF=v0.1.5 BUILD_NAME=v0.1.5 ./scripts/build.sh
# 先行版の Nagamochi を同梱するには、nagamochi-assets.sh を実行してから NAGAMOCHI_ASSETS_DIR を指定する。
# 使うパッチのフォルダは PATCH_DIR で指定できる(未指定は patches/)。
# 署名IDは SIGN_IDENTITY で指定できる。未指定ならキーチェーンの Developer ID Application、
# それも無ければアドホック署名（-）になる。
set -euo pipefail

UPSTREAM_URL="https://github.com/azooKey/azooKey-Desktop.git"
UPSTREAM_REF="${UPSTREAM_REF:-dbadddf651565ed8389f9eec5e550352e7fa06a2}"
BUILD_NAME="${BUILD_NAME:-main}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/build/azooKey-Desktop"
DIST="$ROOT/dist/$BUILD_NAME"

RUN_TEST=false
RUN_BUILD=true
case "${1:-}" in
    "") ;;
    --test) RUN_TEST=true ;;
    --test-only) RUN_TEST=true; RUN_BUILD=false ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
esac

command -v xcodebuild >/dev/null || { echo "Xcode が必要です" >&2; exit 1; }
git lfs version >/dev/null 2>&1 || { echo "git-lfs が必要です: brew install git-lfs" >&2; exit 1; }

# 1. 取得
[ -d "$SRC/.git" ] || git clone "$UPSTREAM_URL" "$SRC"
cd "$SRC"
git lfs install --local >/dev/null
git fetch -q --tags origin
git reset -q --hard "$UPSTREAM_REF"
# 版を切り替えたときに前の版の生成物が混ざらないようにする
git clean -qfdx Core
git submodule update --init --recursive
git submodule foreach --quiet 'git lfs install --local >/dev/null && git lfs pull'
model=azooKeyMac/Resources/gguf/ggml-model-Q5_K_M.gguf
[ "$(stat -f%z "$model")" -gt 1000000 ] || { echo "モデルが取得できていません: $model" >&2; exit 1; }

# 2. パッチ
for patch in "${PATCH_DIR:-$ROOT/patches}"/*.patch; do
    git apply --index "$patch"
done

if [ "$RUN_TEST" = true ]; then
    (cd Core && swift test --filter ATOKKeyBindingTests && swift test)
fi
[ "$RUN_BUILD" = true ] || exit 0

# 3. ビルド（署名は後で行う）
rm -rf build
EXTRA=()
if [ -n "${NAGAMOCHI_ASSETS_DIR:-}" ]; then
    EXTRA=("NAGAMOCHI_ASSETS_DIR=$NAGAMOCHI_ASSETS_DIR" ENABLE_USER_SCRIPT_SANDBOXING=NO)
fi
xcodebuild -project azooKeyMac.xcodeproj -scheme azooKeyMac -configuration Release \
    -destination 'generic/platform=macOS' ARCHS=arm64 CODE_SIGNING_ALLOWED=NO \
    -skipMacroValidation -skipPackagePluginValidation \
    -archivePath build/archive.xcarchive -quiet archive ${EXTRA[@]+"${EXTRA[@]}"}

rm -rf "$DIST"
PKG="$DIST/azooKeyMac-atok"
mkdir -p "$PKG"
APP="$PKG/azooKeyMac.app"
ditto build/archive.xcarchive/Products/Applications/azooKeyMac.app "$APP"

if [ -n "${NAGAMOCHI_ASSETS_DIR:-}" ]; then
    [ -f "$APP/Contents/Frameworks/libazk-nagamochi.dylib" ] && [ -f "$APP/Contents/Resources/nagamochi-stage2-Q5_K_M.gguf" ] \
        || { echo "Nagamochi が同梱されていません" >&2; exit 1; }
    cp "$NAGAMOCHI_ASSETS_DIR/Nagamochi-MODEL-LICENSE" "$APP/Contents/Resources/"
fi

# 4. 署名（内側から順に）
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk -F'"' '/Developer ID Application/ {print $2; exit}')}"
IDENTITY="${IDENTITY:--}"
SIGN_OPTS=(--force --sign "$IDENTITY")
# アドホック署名で Hardened Runtime を有効にすると同梱ライブラリを読み込めない
[ "$IDENTITY" = "-" ] || SIGN_OPTS+=(--options runtime --timestamp)

ENTITLEMENTS="$SRC/build/app.entitlements"
sed 's/\$(PRODUCT_BUNDLE_IDENTIFIER)/dev.ensan.inputmethod.azooKeyMac/' \
    azooKeyMac/azooKeyMac.entitlements > "$ENTITLEMENTS"

for item in "$APP"/Contents/Frameworks/*; do
    codesign "${SIGN_OPTS[@]}" "$item"
done
codesign "${SIGN_OPTS[@]}" --entitlements "$ENTITLEMENTS" "$APP"
codesign --verify --deep --strict "$APP"

# 5. 配布物
cp "$ROOT/scripts/install.sh" Tools/remove_converter_server_launch_agent.sh "$PKG/"
cp LICENSE "$PKG/LICENSE-azooKey-Desktop"
# pkg.sh が使う、この版のインストーラ定義を保存する
mkdir -p "$DIST/installer"
cp pkg-scripts/postinstall Tools/remove_converter_server_launch_agent.sh pkg.plist distribution.xml "$DIST/installer/"
ditto -c -k --sequesterRsrc --keepParent "$PKG" "$DIST/azooKeyMac-atok-arm64.zip"
echo "完成: $DIST/azooKeyMac-atok-arm64.zip"
