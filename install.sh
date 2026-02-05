#!/bin/bash
# AssignAgent Installer
# Supports: Claude Code, Codex, Gemini CLI, Kiro CLI
# Usage: ./install.sh

set -e

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "Installing AssignAgent..."
echo "Source: $REPO_DIR"
echo "Target: ~/.claude/"

# Create ~/.claude/skills if not exists
mkdir -p ~/.claude/skills

# Link agents directory
if [ -L ~/.claude/agents ] || [ -d ~/.claude/agents ]; then
    echo "⚠️  ~/.claude/agents already exists. Backing up to ~/.claude/agents.bak"
    rm -rf ~/.claude/agents.bak
    mv ~/.claude/agents ~/.claude/agents.bak
fi
ln -sfn "$REPO_DIR/agents" ~/.claude/agents
echo "✓ Linked agents/"

# Link skills
for skill in agent-assign agent-creator parallel-worktree; do
    if [ -L ~/.claude/skills/$skill ] || [ -d ~/.claude/skills/$skill ]; then
        echo "⚠️  ~/.claude/skills/$skill already exists. Removing..."
        rm -rf ~/.claude/skills/$skill
    fi
    ln -sfn "$REPO_DIR/skills/$skill" ~/.claude/skills/$skill
    echo "✓ Linked skills/$skill/"
done

# Link AGENTS.md (unified format for all AI coding CLIs)
if [ -L ~/.claude/AGENTS.md ] || [ -f ~/.claude/AGENTS.md ]; then
    echo "⚠️  ~/.claude/AGENTS.md already exists. Backing up..."
    mv ~/.claude/AGENTS.md ~/.claude/AGENTS.md.bak
fi
ln -sfn "$REPO_DIR/AGENTS.md" ~/.claude/AGENTS.md
echo "✓ Linked AGENTS.md"

echo ""
echo "✅ Installation complete!"
echo ""
echo "Available agents ($(ls -1 ~/.claude/agents/*.md 2>/dev/null | wc -l | tr -d ' ')):"
ls -1 ~/.claude/agents/*.md 2>/dev/null | xargs -I{} basename {} .md | sed 's/^/  - /'
echo ""
echo "Available skills:"
echo "  - /agent-assign      : Analyze project and deploy agents"
echo "  - /agent-creator     : Create new custom agents"
echo "  - /parallel-worktree : Set up parallel sessions with git worktree"
