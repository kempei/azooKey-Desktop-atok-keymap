#!/bin/bash
# 先行版（+nagamochi）のビルドに必要なファイルを build/nagamochi-assets にそろえる。
# 本家の手順: https://github.com/azooKey/azooKey-Desktop の Docs/Nagamochi.md（CMake が必要）
set -euo pipefail

# 版ごとに変わる値は環境変数で上書きできる(既定値は v0.1.6-beta.3+nagamochi のもの)
AZKKC_REVISION="${AZKKC_REVISION:-082987a87ccf4c19ac49794fafae5dc815c92012}"
MODEL_REPO="${MODEL_REPO:-Miwa-Keita/nagamochi-v1-stage2-gguf}"
MODEL_REVISION="${MODEL_REVISION:-main}"
MODEL_NAME="${MODEL_NAME:-nagamochi-stage2-Q5_K_M.gguf}"
MODEL_SHA256="${MODEL_SHA256:-bac5d6a0e9dd3a110c51b242eb9239f278e1bf8a5747a8611de8b0af9743c05c}"
MODEL_URL="https://huggingface.co/$MODEL_REPO/resolve/$MODEL_REVISION"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/build/AzooKeyKanaKanjiConverter"
OUT="$ROOT/build/nagamochi-assets"

command -v cmake >/dev/null || { echo "CMake が必要です: brew install cmake" >&2; exit 1; }
mkdir -p "$OUT"

[ -d "$SRC/.git" ] || git clone -q --filter=blob:none https://github.com/azooKey/AzooKeyKanaKanjiConverter.git "$SRC"
git -C "$SRC" fetch -q origin
git -C "$SRC" checkout -q "$AZKKC_REVISION"
"$SRC/Native/NagamochiBackend/build.sh" "$OUT"

model="$OUT/$MODEL_NAME"
[ -f "$model" ] || curl -fsSL --retry 2 "$MODEL_URL/model-Q5_K_M.gguf" -o "$model"
echo "$MODEL_SHA256  $model" | shasum -a 256 -c - >/dev/null || { echo "モデルのハッシュが一致しません: $model" >&2; exit 1; }
curl -fsSL --retry 2 "$MODEL_URL/LICENSE" -o "$OUT/Nagamochi-MODEL-LICENSE"
echo "完成: $OUT"
