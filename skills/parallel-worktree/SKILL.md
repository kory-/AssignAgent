---
name: parallel-worktree
description: |
  Sets up parallel Claude Code sessions using git worktree. Use for running multiple Mutating agents
  simultaneously, Writer/Reviewer patterns, or when the user wants to work on multiple tasks in parallel.
user-invocable: true
---

# Parallel Worktree スキル

git worktree を使い、複数の Claude Code セッションを安全に並列実行するためのセットアップを行うスキル。

## いつ使うか

- Mutating エージェント同士を同時に走らせたい（通常は原則禁止だが worktree で分離すれば安全）
- Writer/Reviewer パターンで品質を高めたい
- 複数の独立したタスクを並行して進めたい

## 実行フロー

### Step 1: 現状確認

```bash
# Git リポジトリか確認
git rev-parse --git-dir

# 既存の worktree を確認
git worktree list

# 現在のブランチ
git branch --show-current

# 未コミットの変更がないか確認
git status --short
```

**未コミットの変更がある場合**: 先にコミットまたはスタッシュを促す。
worktree 作成前にクリーンな状態にしておくことが重要。

### Step 2: ユーザーにパターンを確認

以下のパターンからユーザーの意図を確認する:

#### パターン A: Writer/Reviewer（推奨）
```
セッション 1 (Writer): 実装・修正を行う
セッション 2 (Reviewer): 実装をレビューし、エッジケースをチェック
```
- Writer が実装 → Reviewer が新しい文脈でレビュー → Writer がフィードバック対応
- コードの品質が上がる。Claude Code 公式ベストプラクティス。

#### パターン B: 独立タスク並列
```
セッション 1: feature/user-auth を実装
セッション 2: fix/payment-bug を修正
```
- 互いに無関係なタスクを同時進行
- マージ時のコンフリクトに注意

#### パターン C: 分析 + 実装並列
```
セッション 1 (ReadOnly): アーキテクチャ分析・調査
セッション 2 (Mutating): 別タスクの実装
```
- 分析結果を後で実装に活かす

### Step 3: Worktree 作成

ユーザーが選んだパターンに基づいて worktree を作成する。

```bash
# プロジェクトルートを確認
PROJECT_ROOT=$(git rev-parse --show-toplevel)
PROJECT_NAME=$(basename "$PROJECT_ROOT")

# worktree を作成（プロジェクトの親ディレクトリに配置）
git worktree add -b [ブランチ名] "../${PROJECT_NAME}-[目的]"
```

**命名規約**:
- ディレクトリ: `../プロジェクト名-目的` (例: `../myapp-review`, `../myapp-bugfix`)
- ブランチ: タスクに応じた名前 (例: `feature/auth`, `fix/payment`)

### Step 4: 依存関係の初期化

worktree は新しいディレクトリなので、依存関係のインストールが必要。
プロジェクトの設定ファイルから自動検出して実行する。

```bash
cd "../${PROJECT_NAME}-[目的]"

# Node.js
[ -f "package-lock.json" ] && npm install
[ -f "yarn.lock" ] && yarn install
[ -f "pnpm-lock.yaml" ] && pnpm install

# Python
[ -f "requirements.txt" ] && pip install -r requirements.txt
[ -f "pyproject.toml" ] && pip install -e .
[ -f "Pipfile" ] && pipenv install

# Rust
[ -f "Cargo.toml" ] && cargo build

# Go
[ -f "go.mod" ] && go mod download

# Ruby
[ -f "Gemfile" ] && bundle install
```

### Step 5: セッション起動ガイドを表示

ユーザーに各 worktree で Claude Code セッションを起動するコマンドを案内する。

```
## Worktree セットアップ完了

以下のコマンドで各セッションを起動してください:

### セッション 1: [メインのworktree]
ターミナル 1:
  cd [メインのworktreeパス]
  claude

### セッション 2: [作成したworktree]
ターミナル 2:
  cd [新しいworktreeパス]
  claude

### 作業完了後
# worktreeのブランチをマージ
  cd [メインのworktreeパス]
  git merge [ブランチ名]

# worktree を削除
  git worktree remove [worktreeパス]
```

### Step 6（オプション）: マージ支援

ユーザーが作業完了後にマージを求めた場合:

```bash
# worktree の変更を確認
cd [worktreeパス]
git log --oneline main..[ブランチ名]
git diff main...[ブランチ名] --stat

# メインに戻ってマージ
cd [メインのworktreeパス]
git merge [ブランチ名]

# コンフリクトがあれば解消を支援

# worktree を削除
git worktree remove [worktreeパス]
```

## 注意事項

- worktree 作成前に未コミットの変更がないことを確認する
- 各 worktree で依存関係のインストールが必要（ディスク容量に注意）
- 同じブランチを複数の worktree でチェックアウトすることはできない
- worktree の削除前に、必要な変更がコミット・マージされていることを確認する
- `.claude/agents/` はリポジトリの一部なので各 worktree で共有される
