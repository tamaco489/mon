# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 概要

Claude Code のテレメトリーを OTLP で受けて可視化するための検証環境。現在は第 1 段階で、MacBook のローカルで試している。アプリケーションコードはなく、実体は `compose.yaml` と操作用の `justfile` だけ (ビルド・lint・テストはない)。

## コマンド

```sh
just          # レシピの一覧
just check    # compose.yaml の構文チェック
just up       # 起動し、healthy になるまで待つ (compose.yaml の変更もこれで反映)
just logs     # ログを追う
just down     # 停止 (データは残る)
```

`docker compose down -v` は `lgtm-data` ボリュームごと蓄積データを消すので、明示的に頼まれたときだけ使う。

## 構成

`grafana/otel-lgtm` の 1 コンテナ (`telemetry-lab-lgtm`) に、Collector、Prometheus (メトリクス)、Loki (ログ)、Tempo (トレース)、Grafana がすべて入っている。

```text
Claude Code --OTLP--> Collector --> Prometheus / Loki / Tempo --> Grafana
```

| ポート | 用途                                  |
| ------ | ------------------------------------- |
| 4317   | OTLP gRPC (Claude Code からの送り先)  |
| 4318   | OTLP HTTP                             |
| 3000   | Grafana (<http://localhost:3000>)     |

送信側 (Claude Code) の設定はこのリポジトリには含まれていない。

## 守ること

- イメージに `latest` は使わず、版を固定する
- ポートは `127.0.0.1` にだけ開ける (同じネットワークのほかの端末から見えないようにするため)
- 永続データはコンテナ内の `/data` (`lgtm-data` ボリューム) に置く
- 作業用の一時ファイルは `tmp/` に置く (git の対象外)
- コミットメッセージは `feat:` `chore:` などの接頭辞 + 日本語で書く
