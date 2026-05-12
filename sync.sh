#!/bin/bash

# Obsidian笔记同步脚本
# 用法: ./sync.sh [push|pull|auto|partial]

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 获取脚本所在目录（即仓库根目录）
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 检查是否在git仓库中
if [ ! -d ".git" ]; then
    echo -e "${RED}错误: 当前目录不是git仓库${NC}"
    exit 1
fi

# 检查网络连接
check_network() {
    if ! git ls-remote origin HEAD &>/dev/null; then
        echo -e "${RED}错误: 无法连接到GitHub，请检查网络${NC}"
        exit 1
    fi
}

# 推送本地更改到GitHub
push_changes() {
    echo -e "${BLUE}=== 推送模式 ===${NC}"

    # 检查是否有本地更改
    if [ -z "$(git status --porcelain)" ]; then
        echo -e "${YELLOW}没有本地更改需要提交${NC}"

        # 检查本地是否领先远程
        git fetch origin
        LOCAL=$(git rev-parse HEAD)
        REMOTE=$(git rev-parse origin/main)

        if [ "$LOCAL" = "$REMOTE" ]; then
            echo -e "${GREEN}本地与远程已同步${NC}"
        else
            echo -e "${YELLOW}本地有未推送的提交，正在推送...${NC}"
            git push origin main
            echo -e "${GREEN}推送完成!${NC}"
        fi
        return
    fi

    # 显示更改的文件
    echo -e "${YELLOW}以下文件已修改:${NC}"
    git status --short
    echo ""

    # 获取提交信息
    if [ -n "$1" ]; then
        COMMIT_MSG="$1"
    else
        read -p "请输入提交信息 (默认: 更新笔记): " COMMIT_MSG
        COMMIT_MSG=${COMMIT_MSG:-"更新笔记"}
    fi

    # 提交更改
    git add .
    git commit -m "$COMMIT_MSG"

    # 推送前先拉取远程更新
    echo -e "${BLUE}检查远程更新...${NC}"
    git fetch origin
    LOCAL=$(git rev-parse HEAD)
    REMOTE=$(git rev-parse origin/main)
    BASE=$(git merge-base HEAD origin/main)

    if [ "$LOCAL" != "$REMOTE" ] && [ "$LOCAL" = "$BASE" ]; then
        echo -e "${YELLOW}远程有新提交，正在合并...${NC}"
        git pull --rebase origin main
    fi

    # 推送
    git push origin main
    echo -e "${GREEN}推送完成!${NC}"
}

# 从GitHub拉取更新
pull_changes() {
    echo -e "${BLUE}=== 拉取模式 ===${NC}"

    # 检查是否有本地未提交的更改
    if [ -n "$(git status --porcelain)" ]; then
        echo -e "${YELLOW}检测到本地未提交的更改:${NC}"
        git status --short
        echo ""
        read -p "是否先提交这些更改? (y/n): " CHOICE
        if [ "$CHOICE" = "y" ] || [ "$CHOICE" = "Y" ]; then
            read -p "请输入提交信息 (默认: 更新笔记): " COMMIT_MSG
            COMMIT_MSG=${COMMIT_MSG:-"更新笔记"}
            git add .
            git commit -m "$COMMIT_MSG"
        else
            echo -e "${YELLOW}正在暂存本地更改...${NC}"
            git stash
        fi
    fi

    # 拉取远程更新
    git fetch origin
    LOCAL=$(git rev-parse HEAD)
    REMOTE=$(git rev-parse origin/main)

    if [ "$LOCAL" = "$REMOTE" ]; then
        echo -e "${GREEN}本地已是最新版本${NC}"
    else
        echo -e "${BLUE}正在拉取远程更新...${NC}"
        git pull --rebase origin main
        echo -e "${GREEN}拉取完成!${NC}"
    fi

    # 恢复暂存的更改
    if git stash list &>/dev/null; then
        echo -e "${BLUE}恢复本地更改...${NC}"
        git stash pop 2>/dev/null || true
    fi
}

# 部分同步：只同步指定文件夹
partial_push() {
    echo -e "${BLUE}=== 部分同步模式 ===${NC}"

    # 显示可用的子文件夹
    echo -e "${YELLOW}可用的文件夹:${NC}"
    for dir in */; do
        if [ -d "$dir" ]; then
            echo "  - ${dir%/}"
        fi
    done
    echo ""

    # 获取要同步的文件夹
    if [ -n "$1" ]; then
        TARGET_DIR="$1"
    else
        read -p "请输入要同步的文件夹名: " TARGET_DIR
    fi

    # 检查文件夹是否存在
    if [ ! -d "$TARGET_DIR" ]; then
        echo -e "${RED}错误: 文件夹 '$TARGET_DIR' 不存在${NC}"
        exit 1
    fi

    # 检查该文件夹是否有更改
    DIR_CHANGES=$(git status --porcelain "$TARGET_DIR")
    if [ -z "$DIR_CHANGES" ]; then
        echo -e "${YELLOW}文件夹 '$TARGET_DIR' 没有更改${NC}"
        return
    fi

    # 显示该文件夹的更改
    echo -e "${YELLOW}文件夹 '$TARGET_DIR' 中的更改:${NC}"
    echo "$DIR_CHANGES"
    echo ""

    # 获取提交信息
    read -p "请输入提交信息 (默认: 更新$TARGET_DIR): " COMMIT_MSG
    COMMIT_MSG=${COMMIT_MSG:-"更新$TARGET_DIR"}

    # 只添加指定文件夹
    git add "$TARGET_DIR"
    git commit -m "$COMMIT_MSG"

    # 推送
    check_network
    git fetch origin
    LOCAL=$(git rev-parse HEAD)
    REMOTE=$(git rev-parse origin/main)
    BASE=$(git merge-base HEAD origin/main)

    if [ "$LOCAL" != "$REMOTE" ] && [ "$LOCAL" = "$BASE" ]; then
        echo -e "${YELLOW}远程有新提交，正在合并...${NC}"
        git pull --rebase origin main
    fi

    git push origin main
    echo -e "${GREEN}部分同步完成!${NC}"
}

# 智能模式：自动判断推送还是拉取
auto_sync() {
    echo -e "${BLUE}=== 智能同步模式 ===${NC}"

    check_network
    git fetch origin

    LOCAL=$(git rev-parse HEAD)
    REMOTE=$(git rev-parse origin/main)
    BASE=$(git merge-base HEAD origin/main)
    HAS_LOCAL_CHANGES=$([ -n "$(git status --porcelain)" ] && echo "true" || echo "false")

    if [ "$HAS_LOCAL_CHANGES" = "true" ]; then
        # 有本地更改，执行推送
        push_changes
    elif [ "$LOCAL" = "$REMOTE" ]; then
        echo -e "${GREEN}本地与远程已同步，无需操作${NC}"
    elif [ "$LOCAL" = "$BASE" ]; then
        # 本地落后于远程，执行拉取
        pull_changes
    elif [ "$REMOTE" = "$BASE" ]; then
        # 本地领先于远程，执行推送
        git push origin main
        echo -e "${GREEN}推送完成!${NC}"
    else
        # 本地和远程都有新提交，需要合并
        echo -e "${YELLOW}本地和远程都有新提交，正在合并...${NC}"
        git pull --rebase origin main
        git push origin main
        echo -e "${GREEN}同步完成!${NC}"
    fi
}

# 交互式菜单
interactive_menu() {
    echo -e "${BLUE}=====================================${NC}"
    echo -e "${BLUE}    Obsidian 笔记同步工具${NC}"
    echo -e "${BLUE}=====================================${NC}"
    echo ""
    echo "1) 推送本地更改到GitHub"
    echo "2) 从GitHub拉取更新"
    echo "3) 智能同步 (自动判断)"
    echo "4) 部分同步 (指定文件夹)"
    echo "5) 查看状态"
    echo "6) 退出"
    echo ""
    read -p "请选择 (1-6): " CHOICE

    case $CHOICE in
        1) push_changes ;;
        2) pull_changes ;;
        3) auto_sync ;;
        4) partial_push ;;
        5)
            echo -e "${BLUE}=== 当前状态 ===${NC}"
            git status
            echo ""
            echo -e "${BLUE}=== 最近提交 ===${NC}"
            git log --oneline -5
            ;;
        6) echo -e "${GREEN}再见!${NC}"; exit 0 ;;
        *) echo -e "${RED}无效选择${NC}"; interactive_menu ;;
    esac
}

# 主程序
case "$1" in
    push)
        check_network
        push_changes "$2"
        ;;
    pull)
        check_network
        pull_changes
        ;;
    partial)
        check_network
        partial_push "$2"
        ;;
    auto|"")
        if [ -z "$1" ]; then
            interactive_menu
        else
            auto_sync
        fi
        ;;
    *)
        echo "用法: $0 [push|pull|auto|partial]"
        echo "  push     - 推送本地更改到GitHub"
        echo "  pull     - 从GitHub拉取更新"
        echo "  auto     - 智能同步"
        echo "  partial  - 部分同步 (指定文件夹)"
        echo "  (无参数) - 交互式菜单"
        exit 1
        ;;
esac