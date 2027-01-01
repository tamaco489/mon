# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 概要

Claude Code のテレメトリーを OTLP で受けて可視化するための環境。Ansible で別のサーバーに配って動かしている。手元の端末では動かさない。アプリケーションコードはなく実体は監視の Compose (`monitoring/`)、操作用の `justfile`、Grafana のダッシュボード (`dashboards/`)、Ansible (`ansible/`) と文書 (`docs/`)。ビルドとテストはなく検査は `ansible/` の静的検査 (CI の `ci-ansible`) だけ。

## コマンド

```sh
just                              # レシピの一覧
just check                        # monitoring/compose.yaml の構文チェック (起動はしない)
just ansible-setup                # collection を入れる (初回だけ)
just ansible-check <環境>         # サーバーを変更せずに差分だけ見る
just ansible-lgtm <環境>          # サーバーに配って起動する (設定の変更もこれで反映)
just ansible-client-check <環境>  # 送る側を変更せずに差分だけ見る
just ansible-client <環境>        # 送る側の ~/.claude/settings.json を設定する
just ansible-lint                 # ansible/ の静的検査
```

sudo が要るサーバーには `just ansible-check` と `just ansible-lgtm` に `--ask-become-pass` を付ける。

`docker compose down -v` は名前付きボリューム (`mon-prometheus-data` など) ごと蓄積データを消すので明示的に頼まれたときだけ使う。

## 構成

Collector、Prometheus (メトリクス)、Loki (ログ)、Tempo (トレース)、Grafana の 5 コンテナを `monitoring/compose.yaml` (Compose のプロジェクト名 `mon`) で動かす。イメージの版は `grafana/otel-lgtm` の中身にそろえている。

```text
Claude Code --OTLP--> Collector --> Prometheus / Loki / Tempo --> Grafana
```

サーバーに開けるポートは OTLP gRPC (Claude Code からの送り先)、OTLP HTTP、Grafana の 3 つ。アドレスと番号は `ansible/inventories/<環境>/group_vars/lgtm.yaml` で決める (見本は `ansible/inventories/example/`)。

送信側 (Claude Code) の設定は `~/.claude/settings.json` の `env` にある。実際の設定はこのリポジトリには含まれない。設定例は [docs/README.ja.md](docs/README.ja.md) にあり Ansible の `claude_client` ロールで配れる (`just ansible-client <環境>`)。

`monitoring/` の構成と版は [docs/self-hosted.ja.md](docs/self-hosted.ja.md) にある。実際の値は git の対象外の `ansible/inventories/<環境>/` と `ansible/secrets/<環境>.yaml` に書く。サーバーの `monitoring/.env` は Ansible が作るので手で編集しない。

監視の構成を Ansible で配る playbook は `ansible/` にある (`just ansible-lgtm <環境>`。書き方は `.claude/rules/code/ansible.md`)。

`ansible/` を変えた PR は GitHub Actions (`ci-ansible`) が `ansible-lint` で検査する (ローカルは `just ansible-lint`)。

`dashboards/` はコンテナに読み取り専用でマウントする。`provider.yaml` の設定で Grafana が JSON を読み込む。

## 規約の場所

規約は `.claude/rules/` にあってすべて読み込まれる。**このファイルには規約を再掲しない。**

| ファイル                                  | 内容                                               |
| ----------------------------------------- | -------------------------------------------------- |
| `.claude/rules/code/ansible.md`           | Ansible の書き方 (非推奨の書き方を含む)            |
| `.claude/rules/code/dashboard.md`         | ダッシュボードの編集、クエリ、パネルの書き方、確認 |
| `.claude/rules/code/github-actions.md`    | GitHub Actions のワークフローの書き方              |
| `.claude/rules/code/comments.md`          | コードのコメントの書き方                           |
| `.claude/rules/code/justfile.md`          | justfile とシェルの書き方                          |
| `.claude/rules/docs/documents.md`         | `docs/` の文書の書き方 (日英の両方を揃える)        |
| `.claude/rules/github/labels.md`          | ラベルの一覧                                       |
| `.claude/rules/verification/telemetry.md` | テレメトリーの数字の確かめ方                       |
| `.claude/rules/writing/japanese.md`       | 日本語の書き方 (読点と句点)                        |

`docs/` は規約ではなく現状の説明を持つ ([docs/README.ja.md](docs/README.ja.md) に目的、使い方、送信側の設定がある)。**構成を変えたら英語と日本語の両方を一緒に更新する。**

## 守ること

- イメージに `latest` は使わず版を固定する。
- ポートはインベントリに書いたアドレスにだけ開ける。`0.0.0.0` にしない (関係のない端末から見えないようにするため)。
- 永続データは名前付きボリュームに置く (`mon-prometheus-data` `mon-loki-data` `mon-tempo-data` `mon-grafana-data`)。
- テレメトリーには `user_email` やアカウント ID が付く。リポジトリは公開なので JSON やスクリーンショットに含めない。
- 作業用の一時ファイルは `tmp/` に置く (git の対象外)。
- `main` へ直接コミット・push しない。
- コミットと push はユーザーの承認を得てから行う。ファイルの修正の承認をコミットの承認とみなさない。

## GitHub の運用 (gh-flow)

コミット・Issue・PR は gh-flow プラグインの規約に従う。規約は gh-flow のスキルが実行時に読み込む。

| 作業                      | スキル                           |
| ------------------------- | -------------------------------- |
| コミットから PR まで      | `/gh-flow:smart-commit`          |
| メイン Issue とサブ Issue | `/gh-flow:create-release-issues` |
| リリース PR               | `/gh-flow:create-release-pr`     |
| ラベルの GitHub への反映  | `/gh-flow:sync-labels`           |

- 規約に合わない操作は gh-flow の hooks が拒否する。
- ラベルの一覧は `.claude/rules/github/labels.md` に置く。
- リリースブランチを使うかは `.claude/gh-flow.json` の `release_branch` で決める。`false` ならリリース PR は使わない。
- PR のブランチに push したら、毎回バックグラウンドのエージェントに CI を監視させる。サブエージェントが作業用のコピー (`.claude/worktrees/`) で PR を作ったら、報告を受けたあとに片付ける (gh-flow の `rules/after-push.md`)。
- 直下に新しい領域 (ディレクトリ、CI、CD) を追加したら `/gh-flow:setup` を実行する。
