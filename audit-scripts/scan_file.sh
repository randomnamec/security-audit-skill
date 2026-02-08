#!/usr/bin/env bash
# scan_file.sh - 扫描单个文件的敏感信息

set -euo pipefail

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 引入扫描逻辑
source "$(dirname "$0")/scan_staged.sh"

# 扫描单个文件
scan_single_file() {
    local file="$1"
    
    if [ ! -f "$file" ]; then
        echo "❌ 文件不存在: $file"
        exit 1
    fi
    
    echo "🔍 扫描文件: $file"
    echo "================================"
    
    # 文件信息
    local size
    size=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file" 2>/dev/null || echo "未知")
    echo "📁 大小: $size bytes"
    echo ""
    
    # 调用扫描函数
    scan_file "$file"
    
    echo ""
    echo "================================"
    if [ $HIGH_COUNT -gt 0 ]; then
        echo -e "${RED}❌ 发现高风险问题！${NC}"
        exit 1
    elif [ $MEDIUM_COUNT -gt 0 ]; then
        echo -e "${YELLOW}⚠️  发现中风险问题${NC}"
        exit 0
    else
        echo -e "${GREEN}✅ 未发现敏感信息${NC}"
        exit 0
    fi
}

# 帮助信息
show_help() {
    cat << EOF
用法: $(basename "$0") [OPTIONS] <FILE>

扫描单个文件的敏感信息

选项:
    -h, --help      显示帮助信息
    -v, --verbose   详细输出
    -q, --quiet     仅输出结果

示例:
    $(basename "$0") config.json
    $(basename "$0") --verbose secrets.txt
EOF
}

# 主逻辑
case "${1:-}" in
    -h|--help)
        show_help
        exit 0
        ;;
    -v|--verbose)
        # 详细模式已在脚本中实现
        scan_single_file "${2:-}"
        ;;
    -q|--quiet)
        # 静默模式
        source "$(dirname "$0")/scan_staged.sh" >/dev/null 2>&1
        file="${2:-}"
        if [ ! -f "$file" ]; then
            exit 1
        fi
        content=$(cat "$file" 2>/dev/null || exit 1)
        
        # 仅检查高风险
        for pattern in "${HIGH_PATTERNS[@]}"; do
            if echo "$content" | grep -Eiq "$pattern"; then
                echo "🚨 $file: 发现高风险敏感信息"
                exit 1
            fi
        done
        echo "✅ $file: 安全"
        exit 0
        ;;
    "")
        show_help
        exit 1
        ;;
    *)
        scan_single_file "$1"
        ;;
esac
