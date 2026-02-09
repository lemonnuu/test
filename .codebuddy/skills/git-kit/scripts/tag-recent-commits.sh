#!/usr/bin/env bash
# 获取自上一个标签以来的 commit 列表
# 如果没有标签，获取最近 10 条 commit

set -euo pipefail

if ! git rev-parse --is-inside-work-tree &>/dev/null; then
  echo "错误: 当前目录不是一个 Git 仓库" >&2
  exit 1
fi

# 获取最新标签
latest=$(git tag -l --sort=-version:refname | head -n 1)

if [ -n "$latest" ]; then
  commits=$(git log "${latest}..HEAD" --oneline --no-decorate 2>/dev/null)
  if [ -z "$commits" ]; then
    echo "(no new commits since ${latest})"
  else
    echo "$commits"
  fi
else
  git log -10 --oneline --no-decorate
fi
