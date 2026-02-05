---
name: agent-assign
description: |
  Analyzes a project and proposes the optimal agent configuration. Use when setting up a new project,
  deploying agents, or when the user says "set up the project" or "deploy agents".
user-invocable: true
---

# Agent Assign スキル

プロジェクトを分析し、最適なエージェント構成を提案・コピーするスキル。
エージェントの管理は静的カタログではなく、`~/.claude/agents/` ディレクトリの動的スキャンで行う。

## 実行フロー

### Step 1: エージェントライブラリのスキャン

`~/.claude/agents/*.md` を Glob で取得し、各ファイルのフロントマター（先頭20行程度）を Read で読む。
name, description, model, category を収集してエージェント一覧を構築する。

```
利用可能なエージェント:
- code-reviewer (sonnet/ReadOnly): コード品質レビュー
- debugger (sonnet/Mutating): エラー分析・修正
- tester (sonnet/Mutating): テスト作成・実行
- ...
```

**重要**: ここでは静的な一覧を参照しない。常にディレクトリの実際の内容をスキャンする。
新しいエージェントが追加されていれば自動的に候補に含まれる。

### Step 2: プロジェクト分析（プロンプトベース）

シェルスクリプトではなく、Glob / Read / Bash を使ってプロジェクトの特性をLLMとして直接判断する。

#### 調査項目

以下をGlob/Readで確認する:

**プロジェクトルートのファイル群:**
```
Glob: *
```
ルートにあるファイルから言語、フレームワーク、ビルドツール、設定ファイルを読み取る。

**主要な設定ファイル（存在すれば Read）:**
- `package.json` → 言語(JS/TS)、フレームワーク、テストFW、リンター、依存関係
- `pyproject.toml` / `requirements.txt` → Python関連
- `Cargo.toml` → Rust関連
- `go.mod` → Go関連
- `Gemfile` → Ruby関連
- `composer.json` → PHP関連

**ディレクトリ構造:**
```
Glob: */
```
主要ディレクトリ（src/, app/, test/, .github/ 等）の存在を確認。

**CI/CD・インフラ:**
- `.github/workflows/` の存在
- `Dockerfile`, `docker-compose.yml` の存在

**Git:**
```bash
git remote get-url origin 2>/dev/null
```

#### 判断のポイント

LLMとして柔軟に判断する。ハードコードされたルールではなく:

- 設定ファイルの内容から使用技術を推定
- ディレクトリ構造からアーキテクチャを推定
- 新しい言語やフレームワークでも、設定ファイルのパターンから推定可能
- 判断に迷う場合はユーザーに確認

### Step 3: マッチングと推薦

Step 1 で収集したエージェント一覧と、Step 2 で把握したプロジェクト特性を突き合わせる。

**マッチング基準:**
- 各エージェントの `description` とプロジェクトの特性を照合
- プロジェクトに関連性が高い順にランク付け
- 関連性を「高（推薦）/ 中（オプション）/ 低（不要）」の3段階で判定

**推薦の判断例（LLMが柔軟に判断）:**
- **常に推薦（コアセット）**: codebase-explorer, code-reviewer, debugger, architect
- テスト関連の設定がある → tester, refactorer を推薦
- GitHubリモートがある → github-ops を推薦
- API routes や .env がある → security-checker を推薦
- DB/ORM 関連の設定がある → db-analyst を推薦
- i18n 関連の設定がある → i18n-checker を推薦

### Step 4: ユーザーに結果を表示して確認

以下の形式で分析結果と推薦を表示:

```
## プロジェクト分析結果

### 検出情報
- 言語: [検出結果]
- フレームワーク: [検出結果]
- テスト: [検出結果]
- CI/CD: [検出結果]
- DB: [検出結果]
- その他: [特筆すべき特性]

### 推薦エージェント

#### 推薦（プロジェクトに適合）
- [x] code-reviewer - コード品質レビュー
- [x] debugger - エラー分析・修正
- [x] tester - テスト作成・実行（[理由]）
- ...

#### オプション（必要に応じて追加）
- [ ] migration-helper - バージョン移行支援
- [ ] performance-profiler - パフォーマンス分析
- ...

追加・除外したいエージェントはありますか？
```

ユーザーの確認を待ち、追加・除外の要望を反映する。

### Step 5: エージェントコピー

承認されたエージェントをプロジェクトの `.claude/agents/` にコピー:

```bash
mkdir -p .claude/agents
cp ~/.claude/agents/[name].md .claude/agents/
```

**既存ファイルがある場合**: 上書き前にユーザーに確認する。

### Step 6: プロジェクト設定生成

以下の設定ファイルを生成する。既存がある場合は内容を確認し、マージを提案。

#### 6a. AGENTS.md（プロジェクトルート）

**複数CLI対応のため、プロジェクトルートに `AGENTS.md` を生成する。**

対応CLI:
- **Claude Code**: AGENTS.md を自動読み込み
- **Codex (OpenAI)**: AGENTS.md を標準で読み込み
- **Gemini CLI**: settings.json で `"instructionFile": "AGENTS.md"` を設定
- **Kiro CLI**: `.kiro/steering/agents.md` へシンボリックリンク or コピー

**書くべき内容（Claude が推測できない情報のみ）:**
- ビルド・テスト・リントの具体的なコマンド（例: `npm run test`, `pytest -x`）
- プロジェクト固有のコーディング規約（デフォルトと異なるもの）
- ブランチ命名・PR慣例
- アーキテクチャ上の制約や決定事項
- 開発環境の注意点（必要な環境変数等）
- **タスク実行ガイドライン**（後述）

**書かない内容:**
- 一般的なベストプラクティス（Claude が既に知っている）
- 言語の標準規約
- 詳細なドキュメント（リンクで済ませる）

##### タスク実行ガイドライン（AGENTS.md に含める）

以下のセクションを生成する AGENTS.md に追加する。配置したエージェントに応じて内容を調整する。

```markdown
## タスク実行ガイドライン

タスクを受けたら、直接作業を始めず、まず以下のプロセスに従う。

### 1. タスク分類

| 種類 | 例 | 特徴 |
|------|---|------|
| 実装系 | 機能追加、バグ修正、リファクタリング | コード変更を伴う |
| 調査系 | 技術調査、原因分析、コードベース理解 | 情報収集が主目的 |
| 運用系 | PR作成、依存更新、リリース | 定型的な操作 |

### 2. 規模判定

| 規模 | 判断基準 | エージェント活用度 |
|------|---------|----------------|
| 小 | 1ファイル、変更箇所が明確 | 最小限（直接作業も可） |
| 中 | 複数ファイル、設計判断あり | 探索→設計→実装→レビュー |
| 大 | アーキテクチャに影響、複数機能 | フル活用 + worktree |

### 3. エージェント選定

タスク種類と規模に応じて、以下から適切なエージェントを選ぶ:

#### 実装系タスク
1. **事前調査**（中規模以上で実施）
   - `codebase-explorer`: 現状のコード構造を把握
   - `web-researcher`: 外部ライブラリ・API仕様を調査（必要時）
   - `architect`: 設計方針を策定（大規模時）

2. **実装準備**（大規模時）
   - `/parallel-worktree`: 安全な作業ブランチを作成

3. **実装後**
   - `tester`: テストを作成・実行
   - `code-reviewer`: コード品質をレビュー
   - `security-checker`: セキュリティ観点でレビュー（API/認証関連時）
   - `linter`: コードスタイルを整形

4. **完了処理**
   - `github-ops`: PR作成（GitHub利用時）

#### 調査系タスク
- `codebase-explorer`: 内部コードの調査
- `web-researcher`: 外部情報の調査
- `architect`: 設計・アーキテクチャの分析

#### 運用系タスク
- `github-ops`: PR/Issue操作
- `dependency-manager`: 依存関係の更新
- `doc-writer`: ドキュメント作成・更新

### 4. 実行と報告

- 各エージェントの結果を統合して最終成果物を作成
- ReadOnly エージェントは並列実行可能
- Mutating エージェント同士は順次実行（または worktree で分離）
```

**カスタマイズ:**
- 配置したエージェントのみをリストに含める
- プロジェクトの特性に応じて推奨フローを調整
  - テストFWがない → tester の記述を調整（「テスト追加を検討」等）
  - GitHub以外 → github-ops を除外
  - セキュリティ重視 → security-checker を常に実行に変更

#### 6b. settings.json

`.claude/settings.json` に基本的な権限設定を生成:

```json
{
  "permissions": {
    "allow": [
      "Bash(npm run *)",
      "Bash(git status)",
      "Bash(git diff *)",
      "Bash(git log *)",
      "Read",
      "Glob",
      "Grep"
    ],
    "deny": [
      "Bash(rm -rf *)",
      "Bash(sudo *)"
    ]
  }
}
```

**カスタマイズ:** プロジェクトの検出結果に応じて allow リストを調整する:
- テストFW検出 → `Bash([テストコマンド])` を allow
- リンター検出 → `Bash([リントコマンド])` を allow
- Docker検出 → `Bash(docker *)` を allow（ユーザー確認後）

#### 6c. rules/（必要に応じて）

プロジェクトが特定の技術スタックを持つ場合、`.claude/rules/` にパス特定ルールを生成する。

例: フロントエンド + バックエンドの構成
```
.claude/rules/frontend.md  (paths: src/components/**)
.claude/rules/backend.md   (paths: src/api/**)
```

各ルールファイルの形式:
```markdown
---
paths:
  - src/components/**
---

- React コンポーネントは関数コンポーネントで記述
- [プロジェクト固有のルール]
```

**判断基準:** 明確に異なるドメイン（フロントエンド/バックエンド、モノレポのパッケージ等）が存在する場合のみ生成。小規模プロジェクトでは不要。

#### 6d. 他CLI対応（オプション）

ユーザーが Gemini CLI や Kiro CLI も使用する場合、追加の設定を行う:

##### Gemini CLI 対応
`.gemini/settings.json` を生成（または更新）:
```json
{
  "instructionFile": "AGENTS.md"
}
```

##### Kiro CLI 対応
`.kiro/steering/` に AGENTS.md へのシンボリックリンクを作成:
```bash
mkdir -p .kiro/steering
ln -sf ../../AGENTS.md .kiro/steering/agents.md
```

**注意**: これらは明示的にユーザーが要求した場合のみ実行する。デフォルトでは AGENTS.md の生成のみ。

## 並列実行ガイド

エージェントのフロントマターに含まれる `category` フィールドで並列実行の安全性を判断する。
詳細は `~/.claude/skills/agent-assign/references/parallel_patterns.md` を参照。

基本ルール:
- `ReadOnly` + 任意 = 安全
- `Isolated` + 任意（Mutating含む） = 安全
- `Mutating` + `Mutating` = 原則禁止（git worktree使用時のみ可）
