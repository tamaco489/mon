# Ansible の書き方

`ansible/` 配下の YAML と Jinja テンプレートに適用する。

公式ドキュメント (ansible-core 2.22) と ansible-lint の規則から決めた。ansible-core 2.22.1 と ansible-lint 26.11.1 で動作も確かめた。出典は末尾にある。

## ファイルの置き方

- YAML の拡張子は `.yaml` にする。`.yml` は使わない。
  - `compose.yaml` などほかのファイルに合わせるため。Ansible は両方を読み込む。
- テンプレートは `templates/` に置いて拡張子を `.j2` にする。
- プレイブックは `playbooks/` に置くので `ansible.cfg` の `roles_path` でロールの場所を示す。
  - 既定ではプレイブックと同じ階層の `roles/` を探すため。
- ロールの外のファイルは `playbook_dir` を基準にして指す。実行する場所や `ansible.cfg` の場所に依存させない。
- YAML の文書開始 `---` は書かない。インデントは 2 スペースにしてタブは使わない。

## インベントリ

- 環境 (local、stg、prd) ごとにディレクトリを分ける (`inventories/<環境>/`)。1 つのファイルに全環境を入れない。
  - 本番の値や秘密がほかの環境の実行に混ざるため。
- ホストは `hosts.yaml` に書き変数は `group_vars/<グループ>.yaml` に書く。インベントリ本体に変数を書かない。
  - 公式が `group_vars/` と `host_vars/` のファイルに分けるほうが堅牢と書くため。
- 実際の値を書くファイルは git の対象外にする。リポジトリに置くのは見本の `inventories/example/` だけにする。
- グループは役割 (`lgtm` など) で分ける。
- 形式は YAML にする。変数の値が一貫して扱われて型の取り違えが起きにくいため。

## 名前

- プレイ、タスク、ブロック、ハンドラーにはすべて `name` を付けて何をするかを書く。
  - 実行ログに出る名前が手がかりになるため。同じプレイの中で重複させない。
  - 大文字で始める。Jinja を入れるなら末尾に置く。
  - ハンドラーの名前には変数を入れない。名前を展開する時点で値がないことがあるため。
- 変数名とグループ名とロール名は小文字の英数字とアンダースコアだけにする。変数名は数字で始めない。
- 次の名前を変数に使わない。
  - Python のキーワード (`async` `lambda` など)。
  - プレイブックのキーワード (`environment` `port` `tags` など)。
  - Jinja のグローバル関数 (`lookup` `query` `now` `undef`)。
- ロールの変数にはロール名の接頭辞を付ける (`lgtm_dest`)。`register` した変数も同じ。
  - ロールの `defaults/` と `vars/` の変数はプレイ全体から見えて名前空間がないため。

## 変数の置き場所

- 変数は 1 か所で定義する。
- ロールの既定値は `defaults/main.yaml` に置く。環境ごとの値はインベントリで上書きする。
- `vars/` は上書きさせたくない値だけに使う。優先順位が高くて上書きしにくいため。
- ロールの引数は `meta/argument_specs.yaml` で検証する。型と必須を書き `default` は `defaults/main.yaml` と同じ値にする。
  - 検証のタスクがロールの先頭に自動で入るため `assert` で確かめない。
- 秘密には既定値を置かず `required: true` と `no_log: true` で書く (`lgtm_grafana_admin_password`)。

## 管理者の権限

- ロールとプレイに `become` を書かない。sudo が要るホストではインベントリの `group_vars/<グループ>.yaml` に `ansible_become: true` を書く。
  - 手元の端末に配るときは sudo が要らないため。
- sudo のパスワードはファイルに書かず `--ask-become-pass` で入力する。

## タスクの書き方

- モジュールは FQCN で書く (`ansible.builtin.copy`)。`collections:` で短縮しない。
  - ロールはプレイブックの `collections:` を引き継がないため。
- ファクトを使わないプレイは `gather_facts: false` にする。
  - 既定ではプレイの先頭で毎回ファクトを集めるため。ファクトを使うようになったら外す。
- `state` を省略できるモジュールでも `state` を書く。モジュールごとに既定値が違うため。
- ファイルを作るモジュール (`copy` `file` `template`) には `mode` を書く。
  - 値は `"0644"` のように引用符で囲んだ 0 始まりの文字列にする。
  - 数値の `644` は 10 進数として扱われて別の権限になる (`mode: 644` は `1204` になった)。
- 引数は YAML の辞書で渡す。`key=value` を 1 行に並べる書き方は使わない (`no-free-form`)。
- `command` と `shell` は次に従う。
  - モジュールがあるならモジュールを使う (`command-instead-of-module`)。
  - パイプやリダイレクトが要らないなら `command` を使う (`command-instead-of-shell`)。
  - パイプを使う `shell` には `set -o pipefail` を付ける (`risky-shell-pipe`)。
  - 変更の有無が分からないので `changed_when` を書く。読み取りだけなら `changed_when: false` にする (`no-changed-when`)。
  - 環境変数は `environment` で渡す。コマンドの先頭に書かない (`inline-env-var`)。
- `ignore_errors: true` は使わない。`failed_when` か `register` で許す失敗を指定する (`ignore-errors`)。
- 変更を見て動かすときは `when: result.changed` ではなく `notify` とハンドラーを使う (`no-handler`)。
- 条件 (`when` `failed_when` `changed_when` `until`) には `{{ }}` を付けない。結果は真偽値にする。
  - 文字列、リスト、辞書をそのまま渡さず `is defined` や `length > 0` で比べる。
  - コロンとスペースを含む式は全体を引用符で囲む。YAML が辞書として読むため。
- ループは `loop` に書いてリストを渡す。
  - `with_*` は公式が非推奨にしていないが `loop` を勧めている。新しく書くときは `loop` にする。
  - lookup が要る `with_fileglob` などは `with_*` のまま書く。
  - 入れ子で `item` がぶつかるときは `loop_control` の `loop_var` で名前を変える。
- 真偽値は小文字の `true` と `false` で書く (`yes` `no` `on` `off` `True` `TRUE` は使わない)。
- ファクトは `ansible_facts['system']` の形で読む。`ansible_system` のように注入された変数は使わない。
- ほかのタスクファイルは `include_tasks` (実行時) か `import_tasks` (読み込み時) で読み込む。
  - `import_*` に `when` を付けない。条件が取り込んだ全タスクに付いて前のタスクの結果で後ろが飛ばされることがあるため。結果で分けたいときは `include_tasks` にする。
- check mode (`--check`) で動かせないタスクには `when: not ansible_check_mode` を付ける。
  - 対応していないモジュールや外部の状態に依存するタスクは模擬が失敗することがあるため。
- `docker_compose_v2` で `wait: true` にするときは `wait_timeout` で最大秒数も書く。
- キーは `name` を先頭にして `block` `rescue` `always` を最後に置く (`key-order`)。
- Jinja は `{{ var | filter }}` のように括弧の内側と演算子の前後にスペースを入れる (`jinja[spacing]`)。

## JSON の設定ファイルを書く

- 既存の設定を読み込んで必要なキーだけを足して書き戻す。丸ごと上書きしない。
- `to_nice_json` には `sort_keys=False` と `ensure_ascii=False` を付ける。
  - 既定ではキーを並べ替えて日本語をエスケープするため差分が大きくなる。
- `copy` に `backup: true` を付ける。変更があるときだけ元のファイルが残る。
- `combine` を使うときはキーの順序に注意する。両辺が等しいと右辺の順序を返し実行のたびに順序が変わって冪等でなくなる。順序を自分で決める。
- 本物の設定ファイルではなくコピーで試す。

## 秘密

- 秘密は git の対象外のファイル (`ansible/secrets/<環境>.yaml`) に書いて `-e @ファイル` で渡す。
- 秘密を扱うタスクには `no_log: true` を付ける。秘密を含むファイルを作るタスクには `diff: false` も付ける。
  - `--diff` が秘密を表示しうるため。
- 秘密を環境変数でモジュールに渡さない。環境変数は平文で渡るため。

## 書かない (削除済みか非推奨)

「実行」は ansible-core 2.19.15 で動かして確かめたもの。「移行ガイド」は公式の移行ガイドにあるもの。

| 書かない                                                | 代わりに                              | 状態                                          |
| ------------------------------------------------------- | ------------------------------------- | --------------------------------------------- |
| `include:` (`ansible.builtin.include`)                  | `include_tasks` か `import_tasks`     | 削除済み。実行でエラー                        |
| `vars:` にリストを渡す                                  | 辞書にする                            | 2.15 で非推奨。実行でエラー                   |
| `command` の `warn:`                                    | 引数ごと消す                          | 実行でエラー (未対応の引数)                   |
| `when: "{{ flag }}"`                                    | `when: flag`                          | 実行で非推奨の警告。2.23 で削除               |
| 真偽値にならない条件 (文字列、リスト、辞書)             | `is defined` や `length > 0` で比べる | 実行でエラー                                  |
| 式の中の `{{ }}` や式を文字列で組み立てる書き方         | 変数を式の中で直接参照する            | 移行ガイド: 2.19 から非対応でエラー           |
| `loop` に文字列を渡す                                   | リストを渡す                          | 実行でエラー                                  |
| マッピング形式の `local_action:`                        | `delegate_to: localhost`              | 実行で非推奨の警告。2.23 で削除               |
| マッピング形式の `action:`                              | 文字列の `action:` か通常の書き方     | 移行ガイド: 2.23 で削除                       |
| 値が空の `args:`                                        | 書かない                              | 移行ガイド: 2.23 で削除                       |
| `key=value` と `args:` の併用                           | 引数を辞書でまとめる                  | 移行ガイド: 2.23 で削除                       |
| `bool` フィルターに真偽値でない値 (空のリストや `None`) | 明示的に比べる                        | 実行で非推奨の警告。2.23 でエラー             |
| インベントリの不正な変数名 (`true=123` など)            | 規則に合う名前                        | 移行ガイド: 2.23 で削除                       |
| `ansible_system` など注入されたファクト                 | `ansible_facts['system']`             | 移行ガイド: 2.20 で非推奨。2.19.15 は警告なし |
| `include_vars` の `ignore_files` に文字列               | リストを渡す                          | 移行ガイド: 2.20 で非推奨                     |

- 非推奨の警告 (`DEPRECATION WARNING`) が出たら消さずに直す。`ansible.cfg` に `deprecation_warnings = False` と `allow_broken_conditionals = True` を書かない。

## このプロジェクトで決めていること

- ansible-core は `ansible/requirements.txt` で版を固定して `uvx --from ansible-core==<版>` で実行する。コレクションは `ansible/requirements.yaml` で版を固定して `ansible/collections/` に入れる (git の対象外)。
- 実行は `just ansible-setup` と `just ansible-lgtm <環境>` と `just ansible-check <環境>` と `just ansible-client <環境>` と `just ansible-client-check <環境>` から行う。静的検査は `just ansible-lint`。
- プレイとタスクの `name` は英語の命令形にする。コメントと `fail_msg` は日本語で書く。
- `ansible.cfg` には既定値と違う設定だけを書く。
- Mac で試すときは `inventories/local/` (git の対象外) で配置先とポートと Compose のプロジェクト名を使い捨てにする。動いている `mon` に触れないため。

## 変えたあとの確認

- `just ansible-lint` が通ること。CI (`.github/workflows/ci-ansible.yaml`) も同じ設定で検査する。
  - 検査の対象は `ansible/playbooks` と `ansible/roles` だけにする。`ansible/` 全体を渡すと git の対象外の `collections/` まで検査するため。
- `just ansible-check <環境>` が通ること。コンテナの無いホストでも通るよう check mode ではコンテナの起動と待機を `when: not ansible_check_mode` で飛ばす。
- `local` の環境で 2 回実行して 2 回目が `changed=0` になること。設定ファイルを変えたときは 1 回目にコンテナが作り直されること。
- 実行の出力に `DEPRECATION WARNING` が出ないこと。

## 出典

- [Ansible tips and tricks](https://docs.ansible.com/projects/ansible/latest/tips_tricks/ansible_tips_tricks.html)
- [Sample Ansible setup](https://docs.ansible.com/projects/ansible/latest/tips_tricks/sample_setup.html)
- [Roles](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html)
- [Using variables](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_variables.html)
- [Loops](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_loops.html)
- [Conditionals](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_conditionals.html)
- [Handlers](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html)
- [Re-using Ansible artifacts](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse.html)
- [Using collections in a playbook](https://docs.ansible.com/projects/ansible/latest/collections_guide/collections_using_playbooks.html)
- [YAML Syntax](https://docs.ansible.com/projects/ansible/latest/reference_appendices/YAMLSyntax.html)
- [ansible-core 2.22 の移行ガイド](https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.22.html)
- [ansible-core 2.21 の移行ガイド](https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.21.html)
- [ansible-core 2.20 の移行ガイド](https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.20.html)
- [ansible-core 2.19 の移行ガイド](https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.19.html)
- [ansible-core 2.18 の移行ガイド](https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.18.html)
- [ansible-core 2.15 の移行ガイド](https://docs.ansible.com/projects/ansible/latest/porting_guides/porting_guide_core_2.15.html)
- [ansible-lint の規則](https://docs.ansible.com/projects/lint/rules/)
- [ansible-lint のプロファイル](https://docs.ansible.com/projects/lint/profiles/)
