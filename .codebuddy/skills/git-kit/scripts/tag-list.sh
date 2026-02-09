#!/usr/bin/env bash
# 列出 Git 标签
# 用法: tag-list.sh <local|remote|all>

set -euo pipefail

SCOPE="${1:?用法: tag-list.sh <local|remote|all>}"

# 检查是否在 git 仓库中
if ! git rev-parse --is-inside-work-tree &>/dev/null; then
  echo "错误: 当前目录不是一个 Git 仓库" >&2
  exit 1
fi

get_local_tag_names() {
  git tag -l --sort=-version:refname
}

get_remote_tag_names() {
  git ls-remote --tags origin 2>/dev/null \
    | grep -v '\^{}' \
    | sed 's|.*refs/tags/||' \
    || true
}

list_local() {
  echo "=== 本地标签 ==="
  local tags
  tags=$(get_local_tag_names)
  if [ -n "$tags" ]; then
    echo "$tags" | while IFS= read -r tag; do
      git tag -l "$tag" --format='%(refname:short) | %(objecttype) | %(creatordate:short) | %(subject)'
    done
  else
    echo "(无本地标签)"
  fi
}

list_remote() {
  echo "=== 远程标签 ==="
  local remote_names
  remote_names=$(get_remote_tag_names)
  if [ -z "$remote_names" ]; then
    echo "(无远程标签)"
    return
  fi

  # 先 fetch 远程标签到本地引用，以便获取详细信息
  git fetch origin --tags --quiet 2>/dev/null || true

  echo "$remote_names" | while IFS= read -r tag; do
    [ -z "$tag" ] && continue
    if git tag -l "$tag" | grep -q .; then
      git tag -l "$tag" --format='%(refname:short) | %(objecttype) | %(creatordate:short) | %(subject)'
    else
      echo "${tag} | - | - | -"
    fi
  done
}

list_all() {
  local local_tags remote_names
  local_tags=$(get_local_tag_names)
  remote_names=$(get_remote_tag_names)

  # 计算差异
  local local_only="" remote_only=""
  if [ -n "$local_tags" ]; then
    local_only=$(comm -23 <(echo "$local_tags" | sort) <(echo "$remote_names" | sort) 2>/dev/null || true)
  fi
  if [ -n "$remote_names" ]; then
    remote_only=$(comm -13 <(echo "$local_tags" | sort) <(echo "$remote_names" | sort) 2>/dev/null || true)
  fi

  local synced=true
  [ -n "$local_only" ] && synced=false
  [ -n "$remote_only" ] && synced=false

  if [ -z "$local_tags" ] && [ -z "$remote_names" ]; then
    echo "(无标签)"
    return
  fi

  # 合并所有标签名（去重，保持版本倒序）
  # 以本地列表为基础（已按 version:refname 倒序），追加仅远程的标签
  local all_names="$local_tags"
  if [ -n "$remote_only" ]; then
    if [ -n "$all_names" ]; then
      all_names=$(printf '%s\n%s' "$all_names" "$remote_only")
    else
      all_names="$remote_only"
    fi
  fi

  if [ "$synced" = true ]; then
    echo "=== 标签列表（本地与远程已同步）==="
  else
    echo "=== 全部标签 ==="
  fi

  echo "$all_names" | while IFS= read -r tag; do
    [ -z "$tag" ] && continue
    local in_local=false in_remote=false
    echo "$local_tags" | grep -qxF "$tag" && in_local=true
    echo "$remote_names" | grep -qxF "$tag" && in_remote=true

    local suffix=""
    if [ "$in_local" = true ] && [ "$in_remote" = false ]; then
      suffix=" [仅本地]"
    elif [ "$in_local" = false ] && [ "$in_remote" = true ]; then
      suffix=" [仅远程]"
    fi

    if [ "$in_local" = true ]; then
      local detail
      detail=$(git tag -l "$tag" --format='%(refname:short) | %(objecttype) | %(creatordate:short) | %(subject)')
      echo "${detail}${suffix}"
    else
      echo "${tag} | - | - | -${suffix}"
    fi
  done

  # 有差异时展示差异摘要
  if [ "$synced" = false ]; then
    echo ""
    echo "=== 同步差异 ==="
    if [ -n "$local_only" ]; then
      echo "仅本地（未推送）: $(echo "$local_only" | tr '\n' ', ' | sed 's/,$//')"
    fi
    if [ -n "$remote_only" ]; then
      echo "仅远程（未拉取）: $(echo "$remote_only" | tr '\n' ', ' | sed 's/,$//')"
    fi
  fi
}

case "$SCOPE" in
  local)
    list_local
    ;;
  remote)
    list_remote
    ;;
  all)
    list_all
    ;;
  *)
    echo "错误: 无效的范围 '$SCOPE'，请使用 local、remote 或 all" >&2
    exit 1
    ;;
esac
