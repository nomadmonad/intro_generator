# Confengine Session Introduction Generator

## 説明

以下のことを実施するスクリプトです。

1. [Confengine](https://confengine.com) のスケジュール一覧の JSON を取得する
1. テンプレートのファイルを読み込み、取得した JSON の情報と組み合わせ、セッションの説明テキストを生成する

## 機能

### スクリプトの起動

スクリプトを実行する際、以下のようにファイルのパスを指定します。

- 第1引数: confengine のカンファレンスID
  - 例: [RSGT2026](https://confengine.com/conferences/regional-scrum-gathering-tokyo-2026) の場合、`regional-scrum-gathering-tokyo-2026` をカンファレンスIDとする
- 第2引数: テンプレートファイルのファイル名を含めたパス
- 第3引数: 出力先ファイルのファイル名を含めたパス

```shell
bundle exec ruby session_introduction_generator.rb <conference_id> <template_file> <out_file>
```

#### エラー処理

起動時のエラー処理は以下の通りとします。

- 指定した ID のカンファレンスが存在しない場合、処理を終了する
- テンプレートファイルが存在しない場合、処理を終了する

### スケジュール一覧を取得する

[Confengine の REST APIs](https://confengine.com/assets/docs/api/index.html) に定義されている、`/conferences/{confId}/schedule` を使って JSON 形式のセッションのスケジュール情報を取得します。

RSGT2026 の場合、`https://confengine.com/api/v3/conferences/regional-scrum-gathering-tokyo-2026/schedule` に GET のリクエストを送信すると取得します。

#### セッションのスケジュール情報

セッションのスケジュール情報は、取得した JSON の `conf_schedule` に、`Day` のモデル形式で保存されています。

`Day` の構造は [ConfEngine REST APIs](https://confengine.com/assets/docs/api/index.html) に記載されています。

#### エラー処理

スケジュール情報取得時、以下の現象が発生した場合はエラーとして処理を終了します。

- `/conferences/{confId}/schedule` が 200 以外のステータスコードを返す場合
- `conf_schedule` が空など、セッション情報のパースに失敗した場合
- リクエスト送信後、30秒経過してもレスポンスがない場合

### テンプレートから説明テキストを生成する

スクリプトは、指定されたパスに保存されたテンプレートのファイルを読み込み、JSON のデータと組み合わせ、説明用のテキストを生成します。

#### テンプレート変数

テンプレートの変数には、以下のものを指定可能とします。

- ${start_time} - 開始時刻 (24時間形式の HH:MM)
- ${end_time} - 終了時刻 (24時間形式の HH:MM)
- ${speakers_name} - スピーカー名（複数の場合はカンマ区切り）
- ${title} - セッションタイトル
- ${url} - セッション詳細URL
- ${tags} - タグ（必要であれば）

未定義のテンプレート変数が含まれていた場合、空文字列に変換して出力します。

#### テンプレートファイルの構成

テンプレートファイルは1セッション分の文字列を定義します。
セッションの末尾には空行を1行挿入します。

#### 出力例

どのようなテキストが生成されるか、例示します。

以下のテンプレートが与えられたとします。

```txt
このあと、${start_time} から ${speakers_name} による ${title} です。
${url}
```

RSGT2026 のスケジュール中にある `id: 34135` と `id: 34152`のセッションの場合、以下のテキストを生成します。

```txt
=======================
このあと、10:00 から Bjarte Bogsnes による An introduction to Beyond Budgeting – Business agility in practice です。
https://confengine.com/conferences/regional-scrum-gathering-tokyo-2026/proposal/48898/an-introduction-to-beyond-budgeting-business-agility-in-practice

=======================
このあと、19:00 から Ryosuke SHIBATA, Yasushi Itoh による モノタロウ x クリエーションラインで実現する 、チームトポロジーにおけるプラットフォームチーム・ストリームアラインドチームの効果的なコラボレーション です。
https://confengine.com/conferences/regional-scrum-gathering-tokyo-2026/proposal/49065/x
```

#### 更新したデータを出力する

ここまでの処理で作成したテキストは、指定したパスに1つのファイルとして出力します。
文字コードは UTF-8 を利用します。

#### 出力順

セッションは開始時刻の昇順に出力します。
同じ時刻に開始するセッションが複数ある場合、`Session` に含まれる `room` のアルファベット順に出力します。

#### 除外するセッション情報

取得したセッション情報中、`username` が空文字列のものは出力対象外とします。

#### 出力ファイルが存在する場合の挙動

指定したファイルが既に存在する場合、新しい内容で上書きます。
