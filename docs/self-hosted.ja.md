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

## 保持期間

| データ     | 期間  | 指定する場所                      |
| ---------- | ----- | --------------------------------- |
| メトリクス | 1 年  | `prometheus/prometheus.yaml`      |
| ログ       | 1 年  | `loki/config.yaml`                |
| トレース   | 30 日 | `tempo/config.yaml`               |
