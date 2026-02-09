#!/usr/bin/env bash
# 创建 Git 标签
# 用法: tag-create.sh <name> [--message <message>] [--commit <commit>] [--push]

set -euo pipefail

NAME=""
MESSAGE=""
COMMIT="HEAD"
PUSH=false

# 解析参数
while [[ $# -gt 0 ]]; do
  case "$1" in
    --message)
      MESSAGE="${2:?--message 需要一个值}"
      shift 2
      ;;
    --commit)
      COMMIT="${2:?--commit 需要一个值}"
      shift 2
      ;;
    --push)
      PUSH=true
      shift
      ;;
    *)
      if [ -z "$NAME" ]; then
        NAME="$1"
      else
        echo "错误: 未知参数 '$1'" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [ -z "$NAME" ]; then
  echo "错误: 标签名称不能为空" >&2
  echo "用法: tag-create.sh <name> [--message <message>] [--commit <commit>] [--push]" >&2
  exit 1
fi

# 检查是否在 git 仓库中
if ! git rev-parse --is-inside-work-tree &>/dev/null; then
  echo "错误: 当前目录不是一个 Git 仓库" >&2
  exit 1
fi

# 检查标签是否已存在
if git tag -l "$NAME" | grep -q .; then
  echo "错误: 标签 '$NAME' 已存在" >&2
  exit 1
fi

# 创建标签
if [ -n "$MESSAGE" ]; then
  echo "正在创建附注标签 '$NAME' ..."
  git tag -a "$NAME" -m "$MESSAGE" "$COMMIT"
else
  echo "正在创建轻量标签 '$NAME' ..."
  git tag "$NAME" "$COMMIT"
fi

echo "标签 '$NAME' 创建成功"

# 推送到远程
if [ "$PUSH" = true ]; then
  echo "正在推送标签 '$NAME' 到远程 ..."
  git push origin "$NAME"
  echo "标签 '$NAME' 已推送到远程"
fi
