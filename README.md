# azooKey-Desktop ATOK風キー割り当てパッチ

macOS の日本語入力 [azooKey-Desktop](https://github.com/azooKey/azooKey-Desktop) の**入力中のキー操作**を、
ATOK for Mac の [ATOKスタイル](https://atok.com/other/support/howtouse/mac/ap/pgs/ap_key.htm) にできるだけ近づける非公式パッチです。

azooKey プロジェクトおよびジャストシステムとは関係ありません。ATOK は株式会社ジャストシステムの登録商標です。

- 対象: azooKey-Desktop の最新の stable と先行版（下の表）
- 確認した環境: Apple Silicon、macOS 27.2、Xcode 27.2
- 確認した範囲: テストとビルド。インストールしてアプリ上で操作する確認はまだしていません。

## ダウンロード

ビルドせずに使う場合は、[Releases](https://github.com/kempei/azooKey-Desktop-atok-keymap/releases) の pkg（Apple Silicon 用、署名・公証済み）を開いてインストールします。
その後ログアウトして再ログインし、システム設定 > キーボード > 入力ソース に azooKey を追加します。

<!-- releases:start -->
| 種類 | 本家の版 | Release |
|---|---|---|
| stable | `v0.1.5` | [v0.1.5-atok.1](https://github.com/kempei/azooKey-Desktop-atok-keymap/releases/tag/v0.1.5-atok.1) |
| 先行版 | `v0.1.6-beta.3+nagamochi` | [v0.1.6-beta.3-nagamochi-atok.1](https://github.com/kempei/azooKey-Desktop-atok-keymap/releases/tag/v0.1.6-beta.3-nagamochi-atok.1) |
<!-- releases:end -->

本家の新しいリリースは毎日確認して、自動でビルド・公開しています。本家の最新の stable と先行版以外の Release は削除します。
パッチを当てる場所が本家で変わった場合は、Claude Code がパッチを作り直して公開します(その Release には、レビューしていない旨を書きます)。

## 変わるキー

| キー | このパッチ（ATOK風） | 本家 azooKey |
|---|---|---|
| Ctrl+U | ひらがな変換（F6） | なし |
| Ctrl+I | カタカナ変換（F7） | 文節を縮める |
| Ctrl+O | 半角変換（F8） | 文節を伸ばす |
| Ctrl+P | 全角英字変換（F9） | 上へ移動 |
| Ctrl+@ | 半角英字変換（F10） | なし |
| 変換中の ← / Ctrl+K | 文節を縮める | ← は無反応、Ctrl+K はカタカナ |
| 変換中の → / Ctrl+L | 文節を伸ばす | → は確定、Ctrl+L は全角英字 |
| 変換中の Shift+→ | 次の文節へ（先頭文節を確定） | 文節を伸ばす |
| 変換中の ↓ / Ctrl+N | 部分確定 | 次の候補 |
| 変換中の Ctrl+↓ / Ctrl+↑、Option+↓ / Option+↑ | 次候補 / 前候補 | なし |
| 変換中の Option+Space / Option+Shift+Space | 次 / 前の候補群 | なし |
| 変換中の BackSpace / Ctrl+H / Shift+Esc | 変換取消（文字は消さない） | BackSpace は1文字削除 |
| 変換中の Esc | 全文字削除 | 変換取消 |
| Ctrl+D | 学習した単語の削除 | なし |
| Ctrl+Shift+Z | ひらがな入力へ | なし |
| Ctrl+Shift+B / C | 英字入力へ | なし |
| Ctrl+J、Ctrl+; | 何もしない | ひらがな / 半角カタカナ |

F6〜F10、Space、Shift+Space、Enter、Ctrl+M、Tab は本家のままです。
何も入力していないときのキーは、これまで通りアプリに渡ります。

## ATOK と違うところ

- 前の文節には戻れません（Shift+← は無反応）。先頭・末尾の文節への移動（Ctrl/Option+←→）もありません。
- 入力中（変換前）のカーソル移動はできません。← → は無反応です。
- 辞書セット変換（F1〜F5）、再変換、確定アンドゥ、単語登録などのキーは未対応です。
- Ctrl+S は本家の「いい感じ変換」のままです（設定で変更できます）。
- Ctrl+↑↓←→ は macOS の Mission Control が先に使います。使う場合は
  システム設定 > キーボード > キーボードショートカット > Mission Control で無効にしてください。
- F6〜F10 は、キーボードの設定によっては fn を併用します。

## テスト

キー割り当ての変更は `Core` パッケージ内で完結していて、アプリをインストールせずに確認できます。

```bash
./scripts/build.sh --test-only
```

`ATOKKeyBindingTests` が「キー + 入力状態 → 操作」を表の形で確認し、続けて全テストを実行します。

## ビルド

Xcode と git-lfs（`brew install git-lfs`）が必要です。変換モデル（約118MB）を Hugging Face から取得します。

```bash
./scripts/build.sh --test
```

`dist/main/azooKeyMac-atok-arm64.zip` ができます。署名は、キーチェーンに Developer ID Application があればそれを、
無ければアドホック署名を使います（`SIGN_IDENTITY` で指定も可能）。

## 自分でビルドしたものをインストール

zip を展開したフォルダで実行します。別の Mac には zip をコピーするだけで、Xcode は不要です。

```bash
sudo ./install.sh
```

その後ログアウトして再ログインし、システム設定 > キーボード > 入力ソース に azooKey を追加します。

- `build.sh` の zip は公証（notarization）していないため、`install.sh` は隔離属性を外します。自分でビルドした zip だけに使ってください。
- 本家版と同じ識別子なので、本家版を上書きします。本家の `.pkg` を入れ直すと元に戻ります。
- App Group の利用について macOS が確認を出すことがあります。

## 本家のリリース版を指定してビルドする

Releases には、本家の stable と先行版それぞれにパッチを当てた pkg を置いています。同じものは次の手順で作れます。

```bash
UPSTREAM_REF=v0.1.5 BUILD_NAME=v0.1.5 ./scripts/build.sh --test
```

先行版（`+nagamochi`）は、追加のモデル（約79MB）と推論ライブラリが必要です（CMake を使います）。

```bash
./scripts/nagamochi-assets.sh
```

```bash
UPSTREAM_REF=v0.1.6-beta.3+nagamochi BUILD_NAME=v0.1.6-beta.3-nagamochi NAGAMOCHI_ASSETS_DIR="$PWD/build/nagamochi-assets" ./scripts/build.sh --test
```

## インストーラ（pkg）の作成

`build.sh` の後に実行します。署名には Developer ID Installer 証明書、公証には `notarytool` のプロファイルが必要です。

```bash
BUILD_NAME=<buildと同じ名前> NOTARY_PROFILE=<プロファイル名> ./scripts/pkg.sh
```

## ライセンス

MIT License。パッチの対象である azooKey-Desktop は Miwa Keita 氏による MIT License のソフトウェアです（[LICENSE](LICENSE)）。
