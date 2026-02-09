#!/usr/bin/env bash
# 基于最新标签推算下一个版本号
# 输出格式：patch:vX.Y.Z  minor:vX.Y.Z  major:vX.Y.Z
# 如果没有标签，默认从 v0.0.1 开始

set -euo pipefail

if ! git rev-parse --is-inside-work-tree &>/dev/null; then
  echo "错误: 当前目录不是一个 Git 仓库" >&2
  exit 1
fi

# 获取最新的语义化版本标签（仅匹配 vX.Y.Z 或 X.Y.Z 格式）
latest=$(git tag -l --sort=-version:refname | grep -E '^v?[0-9]+\.[0-9]+\.[0-9]+$' | head -n 1)

if [ -z "$latest" ]; then
  echo "patch:v0.0.1"
  echo "minor:v0.1.0"
  echo "major:v1.0.0"
  exit 0
fi

# 去掉前缀 v（如果有）
version="${latest#v}"
prefix=""
[[ "$latest" == v* ]] && prefix="v"

# 解析 major.minor.patch
IFS='.' read -r major minor patch <<< "$version"

# 确保是数字，默认为 0
major=${major:-0}
minor=${minor:-0}
patch=${patch:-0}

next_patch="${prefix}${major}.${minor}.$((patch + 1))"
next_minor="${prefix}${major}.$((minor + 1)).0"
next_major="${prefix}$((major + 1)).0.0"

echo "patch:${next_patch}"
echo "minor:${next_minor}"
echo "major:${next_major}"
