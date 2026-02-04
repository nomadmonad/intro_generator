# Session Introduction Generator

## このスクリプトの説明

[Confengine](https://confengine.com) で公開されたカンファレンスのスケジュールから、セッション説明用のテキストを生成するスクリプトです。説明用のテキストはテンプレートを使ってカスタマイズできます。

実行には Ruby 3.4 以降が必要です。

## コマンド例

```shell
$ ruby session_introduction_generator.rb <conference_id> <template_file> <out_file>

# 例えば Regional Scrum Gathering Tokyo 2026 (https://confengine.com/conferences/regional-scrum-gathering-tokyo-2026/) のセッション説明テキストを作成したい場合
# 実行すると template.txt の内容に応じた説明テキストが introductions.txt に出力される
$ ruby session_introduction_generator.rb regional-scrum-gathering-tokyo-2026 template.txt introdutions.txt
```

### テンプレートで指定できる変数

テンプレートでは以下の項目を変数として指定できます。

- ${start_time} - 開始時刻 (24時間形式の HH:MM)
- ${end_time} - 終了時刻 (24時間形式の HH:MM)
- ${speakers_name} - スピーカー名（複数の場合はカンマ区切り）
- ${title} - セッションタイトル
- ${url} - セッション詳細URL
- ${tags} - タグ

テンプレートの例と、出力結果の例を以下に示します。

```txt
テンプレートの例:
  =================
  このあと、${start_time} から ${speakers_name} さんによる ${title} です。
  ${url}

出力結果:
  =================
  このあと、13:00 から John Doe, Jane Doe さんによる サンプルセッション です。
  https://example.com/conference_id/some_proposal
```

## 実行環境

- Ruby
  - 3.4.2 で動作確認済み
