# 並列実行パターン

## 権限カテゴリ

| カテゴリ | 説明 | 該当エージェント |
|---------|------|---------------|
| **ReadOnly (R)** | コード読み取りのみ。変更不可 | code-reviewer, architect, security-checker, performance-profiler, i18n-checker |
| **Isolated (I)** | 独自の出力先のみ書き込み。他ファイルと競合しない | github-ops, web-researcher, doc-writer |
| **Mutating (M)** | ソースコードを変更する | tester, debugger, refactorer, dependency-manager, linter, migration-helper, db-analyst |

## 互換性マトリクス

| 組み合わせ | 安全性 | 理由 | 例 |
|-----------|--------|------|---|
| R + R | 常に安全 | 両方とも読み取りのみ | code-reviewer + security-checker + architect |
| R + I | 常に安全 | 書き込み先が競合しない | architect + web-researcher |
| R + M | 安全 | Rは書き込まないため競合しない | code-reviewer + tester |
| I + I | 安全 | 書き込み先が異なる | github-ops + doc-writer |
| I + M | 安全 | Iの書き込み先はMと競合しない | web-researcher + debugger |
| **M + M** | **原則禁止** | 同じファイルを同時に変更するリスク | debugger + refactorer |

## 安全な並列パターン例

### パターン1: フルレビュー（全てReadOnly）
```
並列実行:
  - code-reviewer: コード品質チェック
  - security-checker: セキュリティ監査
  - architect: 設計レビュー
  - performance-profiler: パフォーマンス分析
```

### パターン2: 調査 + レビュー（ReadOnly + Isolated）
```
並列実行:
  - architect: 設計分析
  - web-researcher: 技術調査
```

### パターン3: レビュー + テスト（ReadOnly + Mutating）
```
並列実行:
  - code-reviewer: コードレビュー
  - tester: テスト作成・実行
```

### パターン4: 修正 + ドキュメント（Mutating + Isolated）
```
並列実行:
  - debugger: バグ修正
  - doc-writer: ドキュメント更新
```

### パターン5: CI的パイプライン
```
ステージ1（並列・ReadOnly）:
  - code-reviewer
  - security-checker
  - i18n-checker

ステージ2（並列・Mixed）:
  - tester（Mutating）
  - doc-writer（Isolated）

ステージ3（順次・Mutating）:
  - linter --fix
  - debugger（ステージ1,2で見つかった問題の修正）
```

## Mutating + Mutating が必要な場合: Worktree パターン

同じリポジトリで複数のMutatingエージェントを安全に並列実行するには `git worktree` を使用する。

**`/parallel-worktree` スキルで自動セットアップ可能。**

### パターン

#### Writer/Reviewer（Claude Code 公式推奨）
- セッション 1 (Writer): 実装・修正
- セッション 2 (Reviewer): 新しい文脈でレビュー → Writer にフィードバック
- コード品質が向上する

#### 独立タスク並列
- セッション 1: feature/A を実装
- セッション 2: fix/B を修正
- 互いに無関係なタスクを同時進行

### 注意事項
- worktree 作成前に未コミットの変更がないことを確認
- 各 worktree で依存関係のインストールが必要
- 同じブランチを複数の worktree でチェックアウト不可
- `.claude/agents/` はリポジトリの一部なので各 worktree で共有される

## ベストプラクティス

1. **並列実行前にコミット**: 作業途中のファイルがない状態で開始
2. **ReadOnly を優先**: まず ReadOnly エージェントで分析、その後 Mutating で修正
3. **Mutating は1つずつ**: 特別な理由がない限り、Mutating エージェントは順次実行
4. **結果の確認**: 並列実行後は必ず `git diff` で変更を確認
5. **テストで検証**: 複数エージェントの変更適用後はテストを実行
