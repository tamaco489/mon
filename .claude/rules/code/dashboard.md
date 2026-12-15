# ダッシュボードの書き方

`dashboards/` の JSON に適用する。

## 形式と置き場所

- ダッシュボードは Grafana 13 の v2 スキーマ (`apiVersion: dashboard.grafana.app/v2`) の JSON で書く。
  - タブ (`TabsLayout`) で分野ごとに切り替えるため。v1 の JSON は行 (`row`) しか使えない。
- ファイルは `dashboards/` 直下に置き `dashboards/provider.yaml` の `path` から読み込む。
  - サブディレクトリに置いても読み込まれる。`provider.yaml` は 2 つの Compose がこのパスでマウントするため移さない。
- `metadata.name` がダッシュボードの `uid` になる (`claude-code-usage`)。変えない。URL が変わるため。
  - 同じ `uid` のファイルを 2 つ置かない。どちらかが読み込まれない。
- v1 と v2 を並べて残さない。古い版は git の履歴にある。
- タブは「何を知りたいか」で分ける。今は概要、コストとトークン、キャッシュ、使い方、ツールとエラー、拡張機能の 6 つ。
  - 先頭のタブは数字のパネルだけを並べた概要にする。
  - 1 枚か 2 枚のタブは作らない。関連するタブにまとめる。切り替えが増えるだけで画面が空くため。
  - 1 つのタブの高さはグリッドで 30 前後までにする。画面 1 枚に収まる目安。
  - パネルを足すときは目的の近いタブに入れる。目的が合うタブがないときだけ新しいタブを作る。

## 編集のしかた

- `dashboards/claude-code.json` を直接編集する。画面からは保存できない (`provider.yaml` の `allowUiUpdates: false`)。リポジトリの JSON を正とする。
- 既存のファイルの編集は数秒で反映される。反映されないときは `just restart` を実行する。
  - ファイルを新しく足したときは反映されず再起動が要る。
  - `dashboards/` のないコミットに切り替えて戻すとフォルダーが作り直されてコンテナから見えなくなるため。
- 新しいパネルの書き方が分からないときは、使い捨ての Grafana で画面から作って API で取り出す。
  - `GET /apis/dashboard.grafana.app/v2/namespaces/default/dashboards/<uid>` で v2 の JSON が返る。v1 のファイルを読み込ませて取り出すと v2 に変換される。
  - 取り出した JSON から `metadata` を `name` だけにして `apiVersion` と `kind` と `spec` を残す。
- 使い捨ての Grafana は `tmp/` に置いた JSON をマウントして別のポートで動かす。新しい構成と同じネットワークにつなげば実データで確かめられる。
  - 動かしたコンテナは確認が終わったら止める。

## クエリの書き方

- コスト、トークン、セッション数はメトリクスではなく Loki のイベント (`api_request`、`user_prompt`) から数える。
  - メトリクスの `increase()` は新しい系列の最初の値を数えないため短いセッションの分が 0 になる。
- 日ごとの集計は `label_format` で日本時間の日付を作って分ける。
  - Loki の `step` で区切ると UTC の 0 時 (日本時間の 9 時) で切れるため。
- MCP のツールの名前は `tool_parameters` の JSON から取り出す。
  - イベントの `tool_name` はすべて `mcp_tool` になるため。送信側で `OTEL_LOG_TOOL_DETAILS=1` が必要。
- リポジトリの変数で絞り込めるよう `vcs_repository_name=~"$repo"` を入れる。

## パネルの書き方

- タイトルと説明は日本語で書く。
- パネルの説明 (`description`) の 1 行目には何に役立つかを端的に書く。1 行空けて値の数え方や読み違えやすい点を書く。

## 変えたあとの確認

- `jq empty dashboards/claude-code.json` で JSON として読めることを確かめる。
- 読み込まれたことを確かめる。Grafana の起動ログと `GET /api/search?type=dash-db` に `claude-code-usage` が出る。
- すべてのタブを開いて値が出ることを確かめる。タブを増減したときはパネルの数も数える。
- 変えたクエリを実データで実行して値が返ることを確かめる。
- Grafana の画面で名前と値が表示されることを確かめてからユーザーにも確認を頼む。クエリが値を返しても表示されないことがあるため。
- メールアドレスとアカウント ID が JSON に含まれないことを確かめる。
