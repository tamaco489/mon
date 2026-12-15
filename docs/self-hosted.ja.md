# 個別構成

[English](./self-hosted.md) | [日本語](./self-hosted.ja.md)

Collector、Prometheus、Loki、Tempo、Grafana を個別のコンテナで動かす構成です。MacBook では今のコンテナと重ならないポートで並べて起動できます。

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
just mon-up
```

<http://localhost:13000> で Grafana が開きます。止めるときは `just mon-down` を使います。データは名前付きボリュームに残ります。

| ポート | 用途      |
| ------ | --------- |
| 14317  | OTLP gRPC |
| 14318  | OTLP HTTP |
| 13000  | Grafana   |

Claude Code から送るには `OTEL_EXPORTER_OTLP_ENDPOINT` を `http://localhost:14317` に変えて起動し直します。

`just mon-up-forward` で起動すると受けたデータを今のコンテナ (4317) にも送ります。試験用のデータを送る前に `just mon-up` で起動し直してください。今のデータに混ざるためです。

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
| `ansible/secrets/<環境>.yaml`                     | `lgtm_grafana_admin_password` (Grafana の管理者のパスワード) |

- 受け側を変えずに差分だけ見るときは `just ansible-check <環境>` を実行します。設定ファイルと環境ファイルを比べます。コンテナの起動は行いません。
- `claude_client` ロールは送る側の `~/.claude/settings.json` の `env` にテレメトリーのキーを設定します。実行は `just ansible-client <環境>` で差分だけ見るときは `just ansible-client-check <環境>` です。
  - `env` 以外の設定と `env` のほかのキーは残ります。変更するときは元のファイルが隣にバックアップとして残ります。
  - 送り先は `ansible/inventories/<環境>/group_vars/claude_client.yaml` の `claude_client_otlp_endpoint` に書きます。
- 設定ファイルが変わったときだけコンテナを作り直します。変わっていなければ 2 回目の実行で変更はありません。
- `ansible-core` と `community.docker` の版は `ansible/requirements.txt` と `ansible/requirements.yaml` で固定しています。
- Docker のインストールと名前解決 (`avahi-daemon`) は専用 PC を用意してから足します。

## 保持期間

| データ     | 期間  | 指定する場所                 |
| ---------- | ----- | ---------------------------- |
| メトリクス | 1 年  | `prometheus/prometheus.yaml` |
| ログ       | 1 年  | `loki/config.yaml`           |
| トレース   | 30 日 | `tempo/config.yaml`          |
