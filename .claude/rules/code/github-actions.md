# GitHub Actions の書き方

`.github/workflows/` のワークフローに適用する。言語やツール (Ansible など) には依存しない。

GitHub 公式の「Secure use reference」と「Workflow syntax」を調べて決めた。

## ファイルの置き方

- ファイル名は `ci-<対象>.yaml` (CI) と `cd-<対象>.yaml` (CD) にする。拡張子は `.yaml` にする。
  - ラベル (`ci` `cd`) の対象スコープと揃えるため。
- ワークフローの先頭に何を検査または実行するかを 1 行のコメントで書く。

## 依存の固定

- `uses:` はすべて完全なコミット SHA で固定する。末尾のコメントに版を書く (`@<SHA> # v7.0.1`)。
  - タグは付け替えや削除ができるため。公式は SHA 固定を推奨している。
  - SHA は `gh api repos/<所有者>/<名前>/commits/<タグ>` で調べる。
- `@main` や `@v4` のようなブランチと可動のタグは使わない。
- 使う前に Action のソースを読む。シークレットを意図しない先へ送っていないかを確かめる。
- ランナーは `ubuntu-latest` ではなく版を書く (`ubuntu-24.04`)。
  - 既定のイメージが変わって動作が変わるのを避けるため。
- 実行する CLI の版も固定する (`uvx --from ansible-lint==26.11.1` など)。

## 権限

- ワークフローの先頭に `permissions:` を書く。必要な権限だけにする。
  - 読み取りだけなら `contents: read` にする。
  - 書き込みが要るジョブだけジョブ側で足す。
- シークレットは最小の権限の資格情報にする。使うステップの `env` だけに渡す。
- `pull_request_target` と `workflow_run` は信頼できないコードを動かさないと決められるときだけ使う。
  - 外部の PR のコードをチェックアウトして実行しない。
- 検査のワークフローは `pull_request` で動かす。

## スクリプトの injection を避ける

- `${{ }}` の式を `run:` に直接埋め込まない。PR のタイトルやブランチ名のような外から来る値は特に避ける。
- 値は `env:` に入れて `run:` の中ではシェルの変数として読む。

  ```yaml
  env:
    TITLE: ${{ github.event.pull_request.title }}
  run: scripts/check-title.sh "$TITLE"
  ```

## ロジックはスクリプトに出す

- `run:` に書くのは 1 つのコマンドか `scripts/<名前>.sh` の呼び出しだけにする。
  - 条件分岐、ループ、引数の検査、複数行のパイプを `run:` に書かない。
  - シェルのファイルはエディターと shellcheck でそのまま検査でき手元でも動かせるため。
- スクリプトは `.claude/rules/code/justfile.md` の「シェルのファイルの書き方」に従う。
- 手元と CI で同じ検査にしたいときは `just` のレシピを作りワークフローはそのレシピを呼ぶ。

## 動かし方

- `paths:` で対象を絞る。ワークフロー自身のファイルも `paths:` に入れる。
- `timeout-minutes:` をジョブに書く。既定は 360 分で止まらないジョブが長く残るため。
- 同じ PR の古い実行は `concurrency:` で止める。

  ```yaml
  concurrency:
    group: ${{ github.workflow }}-${{ github.ref }}
    cancel-in-progress: true
  ```

- `shell: bash` を明示した `run:` は `set -e` と `-o pipefail` で動く。指定しないと `pipefail` が付かないことがある。
- ジョブとステップには `name` を付ける。ブランチ保護の必須チェックに使う名前になるため安易に変えない。

## 保守

- Action の更新は Dependabot で追う (`.github/dependabot.yaml` の `github-actions`)。
  - SHA で固定すると更新に気づきにくいため。
- `actions/checkout` は書き込みが要らないなら `persist-credentials: false` にする。

## 変えたあとの確認

- 新しいワークフローは PR を作って Actions の実行が通ることを確かめる。
- 失敗する入力で落ちることも確かめる (落ちないと検査になっていない)。
- `uses:` の SHA が書いた版のコミットと一致することを `gh api` で確かめる。

## 出典

- [Secure use reference](https://docs.github.com/en/actions/reference/security/secure-use)
- [Workflow syntax for GitHub Actions](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
- [Control the concurrency of workflows and jobs](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency)
- [Use GITHUB_TOKEN for authentication in workflows](https://docs.github.com/en/actions/tutorials/authenticate-with-github_token)
