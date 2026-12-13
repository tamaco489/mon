# レシピの一覧を表示する
default:
    @just --list

# compose.yaml の構文をチェックする
check:
    docker compose config --quiet

# コンテナを起動し、使える状態になるまで待つ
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
