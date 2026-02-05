* 特に指示がなければ日本語で出力してください

## Git 規約

Conventional Commits に従う:
- `feat:` 新機能 / `fix:` バグ修正 / `docs:` ドキュメント / `refactor:` リファクタリング / `test:` テスト / `chore:` ビルド・CI
- ブランチ: `feature/[機能名]`, `fix/[バグ内容]`, `docs/[内容]`

## エージェント

`agents/` ディレクトリにエージェントを配置。各エージェントのフロントマターに name, description, model, category が定義されている。

### スキル
- `/agent-assign`: プロジェクト分析 → 最適なエージェント提案・セットアップ
- `/agent-creator`: 新しいエージェントを対話的に作成
- `/parallel-worktree`: git worktree で並列セッションをセットアップ

### 並列実行
各エージェントの `category`（ReadOnly / Isolated / Mutating）で安全性を判断:
- ReadOnly + 任意 = 安全
- Isolated + 任意 = 安全
- Mutating + Mutating = 原則禁止（`/parallel-worktree` で worktree 分離すれば可能）
