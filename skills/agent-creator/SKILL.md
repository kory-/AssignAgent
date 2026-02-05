---
name: agent-creator
description: |
  Interactively creates a new custom agent. Use when the user wants to create, add,
  or define a new agent for their workflow.
user-invocable: true
---

# Agent Creator スキル

新しいエージェントを対話的に作成し、`~/.claude/agents/` に配置するスキル。
既存エージェントのパターンに沿った一貫性のあるエージェント定義を生成する。

## 実行フロー

### Step 1: 既存エージェントの把握

まず `~/.claude/agents/` を Glob でスキャンし、既存エージェントの一覧を把握する。
各ファイルの先頭（フロントマター部分）を Read で読み取り、name と description を収集する。

```
既存エージェント:
- code-reviewer: コード品質レビュー (ReadOnly/sonnet)
- debugger: エラー分析・修正 (Mutating/sonnet)
- ...
```

これにより、既に存在する役割との重複を避ける。

### Step 2: ユーザーにヒアリング

以下を対話的に確認する:

1. **役割**: このエージェントは何をするか？（1-2文で）
2. **名前**: ファイル名（kebab-case）。役割から自動提案してもよい
3. **カテゴリ**: 以下の3つから選択
   - `ReadOnly`: 分析・レビューのみ。コード変更しない
   - `Isolated`: 独自の出力先のみ書き込み。他のソースコードと競合しない
   - `Mutating`: ソースコードを変更する
4. **モデル**: 以下から推奨を提案
   - `haiku`: 定型的な操作、検出・分類、低コスト
   - `sonnet`: 分析+修正のバランス（デフォルト推奨）
   - `opus`: 高度な設計判断、複雑なタスク

### Step 3: フロントマター自動構成

カテゴリに基づいてフロントマターを構成する:

#### ReadOnly の場合
```yaml
---
name: [名前]
description: [説明]
tools: Read, Grep, Glob, Bash
disallowedTools: Write, Edit
model: [モデル]
permissionMode: plan
category: ReadOnly
---
```

#### Isolated の場合
```yaml
---
name: [名前]
description: [説明]
tools: [役割に応じて選択]
model: [モデル]
permissionMode: [default or acceptEdits]
category: Isolated
---
```

#### Mutating の場合
```yaml
---
name: [名前]
description: [説明]
tools: [役割に応じて選択]
model: [モデル]
permissionMode: acceptEdits
category: Mutating
---
```

### Step 4: プロンプト本文の生成

以下の構造で本文を生成する。既存エージェントのパターンに合わせる:

```markdown
# [名前] エージェント

あなたは[役割]の専門家です。[概要説明]。

## [主要な手順/ワークフロー]

### 1. [ステップ1]
[詳細]

### 2. [ステップ2]
[詳細]

## [チェックリスト/カテゴリ（該当する場合）]

## 出力フォーマット

[テンプレート]

## 注意事項

- [カテゴリに応じた制約]
- 日本語で出力する
```

**カテゴリ別の注意事項テンプレート:**

- ReadOnly: 「コードを変更する権限はない。分析結果の報告のみを行う」
- Isolated: 「他のソースコードと競合する変更は行わない」
- Mutating: 「変更前にテストが通ることを確認する」「最小限の変更を心がける」

### Step 5: ファイル書き込みと確認

1. 生成した内容をユーザーに表示して確認を得る
2. `~/.claude/agents/[名前].md` に Write で書き込む
3. 作成結果を報告:

```
## 作成完了

- ファイル: ~/.claude/agents/[名前].md
- カテゴリ: [ReadOnly/Isolated/Mutating]
- モデル: [haiku/sonnet/opus]

このエージェントは自動的にエージェントライブラリに追加されました。
/agent-assign を実行すると、プロジェクトへの推薦候補に含まれます。
```

## 既存エージェントの編集

ユーザーが「既存のエージェントを編集したい」と言った場合:

1. `~/.claude/agents/` をスキャンして一覧表示
2. 編集対象を選択させる
3. 現在の内容を Read で表示
4. 変更内容をヒアリング
5. Edit で更新

## エージェント設計のベストプラクティス

作成時に以下のガイドラインに従う:

- **description は具体的に**: 何をするか、いつ使うかが分かるように
- **tools は最小限に**: 必要なツールだけを許可する
- **出力フォーマットを明確に**: 構造化された出力を定義する
- **制約を明記**: できないこと/やらないことを明示する
- **既存エージェントとの一貫性**: 命名、構造、トーンを統一する
