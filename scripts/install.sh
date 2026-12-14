#!/bin/bash
# build.sh が作った zip を展開した場所で実行する: sudo ./install.sh
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$DIR/azooKeyMac.app"
TARGET="/Library/Input Methods/azooKeyMac.app"

[ -d "$APP" ] || { echo "azooKeyMac.app が同じフォルダにありません" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || { echo "sudo ./install.sh で実行してください" >&2; exit 1; }
codesign --verify --deep --strict "$APP"

sh "$DIR/remove_converter_server_launch_agent.sh"
rm -rf "$TARGET"
ditto "$APP" "$TARGET"
# 公証していないビルドなので、別のMacからコピーしたときに付く隔離属性を外す
xattr -dr com.apple.quarantine "$TARGET" 2>/dev/null || true
pkill -x azooKeyMac || true

echo "インストールしました。ログアウトして再ログインし、"
echo "システム設定 > キーボード > 入力ソース > 編集 > + > 日本語 から azooKey を追加してください。"
