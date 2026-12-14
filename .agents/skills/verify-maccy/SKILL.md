---
name: verify-maccy
description: >-
  Maccy Migemo フォークの機械的ゲート（Swift 6 ビルド・MaccyTests）と実物アプリバンドル検証（Info.plist 展開・署名・libmigemo.dylib 動的ロード）を実行し、証拠を残すためのプロジェクト専用検証スキル。
  Use when verifying changes in matoi/Maccy before declaring completion.
---

# Verify Maccy Migemo

`matoi/Maccy`（`feature/migemo-search`）の実物ビルド・単体テスト・C-Migemo ランタイム同梱を隔離環境で検証し、証拠を `.verify-evidence/` へ残す。

## Launch

- 依存パッケージ取得・ビルド・テストはすべて `scripts/verify.sh` から自動実行される（事前サーバ起動は不要）。
- 隔離パラメータ既定値:
  - `MACCY_BUNDLE_ID=com.example.MaccyMigemo`
  - `MACCY_INSTALL_APP=""`（`~/Applications/Maccy Migemo.app` は上書きしない）
  - `DERIVED_DATA=/tmp/MaccyMigemoVerifyDerivedData`
  - `SOURCE_PACKAGES=/tmp/MaccySourcePackages`
- 準備完了条件: `scripts/verify.sh --doctor` が終了コード `0` で通過すること。

## Doctor

```bash
.agents/skills/verify-maccy/scripts/verify.sh --doctor
```

Xcode / Swift / `PlistBuddy` / `codesign` / `Maccy.xcodeproj` / `scripts/build-migemo-app.sh` の存在とバージョンを読み取り専用で確認する。

## Drive

- 全主要機能（`unit` + `bundle` + `migemo-dylib`）を実行:
  ```bash
  .agents/skills/verify-maccy/scripts/verify.sh --feature all
  ```
- 個別機能を実行:
  - 単体テストのみ: `.agents/skills/verify-maccy/scripts/verify.sh --feature unit`
  - アプリバンドル・Info.plist・署名検証のみ: `.agents/skills/verify-maccy/scripts/verify.sh --feature bundle`
  - 同梱 `libmigemo.dylib` の実 `dlopen` / `migemo_query` 検証のみ: `.agents/skills/verify-maccy/scripts/verify.sh --feature migemo-dylib`

## Evidence

- 保存先: `.verify-evidence/<timestamp>/`（`.git/info/exclude` により Git 未追跡。コミットしない）。
- 採取物:
  - `unit.log`: `xcodebuild test -only-testing:MaccyTests` の全出力
  - `bundle.log`, `bundle-plist.txt`: `scripts/build-migemo-app.sh` 出力、展開後 `Info.plist` の主要キー、同梱ファイル存在確認、`codesign --verify --deep --strict` 結果
  - `migemo-dylib.log`: 実 `Maccy.app/Contents/Frameworks/libmigemo.dylib` を `dlopen` して `migemo_query("nihon")` が `日本` にマッチした出力
- 合格基準: 実行した全サブチェックが終了コード `0` であること。

## Cleanup

```bash
.agents/skills/verify-maccy/scripts/verify.sh --cleanup
```

検証用の一時ディレクトリ（`/tmp/MaccyMigemoVerifyTmp.*` 等）を削除する。`.verify-evidence/` 配下の証拠ファイルは削除しない。

## Helpers

- 純粋な機械的ゲートのみ実行（証拠ファイル未生成）:
  ```bash
  .agents/skills/verify-maccy/scripts/verify.sh --gate-only
  ```
- 正常時の標準出力はサマリーと証拠パスのみに抑制し、失敗時のみ該当ログ末尾 30 行を表示する。

## Features

| Feature | Entrypoint | Drive | Gotchas |
| :--- | :--- | :--- | :--- |
| `unit`（検索・Migemo・履歴・ピン・クリップボード単体テスト） | `MaccyTests/`（`Maccy.xcodeproj`） | `.agents/skills/verify-maccy/scripts/verify.sh --feature unit` | macOS 初回起動直後は `VNRecognizeTextRequest(.accurate)` の CoreML/E5 JIT コンパイルで `HistoryItemTests.imageTitleBecomesRecognizedText()` が 10 秒超過する場合あり（キャッシュ生成後の再実行で通過） |
| `bundle`（実 `.app` ビルド・フォーク識別子・UTType・署名） | `scripts/build-migemo-app.sh`, `Maccy/Info.plist`, `Maccy.xcodeproj/project.pbxproj` | `.agents/skills/verify-maccy/scripts/verify.sh --feature bundle` | `MACCY_INSTALL_APP=""` で `~/Applications` への配置を抑止し、署名には `-`（ad-hoc）を使用 |
| `migemo-dylib`（同梱 C-Migemo ライブラリ実行） | `Maccy/MigemoRegexCompiler.swift`, `scripts/prepare-cmigemo.sh` | `.agents/skills/verify-maccy/scripts/verify.sh --feature migemo-dylib` | 事前に `bundle` で `Maccy.app` が生成されている必要あり（未生成時は自動ビルド） |
| `gui-ui`（メニューバー操作・Accessibility・IME 切替・D&D ピン並び替え） | `Maccy/FloatingPanel.swift`, `Maccy/InputSourceSwitcher.swift`, `Maccy/Views/PinsView.swift`, `MaccyUITests/` | `verified-unreachable`（手動確認: `scripts/build-migemo-app.sh` で配置後、ポップアップ開閉・Migemo 検索・ピン D&D 並び替え・プレビュー内ピン編集を目視確認） | `verified-unreachable`: GUI セッションおよび macOS TCC Accessibility 権限が必須のためヘッドレス自動化対象外 |
