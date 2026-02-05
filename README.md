# AssignAgent

プロジェクトを分析し、最適なエージェントを自動アサインするフレームワーク。
Claude Code, Codex, Gemini CLI, Kiro 等の AI コーディング CLI で利用可能。

## インストール

```bash
git clone <this-repo> ~/agents-framework
cd ~/agents-framework
chmod +x install.sh
./install.sh
```

## 構成

```
.
├── agents/                    # エージェント定義
│   ├── codebase-explorer.md   # コードベース探索
│   ├── code-reviewer.md       # コード品質レビュー
│   ├── architect.md           # 設計・アーキテクチャ
│   ├── debugger.md            # エラー分析・修正
│   ├── tester.md              # テスト作成・実行
│   └── ... (17 agents)
├── skills/
│   ├── agent-assign/     # プロジェクト分析・エージェント配置
│   ├── agent-creator/         # エージェント対話的作成
│   └── parallel-worktree/     # git worktree 並列セッション
├── AGENTS.md                  # 共通設定（複数CLI対応）
├── install.sh                 # インストールスクリプト
└── README.md
```

## エージェント一覧

### ReadOnly（分析・レビュー専門）

| エージェント | 説明 | Model |
|-------------|------|-------|
| codebase-explorer | コードベース探索・理解 | sonnet |
| code-reviewer | コード品質レビュー | sonnet |
| architect | 設計・アーキテクチャ分析 | opus |
| security-checker | セキュリティ監査 | sonnet |
| performance-profiler | パフォーマンス分析 | sonnet |
| i18n-checker | 国際化チェック | haiku |

### Mutating（コード変更を伴う）

| エージェント | 説明 | Model |
|-------------|------|-------|
| debugger | エラー分析・修正 | sonnet |
| tester | テスト作成・実行 | sonnet |
| refactorer | リファクタリング | sonnet |
| linter | コードスタイル整形 | haiku |
| dependency-manager | 依存関係管理 | haiku |
| migration-helper | バージョン移行支援 | opus |
| db-analyst | DB設計・クエリ最適化 | sonnet |

### Isolated（独自出力先のみ）

| エージェント | 説明 | Model |
|-------------|------|-------|
| github-ops | GitHub操作 (PR/Issue) | haiku |
| web-researcher | 外部情報調査 | haiku |
| doc-writer | ドキュメント作成 | haiku |
| git-ops | Git操作 | haiku |

## スキル

### /agent-assign

プロジェクトを分析し、最適なエージェント構成を提案・配置する。

```
/agent-assign
```

1. プロジェクトの言語・フレームワーク・テストFW等を自動検出
2. 適切なエージェントを推薦
3. ユーザー確認後、`.claude/agents/` にコピー
4. `AGENTS.md`, `settings.json` 等を生成

### /agent-creator

新しいエージェントを対話的に作成する。

```
/agent-creator
```

### /parallel-worktree

git worktree を使って並列セッションをセットアップする。

```
/parallel-worktree
```

## 並列実行ルール

エージェントの `category` フィールドで並列実行の安全性を判断:

| 組み合わせ | 安全性 |
|-----------|--------|
| ReadOnly + 任意 | ✅ 安全 |
| Isolated + 任意 | ✅ 安全 |
| Mutating + Mutating | ❌ 原則禁止（worktree分離時のみ可） |

## 対応CLI

| CLI | AGENTS.md 読み込み | 備考 |
|-----|-------------------|------|
| Claude Code | ✅ 自動 | |
| Codex (OpenAI) | ✅ 自動 | |
| Kiro CLI | ✅ 自動 | ルートから読み込み |
| Gemini CLI | ⚙️ 設定 | `.gemini/settings.json` で指定 |

## ライセンス

MIT
