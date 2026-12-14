# レシピの一覧を表示する
default:
    @just --list

# compose.yaml の構文をチェックする
check:
    docker compose config --quiet

# コンテナを起動して使える状態になるまで待つ
up:
    docker compose up -d --wait

# コンテナを停止する (データは残る)
down:
    docker compose down

# コンテナを再起動する (compose.yaml の変更は反映されない。反映は up)
restart:
    docker compose restart

# コンテナの状態を表示する
ps:
    docker compose ps

# ログを追う
logs:
    docker compose logs -f lgtm

# Grafana をブラウザで開く
open:
    open http://localhost:3000

# 個別構成の compose.yaml の構文をチェックする
mon-check:
    docker compose -f monitoring/compose.yaml config --quiet

# 個別構成を起動する
mon-up:
    docker compose -f monitoring/compose.yaml up -d --wait

# 個別構成を起動して今のコンテナにも転送する
mon-up-forward:
    docker compose -f monitoring/compose.yaml -f monitoring/compose.forward.yaml up -d --wait

# 個別構成を停止する (データは残る)
mon-down:
    docker compose -f monitoring/compose.yaml down

# 個別構成のログを追う
mon-logs:
    docker compose -f monitoring/compose.yaml logs -f
