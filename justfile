# レシピの一覧を表示する
default:
    @just --list

# ============================================================
# 監視の構成 (monitoring/ の 5 コンテナ。ポートは 14317 / 14318 / 13000)
# ============================================================
# monitoring/compose.yaml の構文をチェックする
check:
    docker compose -f monitoring/compose.yaml config --quiet

# コンテナを起動して使える状態になるまで待つ
up:
    docker compose -f monitoring/compose.yaml up -d --wait

# コンテナを停止する (データは残る)
down:
    docker compose -f monitoring/compose.yaml down

# コンテナを再起動する (compose.yaml の変更は反映されない。反映は up)
restart:
    docker compose -f monitoring/compose.yaml restart

# コンテナの状態を表示する
ps:
    docker compose -f monitoring/compose.yaml ps

# ログを追う
logs:
    docker compose -f monitoring/compose.yaml logs -f

# Grafana をブラウザで開く
open:
    open http://localhost:13000


# ============================================================
# Ansible (ansible/ の playbook で監視の構成を配る)
# ============================================================
# Ansible の版を固定した環境で collection を入れる
ansible-setup:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-galaxy collection install -r ansible/requirements.yaml -p ansible/collections

# 受け側を設定する (例: just ansible-lgtm local)。sudo が要るホストには --ask-become-pass を付ける。インベントリと秘密は ansible/ の git の対象外のファイルを使う
ansible-lgtm env *args:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/site.yaml -e @ansible/secrets/{{env}}.yaml {{args}}

# 受け側を変更せずに差分だけ見る (例: just ansible-check local)。sudo が要るホストには --ask-become-pass を付ける。コンテナの起動と待機は行わない
ansible-check env *args:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/site.yaml -e @ansible/secrets/{{env}}.yaml --check --diff {{args}}

# 送る側の ~/.claude/settings.json の env を設定する (例: just ansible-client local)。env 以外の設定は残る
ansible-client env:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/client.yaml

# 送る側を変更せずに差分だけ見る (例: just ansible-client-check local)
ansible-client-check env:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/client.yaml --check --diff

# Ansible の静的検査をする (CI と同じ設定。collection は先に just ansible-setup で入れる)
ansible-lint:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-lint==26.11.1 --with ansible-core==2.22.1 ansible-lint ansible/playbooks ansible/roles
