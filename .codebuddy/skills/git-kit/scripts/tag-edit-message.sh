#!/usr/bin/env bash
# 修改 Git 标签的说明（删除旧标签，创建同名新标签并指向相同 commit）
# 用法: tag-edit-message.sh <name> --message <new-message> [--push]

set -euo pipefail

TAG_NAME=""
MESSAGE=""
PUSH=false

# 解析参数
while [[ $# -gt 0 ]]; do
  case "$1" in
    --message)
      MESSAGE="${2:?--message 需要一个值}"
      shift 2
      ;;
    --push)
      PUSH=true
      shift
      ;;
    *)
      if [ -z "$TAG_NAME" ]; then
        TAG_NAME="$1"
      else
        echo "错误: 未知参数 '$1'" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [ -z "$TAG_NAME" ] || [ -z "$MESSAGE" ]; then
  echo "用法: tag-edit-message.sh <name> --message <new-message> [--push]" >&2
  exit 1
fi

# 检查是否在 git 仓库中
if ! git rev-parse --is-inside-work-tree &>/dev/null; then
  echo "错误: 当前目录不是一个 Git 仓库" >&2
  exit 1
fi

# 检查标签是否存在
if ! git tag -l "$TAG_NAME" | grep -q .; then
  echo "错误: 标签 '$TAG_NAME' 不存在" >&2
  exit 1
fi

# 获取标签指向的 commit
COMMIT_HASH=$(git rev-list -n 1 "$TAG_NAME")

echo "正在修改标签 '$TAG_NAME' 的说明 ..."

# 删除旧标签
git tag -d "$TAG_NAME" > /dev/null

# 创建同名附注标签（使用新说明）
git tag -a "$TAG_NAME" -m "$MESSAGE" "$COMMIT_HASH"

echo "标签 '$TAG_NAME' 说明已更新"

# 同步到远程（强制覆盖同名标签）
if [ "$PUSH" = true ]; then
  echo "正在同步到远程 ..."
  git push origin -f "refs/tags/$TAG_NAME"
  echo "远程同步完成"
fi
