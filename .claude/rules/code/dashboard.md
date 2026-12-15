# ダッシュボードの書き方

`dashboards/` の JSON に適用する。

## 編集のしかた

- `dashboards/claude-code.json` を直接編集する。画面からは保存できない (`provider.yaml` の `allowUiUpdates: false`)。リポジトリの JSON を正とする。
- 数秒で反映される。反映されないときは `just restart` を実行する。
  - `dashboards/` のないコミットに切り替えて戻すとフォルダーが作り直されてコンテナから見えなくなるため。
- `uid` (`claude-code-usage`) は変えない。URL が変わるため。
- 英語版 `dashboards/claude-code.en.json` (`uid` は `claude-code-usage-en`) を日本語版と同じ内容に揃える。パネルを変えたら両方を直す。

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
- 変えたクエリを実データで実行して値が返ることを確かめる。
- Grafana の画面で名前と値が表示されることを確かめてからユーザーにも確認を頼む。クエリが値を返しても表示されないことがあるため。
- メールアドレスとアカウント ID が JSON に含まれないことを確かめる。
