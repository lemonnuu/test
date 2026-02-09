#!/usr/bin/env bash
# 删除 Git 标签
# 用法: tag-delete.sh <name> <local|remote|both>

set -euo pipefail

NAME="${1:?用法: tag-delete.sh <name> <local|remote|both>}"
SCOPE="${2:?用法: tag-delete.sh <name> <local|remote|both>}"

# 检查是否在 git 仓库中
if ! git rev-parse --is-inside-work-tree &>/dev/null; then
  echo "错误: 当前目录不是一个 Git 仓库" >&2
  exit 1
fi

delete_local() {
  if ! git tag -l "$NAME" | grep -q .; then
    echo "错误: 本地标签 '$NAME' 不存在" >&2
    return 1
  fi
  echo "正在删除本地标签 '$NAME' ..."
  git tag -d "$NAME"
  echo "本地标签 '$NAME' 已删除"
}

delete_remote() {
  echo "正在删除远程标签 '$NAME' ..."
  if git push origin --delete "$NAME"; then
    echo "远程标签 '$NAME' 已删除"
  else
    echo "警告: 删除远程标签失败（可能远程不存在该标签）" >&2
    return 1
  fi
}

case "$SCOPE" in
  local)
    delete_local
    ;;
  remote)
    delete_remote
    ;;
  both)
    # 本地删除失败不阻止远程删除
    delete_local || echo "跳过本地删除"
    delete_remote || echo "跳过远程删除"
    ;;
  *)
    echo "错误: 无效的范围 '$SCOPE'，请使用 local、remote 或 both" >&2
    exit 1
    ;;
esac
