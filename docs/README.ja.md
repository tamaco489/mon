# ドキュメント一覧

[English](./README.md) | [日本語](./README.ja.md)

## このリポジトリについて

Claude Code のテレメトリーを自分のサーバーで受け取って Grafana で可視化するためのリポジトリです。

Claude Code はメトリクス、ログ (イベント)、トレースを OpenTelemetry の形式で送れます。このリポジトリではそれを受け取って保存し表示するまでの一式を Docker Compose の 5 つのコンテナで動かします。

```text
Claude Code --OTLP--> Collector --> Prometheus / Loki / Tempo --> Grafana
```

参考:

- [Claude Code の監視 (公式)](https://code.claude.com/docs/en/monitoring-usage)
- [grafana/otel-lgtm (GitHub)](https://github.com/grafana/docker-otel-lgtm)

監視のコンテナは Claude Code を使う端末とは別の専用のサーバーで動かします。サーバーには Ansible で配ります。

## 目的

- **利用状況を知る**: コスト、トークン、セッション数を日、モデル、リポジトリごとに見る。
- **無駄に気づく**: キャッシュの効き具合、ツールの失敗率と所要時間、API エラーを見る。
- **数字の正しさを確かめる**: ダッシュボードの値が実際のセッションの内容と合うかを照らす。

## 対象外

- 複数人や複数の端末からの利用。ダッシュボードは利用者や端末を分けて表示しない。
- 長期の保存とバックアップ。
- 請求額の確認。表示するコストは Claude Code が計算した見積もりなので実際の請求とは異なることがある。

## 利用ツール

コンテナのイメージは `monitoring/compose.yaml` で固定しています。Ansible 関連は `ansible/` と `justfile` で固定しています。それ以外は固定していないため動作を確かめたバージョンを書いています。

| ツール            | バージョン | 用途                                                                                   |
| ----------------- | ---------- | -------------------------------------------------------------------------------------- |
| Claude Code       | 2.1.347    | テレメトリーの送信元                                                                   |
| Docker            | 29.8.2     | コンテナの実行                                                                         |
| Docker Compose    | 5.5.0      | コンテナの定義 (`monitoring/compose.yaml`)                                             |
| grafana/otel-lgtm | 0.43.0     | 各コンポーネントの版をそろえる基準 (このイメージ自体は動かさない)                      |
| just              | 1.46.0     | 作業のレシピ (`just ansible-lgtm` など。`just` だけで一覧を表示する)                   |
| uv                | 0.9.26     | Ansible 関連のツールを版を指定して実行する (`uvx`)                                     |
| ansible-core      | 2.22.1     | 監視の構成を配る Ansible (固定。`ansible/requirements.txt`)                            |
| community.docker  | 5.4.2      | Ansible から Docker Compose を操作するコレクション (固定。`ansible/requirements.yaml`) |
| ansible-lint      | 26.11.1    | `ansible/` の静的検査 (固定。`just ansible-lint` と CI)                                |

## 使い方

### 1. サーバーに配って起動する

```sh
just ansible-setup
just ansible-lgtm <環境>
```

`<環境>` は `ansible/inventories/` に作るディレクトリの名前です。先にサーバーのホスト名、アドレス、ポート、パスワードをファイルに書きます。書き方とサーバーでの操作は[監視の構成](./self-hosted.ja.md)にあります。

Grafana は `http://<サーバー>:<Grafana のポート>` で開きます。ユーザー名は `admin` でパスワードは `ansible/secrets/<環境>.yaml` に書いた値です。

### 2. Claude Code から送る

```sh
just ansible-client <環境>
```

Claude Code を使う端末の `~/.claude/settings.json` の `env` に次の設定が入ります。手で書いても同じです。すべてのプロジェクトのテレメトリーが送られるようになります。

```json
{
  "env": {
    "CLAUDE_CODE_ENABLE_TELEMETRY": "1",
    "CLAUDE_CODE_ENHANCED_TELEMETRY_BETA": "1",
    "OTEL_METRICS_EXPORTER": "otlp",
    "OTEL_LOGS_EXPORTER": "otlp",
    "OTEL_TRACES_EXPORTER": "otlp",
    "OTEL_EXPORTER_OTLP_PROTOCOL": "grpc",
    "OTEL_EXPORTER_OTLP_ENDPOINT": "http://<サーバー>:<OTLP gRPC のポート>",
    "OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE": "cumulative",
    "OTEL_LOG_TOOL_DETAILS": "1",
    "OTEL_METRICS_INCLUDE_REPOSITORY": "true"
  }
}
```

設定は次に起動した Claude Code から有効になります。

> [!WARNING]
> テレメトリーにはメールアドレスやアカウント ID が含まれます。`OTEL_LOG_TOOL_DETAILS` を有効にすると実行したコマンドなどツールに渡した内容も送られます。スクリーンショットやデータを公開するときは注意してください。

### 3. ダッシュボードを見る

Grafana の Dashboards から "Claude Code Usage" を開きます。ダッシュボードの名前とタブの名前は英語でパネルの名前と説明は日本語です。

| タブ             | 見られるもの                                                                                                                                             |
| ---------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Overview         | コスト、トークン、キャッシュ率、セッション数、ツールの失敗率、API エラー                                                                                 |
| Cost and tokens  | 日ごとのコスト (モデル別)、リポジトリ別のコスト、依頼ごとのコスト、コストの内訳、日ごとのトークン (種類別)、モデル別のトークン                           |
| Cache            | 日ごとの入力の内訳 (キャッシュ率)、呼び出し元別のキャッシュ率、モデル別のキャッシュ率、キャッシュ率が低い依頼                                            |
| Usage            | 日ごとのセッション数、使っていた時間、日ごとのコンテキストの大きさ (最大)、日ごとの圧縮の回数、effort 3 枚 (日ごとの依頼数、effort ごとの集計、依頼ごと) |
| Tools and errors | ツールごとの失敗率と所要時間、API エラー (ステータス別)、止められたツール                                                                                |
| Extensions       | サブエージェント (種類とモデル別)、フックの実行 (イベントと対象別)、MCP サーバーの接続                                                                   |

画面からは保存できません。変えるときは `dashboards/claude-code.json` を編集して `just ansible-lgtm <環境>` でサーバーに配ります。

## ドキュメント

- [監視の構成](./self-hosted.ja.md): 構成の置き場所と版と Ansible での配り方
