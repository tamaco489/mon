# レシピの一覧を表示する
default:
    @just --list

# ============================================================
# 今のコンテナ (grafana/otel-lgtm の 1 コンテナ。ポートは 4317 / 4318 / 3000)
# ============================================================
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


# ============================================================
# 個別構成 (monitoring/ の 5 コンテナ。ポートは 14317 / 14318 / 13000)
# ============================================================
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


# ============================================================
# Ansible (ansible/ の playbook で個別構成を配る)
# ============================================================
# Ansible の版を固定した環境で collection を入れる
ansible-setup:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.19.15 ansible-galaxy collection install -r ansible/requirements.yaml -p ansible/collections

# 受け側を設定する (例: just ansible-lgtm local)。インベントリと秘密は ansible/ の git の対象外のファイルを使う
ansible-lgtm env:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.19.15 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/site.yaml -e @ansible/secrets/{{env}}.yaml

# 受け側を変更せずに差分だけ見る (例: just ansible-check local)。コンテナの起動と待機は行わない
ansible-check env:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.19.15 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/site.yaml -e @ansible/secrets/{{env}}.yaml --check --diff

# 送る側の ~/.claude/settings.json の env を設定する (例: just ansible-client local)。env 以外の設定は残る
ansible-client env:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.19.15 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/client.yaml

# 送る側を変更せずに差分だけ見る (例: just ansible-client-check local)
ansible-client-check env:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.19.15 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/client.yaml --check --diff

# Ansible の静的検査をする (CI と同じ設定。collection は先に just ansible-setup で入れる)
ansible-lint:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-lint==26.11.1 --with ansible-core==2.19.15 ansible-lint ansible/playbooks ansible/roles
