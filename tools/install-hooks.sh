#!/usr/bin/env bash
# 启用仓库自带 git 钩子（提交前自动跑 tools/check.sh）
set -e
cd "$(dirname "$0")/.."
git config core.hooksPath .githooks
echo "✓ 已启用 .githooks（pre-commit 会跑 tools/check.sh）"
