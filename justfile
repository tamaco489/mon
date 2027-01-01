# レシピの一覧を表示する
default:
    @just --list

# ============================================================
# 監視の構成 (monitoring/ の 5 コンテナ。起動は Ansible で行う)
# ============================================================
# monitoring/compose.yaml の構文をチェックする (起動はしない。SLACK_WEBHOOK_URL は空だとエラーになるため仮の値を渡す)
check:
    SLACK_WEBHOOK_URL=dummy docker compose -f monitoring/compose.yaml config --quiet

# ============================================================
# Ansible (ansible/ の playbook で監視の構成を配る)
# ============================================================
# Ansible の版を固定した環境で collection を入れる
ansible-setup:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-galaxy collection install -r ansible/requirements.yaml -p ansible/collections

# 受け側を設定する (just ansible-lgtm <環境>)。sudo が要るホストには --ask-become-pass を付ける。インベントリと秘密は ansible/ の git の対象外のファイルを使う
ansible-lgtm env *args:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/site.yaml -e @ansible/secrets/{{env}}.yaml {{args}}

# 受け側を変更せずに差分だけ見る (just ansible-check <環境>)。sudo が要るホストには --ask-become-pass を付ける。コンテナの起動と待機は行わない
ansible-check env *args:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/site.yaml -e @ansible/secrets/{{env}}.yaml --check --diff {{args}}

# 送る側の ~/.claude/settings.json の env を設定する (just ansible-client <環境>)。env 以外の設定は残る
ansible-client env:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/client.yaml

# 送る側を変更せずに差分だけ見る (just ansible-client-check <環境>)
ansible-client-check env:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-core==2.22.1 ansible-playbook -i ansible/inventories/{{env}}/hosts.yaml ansible/playbooks/client.yaml --check --diff

# Ansible の静的検査をする (CI と同じ設定。collection は先に just ansible-setup で入れる)
ansible-lint:
    ANSIBLE_CONFIG=ansible/ansible.cfg uvx --from ansible-lint==26.11.1 --with ansible-core==2.22.1 ansible-lint ansible/playbooks ansible/roles
