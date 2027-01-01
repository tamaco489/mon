# 監視の構成

[English](./self-hosted.md) | [日本語](./self-hosted.ja.md)

Collector、Prometheus、Loki、Tempo、Grafana を個別のコンテナで動かす構成です。`monitoring/compose.yaml` で起動します。

## 置き場所

| パス          | 置くもの                              |
| ------------- | ------------------------------------- |
| `monitoring/` | Compose と各コンポーネントの設定      |
| `ansible/`    | 受け側と送る側を設定する playbook     |
| `dashboards/` | ダッシュボード (今の構成と共通で使う) |

実際の値は `monitoring/.env` と `ansible/inventories/` に書きます。どちらも git の対象外で見本だけをコミットします。

## イメージの版

`grafana/otel-lgtm:0.43.0` に入っている版にそろえます。ダッシュボードの表示を確かめた組み合わせのためです。

| コンポーネント | イメージ                               |
| -------------- | -------------------------------------- |
| Collector      | `otel/opentelemetry-collector:0.166.0` |
| Prometheus     | `prom/prometheus:v3.16.0`              |
| Loki           | `grafana/loki:3.7.11`                  |
| Tempo          | `grafana/tempo:3.1.1`                  |
| Grafana        | `grafana/grafana:13.3.2`               |

## 使い方

```sh
just up
```

<http://localhost:13000> で Grafana が開きます。止めるときは `just down` を使います。データは名前付きボリュームに残ります。

| ポート | 用途      |
| ------ | --------- |
| 14317  | OTLP gRPC |
| 14318  | OTLP HTTP |
| 13000  | Grafana   |

Claude Code から送るには `OTEL_EXPORTER_OTLP_ENDPOINT` を `http://localhost:14317` にして起動し直します。

アドレス、ポート、Grafana のパスワードは `monitoring/.env` で変えます (見本は `monitoring/.env.example`)。初期のユーザー名とパスワードはどちらも `admin` です。

## Ansible で配る

`ansible/` の `lgtm` ロールが `monitoring/` と `dashboards/` を対象のホストに配って起動します。

```sh
just ansible-setup
just ansible-lgtm local
```

使う前に実際の値を git の対象外のファイルに書きます (見本は `ansible/inventories/example/`)。

| ファイル                                          | 内容                                                         |
| ------------------------------------------------- | ------------------------------------------------------------ |
| `ansible/inventories/<環境>/hosts.yaml`           | 対象のホスト                                                 |
| `ansible/inventories/<環境>/group_vars/lgtm.yaml` | アドレス、ポート、配置先                                     |
| `ansible/secrets/<環境>.yaml`                     | `lgtm_grafana_admin_password` (Grafana の管理者のパスワード) と `lgtm_slack_webhook_url` (Slack の Webhook URL) |

- 受け側を変えずに差分だけ見るときは `just ansible-check <環境>` を実行します。設定ファイルと環境ファイルを比べます。コンテナの起動は行いません。
- sudo が要るホストに配るときは `group_vars/lgtm.yaml` に `ansible_become: true` を書いて `just ansible-lgtm <環境> --ask-become-pass` を実行します。`just ansible-check` も同じです。
- OTLP HTTP だけ別のアドレスで開けるときは `lgtm_otlp_http_bind_address` を変えます。使わないときは `127.0.0.1` にするとホストの外に開きません。
- 通知のリンクのホスト名は `lgtm_grafana_host` で変えます。
- `claude_client` ロールは送る側の `~/.claude/settings.json` の `env` にテレメトリーのキーを設定します。実行は `just ansible-client <環境>` で差分だけ見るときは `just ansible-client-check <環境>` です。
  - `env` 以外の設定と `env` のほかのキーは残ります。変更するときは元のファイルが隣にバックアップとして残ります。
  - 送り先は `ansible/inventories/<環境>/group_vars/claude_client.yaml` の `claude_client_otlp_endpoint` に書きます。
- 設定ファイルが変わったときだけコンテナを作り直します。変わっていなければ 2 回目の実行で変更はありません。
- `ansible-core` と `community.docker` の版は `ansible/requirements.txt` と `ansible/requirements.yaml` で固定しています。
- Docker と Compose プラグインは入れません。対象のホストに先に入れておきます。

## アラート

Claude Code の API エラーを Slack に通知します。設定は `monitoring/grafana/alerting/` にあり画面からは編集できません。

| 対象                    | まとめ方                        | 解消の通知 |
| ----------------------- | ------------------------------- | ---------- |
| 429                     | 直近 15 分に 1 件でもあれば発火。そのあと成功がなければ発火を続ける | あり |
| 429 以外 (接続エラーなど) | 直近 15 分に 1 件でもあれば発火   | あり       |

- Slack app の Incoming Webhook を作って URL を `monitoring/.env` の `SLACK_WEBHOOK_URL` に書きます。空だと起動しません。
- 発火が続く間は 429 が約 24 時間ごとでほかは約 4 時間ごとに再通知します。
- 429 の解消は 15 分 429 がなくそのあとに成功したリクエストがあることです。直近 24 時間に 429 がなくなれば成功がなくても解消します。
- 通知のリンクは `GRAFANA_ROOT_URL` (既定は `http://localhost:13000/`) を使います。
- ファイルを変えたあとは `just restart` で、`.env` を変えたあとは `just up` で反映します。
- ファイルから定義を消しても Grafana の設定は残ります。`deleteRules` などで消します。

## 保持期間

| データ     | 期間  | 指定する場所                 |
| ---------- | ----- | ---------------------------- |
| メトリクス | 1 年  | `prometheus/prometheus.yaml` |
| ログ       | 1 年  | `loki/config.yaml`           |
| トレース   | 30 日 | `tempo/config.yaml`          |
