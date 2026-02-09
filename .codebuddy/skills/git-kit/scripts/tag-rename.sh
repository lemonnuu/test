#!/usr/bin/env bash
# 重命名 Git 标签（删除旧标签，创建新标签指向相同 commit）
# 用法: tag-rename.sh <old-name> <new-name> [--message <message>] [--push]

set -euo pipefail

OLD_NAME=""
NEW_NAME=""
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
      if [ -z "$OLD_NAME" ]; then
        OLD_NAME="$1"
      elif [ -z "$NEW_NAME" ]; then
        NEW_NAME="$1"
      else
        echo "错误: 未知参数 '$1'" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [ -z "$OLD_NAME" ] || [ -z "$NEW_NAME" ]; then
  echo "用法: tag-rename.sh <old-name> <new-name> [--message <message>] [--push]" >&2
  exit 1
fi

# 检查是否在 git 仓库中
if ! git rev-parse --is-inside-work-tree &>/dev/null; then
  echo "错误: 当前目录不是一个 Git 仓库" >&2
  exit 1
fi

# 检查旧标签是否存在
if ! git tag -l "$OLD_NAME" | grep -q .; then
  echo "错误: 标签 '$OLD_NAME' 不存在" >&2
  exit 1
fi

# 检查新标签名是否已被占用
if git tag -l "$NEW_NAME" | grep -q .; then
  echo "错误: 标签 '$NEW_NAME' 已存在" >&2
  exit 1
fi

# 获取旧标签指向的 commit
COMMIT_HASH=$(git rev-list -n 1 "$OLD_NAME")

# 检查是否是附注标签
TAG_TYPE=$(git cat-file -t "$OLD_NAME" 2>/dev/null || echo "commit")
if [ "$TAG_TYPE" = "tag" ]; then
  # 附注标签：如果没有通过 --message 指定新说明，则保留原始完整消息
  if [ -z "$MESSAGE" ]; then
    MESSAGE=$(git tag -l "$OLD_NAME" --format='%(contents)')
    # 去掉尾部空行（纯 bash，无平台兼容问题）
    while [[ "$MESSAGE" == *$'\n' ]]; do
      MESSAGE="${MESSAGE%$'\n'}"
    done
  fi
  echo "正在重命名附注标签 '$OLD_NAME' -> '$NEW_NAME' ..."
  git tag -a "$NEW_NAME" -m "$MESSAGE" "$COMMIT_HASH"
else
  # 轻量标签
  if [ -n "$MESSAGE" ]; then
    # 如果指定了 --message，升级为附注标签
    echo "正在重命名轻量标签 '$OLD_NAME' -> '$NEW_NAME'（升级为附注标签）..."
    git tag -a "$NEW_NAME" -m "$MESSAGE" "$COMMIT_HASH"
  else
    echo "正在重命名轻量标签 '$OLD_NAME' -> '$NEW_NAME' ..."
    git tag "$NEW_NAME" "$COMMIT_HASH"
  fi
fi

# 删除旧标签
git tag -d "$OLD_NAME" > /dev/null
echo "标签已重命名: '$OLD_NAME' -> '$NEW_NAME'"

# 同步到远程
if [ "$PUSH" = true ]; then
  echo "正在同步到远程 ..."
  git push origin "$NEW_NAME"
  git push origin --delete "$OLD_NAME" 2>/dev/null || echo "警告: 远程标签 '$OLD_NAME' 删除失败（可能远程不存在）"
  echo "远程同步完成"
fi
