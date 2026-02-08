#!/usr/bin/env bash
# auto_fix.sh - 自动修复敏感信息问题

set -euo pipefail

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

DRY_RUN=false
AUTO_FIX=false

# 占位符替换规则
declare -A PLACEHOLDERS=(
    ["sk-[a-zA-Z0-9]{20,}"]="YOUR_API_KEY_HERE"
    ["ghp_[a-zA-Z0-9]{36}"]="YOUR_GITHUB_TOKEN"
    ["AKIA[0-9A-Z]{16}"]="YOUR_AWS_KEY"
    ["-----BEGIN RSA PRIVATE KEY-----"]="# -----BEGIN RSA PRIVATE KEY-----"
    ["ntn_[a-zA-Z0-9_-]{43}"]="YOUR_NOTION_API_KEY"
    ["password.*['\"][^'\"]+['\"]"]="password=\"YOUR_PASSWORD\""
    ["apiKey.*['\"][^'\"]+['\" ]"]="apiKey=\"YOUR_API_KEY\""
)

show_help() {
    cat << EOF
用法: $(basename "$0") [OPTIONS]

自动修复敏感信息问题（仅限占位符和注释）

选项:
    -d, --dry-run    预览修复内容，不实际执行
    -h, --help       显示帮助信息

示例:
    $(basename "$0") --dry-run    # 预览
    $(basename "$0")              # 执行修复
EOF
}

# 查找并替换
find_and_replace() {
    local file="$1"
    local original_content
    local new_content
    
    original_content=$(cat "$file" 2>/dev/null || return 1)
    new_content="$original_content"
    
    # 替换高风险模式
    for pattern in "${!PLACEHOLDERS[@]}"; do
        local replacement="${PLACEHOLDERS[$pattern]}"
        
        # 使用 Perl 进行安全的原地替换
        if echo "$original_content" | grep -Eiq "$pattern"; then
            if [ "$DRY_RUN" = true ]; then
                echo -e "  ${BLUE}🔍${NC} $file"
                echo "      模式: $pattern"
                echo "      替换: $replacement"
            else
                # 创建临时文件
                local temp_file
                temp_file=$(mktemp)
                
                echo "$original_content" | perl -pe "s/$pattern/$replacement/g" > "$temp_file"
                
                # 如果内容改变，则替换
                if ! diff -q "$original_content" "$temp_file" > /dev/null 2>&1; then
                    mv "$temp_file" "$file"
                    echo -e "  ${GREEN}✅${NC} $file (已修复)"
                else
                    rm "$temp_file"
                fi
            fi
        fi
    done
}

# 主逻辑
case "${1:-}" in
    -d|--dry-run)
        DRY_RUN=true
        echo "🔍 预览模式 - 以下是将被修复的内容："
        echo ""
        ;;
    -h|--help)
        show_help
        exit 0
        ;;
    *)
        if [ "$1" != "" ] && [ "${1:0:1}" != "-" ]; then
            echo "未知参数: $1"
            show_help
            exit 1
        fi
        ;;
esac

echo "🔒 自动修复敏感信息"
echo "================================"

# 获取已暂存的文件
STAGED_FILES=$(git diff --cached --name-only 2>/dev/null || echo "")

if [ -z "$STAGED_FILES" ]; then
    echo "📁 没有已暂存的文件"
    echo ""
    echo "💡 提示：先运行 \`git add <files>\` 暂存文件"
    echo "       然后运行 $(basename "$0") 自动修复"
    exit 0
fi

echo "📁 待修复文件: $(echo "$STAGED_FILES" | wc -l)"
echo ""

FIXED_COUNT=0

# 扫描并修复
while IFS= read -r file; do
    if [ -f "$file" ]; then
        ext="${file##*.}"
        
        # 跳过二进制文件
        [[ "$ext" == "png" || "$ext" == "jpg" || "$ext" == "pdf" ]] && continue
        
        find_and_replace "$file"
    fi
done <<< "$STAGED_FILES"

echo ""
echo "================================"

if [ "$DRY_RUN" = true ]; then
    echo "🔍 预览完成"
    echo ""
    echo "💡 提示：运行 $(basename "$0") 执行修复"
else
    echo "✅ 修复完成！"
    echo ""
    echo "📝 下一步："
    echo "1. 运行 \`git status\` 查看修改"
    echo "2. 运行 \`git diff --cached\` 查看具体变更"
    echo "3. 重新扫描确认安全：audit-scripts/scan_staged.sh"
fi
