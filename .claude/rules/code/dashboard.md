# ダッシュボードの書き方

`dashboards/` の JSON に適用する。

## 形式と置き場所

- ダッシュボードは Grafana 13 の v2 スキーマ (`apiVersion: dashboard.grafana.app/v2`) の JSON で書く。
  - タブ (`TabsLayout`) で分野ごとに切り替えるため。v1 の JSON は行 (`row`) しか使えない。
- ファイルは `dashboards/` 直下に置き `dashboards/provider.yaml` の `path` から読み込む。
  - サブディレクトリに置いても読み込まれる。`provider.yaml` は `monitoring/compose.yaml` がこのパスでマウントするため移さない。
- `metadata.name` がダッシュボードの `uid` になる (`claude-code-usage`)。変えない。URL が変わるため。
  - 同じ `uid` のファイルを 2 つ置かない。どちらかが読み込まれない。
- v1 と v2 を並べて残さない。古い版は git の履歴にある。
- タブは「何を知りたいか」で分ける。今は Overview、Cost and tokens、Cache、Usage、Tools and errors、Extensions の 6 つ。
  - タブの名前は英語で書く。パネルのタイトルと説明は日本語のままにする。
  - 先頭のタブ (Overview) は数字のパネルだけを並べる。横に 3 つずつ (幅 8、高さ 6) 並べる。1 枚を大きく見せるため。
  - 1 枚か 2 枚のタブは作らない。関連するタブにまとめる。切り替えが増えるだけで画面が空くため。
  - 1 つのタブの高さはグリッドで 35 前後までにする。画面 1 枚に収まる目安。
  - パネルを足すときは目的の近いタブに入れる。目的が合うタブがないときだけ新しいタブを作る。

## 編集のしかた

- `dashboards/claude-code.json` を直接編集する。画面からは保存できない (`provider.yaml` の `allowUiUpdates: false`)。リポジトリの JSON を正とする。
- 編集した JSON は `just ansible-lgtm <環境>` でサーバーに配ると反映される。ファイルが変わるとコンテナも作り直される。
  - ファイルを新しく足したときは `ansible/roles/lgtm/tasks/main.yaml` のコピーの一覧にも足す。
- 新しいパネルの書き方が分からないときは、使い捨ての Grafana で画面から作って API で取り出す。
  - `GET /apis/dashboard.grafana.app/v2/namespaces/default/dashboards/<uid>` で v2 の JSON が返る。v1 のファイルを読み込ませて取り出すと v2 に変換される。
  - 取り出した JSON から `metadata` を `name` だけにして `apiVersion` と `kind` と `spec` を残す。
- 使い捨ての Grafana は `tmp/` に置いた JSON をマウントして別のポートで動かす。データは使い捨ての Loki にダミーデータを入れて確かめる。
  - Loki は古い日付のログを既定で拒否する。過去の日付を入れるときは試験用の設定だけ `reject_old_samples: false` にする。
  - 入れたあとに `POST /flush` を実行する。実行するまで過去の日付のログが検索に出ないことがあるため。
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
- パネルの説明 (`description`) は次の順で書く。
  - 1 行目に何に役立つかを端的に書く。
  - 1 行空けて項目や列、区分が複数あるときは「項目の意味」「列の意味」「種類の意味」などの見出しの下に各項目の意味を箇条書きで書く。
  - 値の数え方や読み違えやすい点は「数え方」の見出しの下に箇条書きで書く。
  - どうなっていれば良いか悪いかは「見方」の見出しの下に箇条書きで書く。
  - 日付が日本時間であることなど短い補足は最後に 1 行で書く。
- 見出しの前と箇条書きの前後は 1 行空ける。見出しと箇条書きの 1 行を 1 つの事実にする。
- 実データで確かめていない見方は書かない。
- 該当しない節は書かない。意味を説明する項目がないパネルに「項目の意味」は置かない。

## 変えたあとの確認

- `jq empty dashboards/claude-code.json` で JSON として読めることを確かめる。
- 読み込まれたことを確かめる。Grafana の起動ログと `GET /api/search?type=dash-db` に `claude-code-usage` が出る。
- すべてのタブを開いて値が出ることを確かめる。タブを増減したときはパネルの数も数える。
- 変えたクエリを実データで実行して値が返ることを確かめる。
- Grafana の画面で名前と値が表示されることを確かめてからユーザーにも確認を頼む。クエリが値を返しても表示されないことがあるため。
- メールアドレスとアカウント ID が JSON に含まれないことを確かめる。
