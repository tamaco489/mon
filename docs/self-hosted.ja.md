# 個別構成

[English](./self-hosted.md) | [日本語](./self-hosted.ja.md)

Collector、Prometheus、Loki、Tempo、Grafana を個別のコンテナで動かす構成です。今は置き場所と版を決めた段階でまだ起動できません。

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
