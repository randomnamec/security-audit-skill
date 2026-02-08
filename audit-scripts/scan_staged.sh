#!/usr/bin/env bash
# scan_staged.sh - 扫描已暂存文件的敏感信息

set -euo pipefail

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 风险等级
SEVERITY_HIGH="🚨"
SEVERITY_MEDIUM="⚠️"
SEVERITY_LOW="ℹ️"

# 计数
HIGH_COUNT=0
MEDIUM_COUNT=0
LOW_COUNT=0
ISSUES=()

echo "🔍 安全审计 - 扫描已暂存文件"
echo "================================"
echo ""

# 检查是否是 git 仓库
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "❌ 错误：当前目录不是 Git 仓库"
    exit 1
fi

# 获取已暂存的文件
STAGED_FILES=$(git diff --cached --name-only 2>/dev/null || echo "")

if [ -z "$STAGED_FILES" ]; then
    echo "📁 没有已暂存的文件"
    exit 0
fi

echo "📁 待扫描文件: $(echo "$STAGED_FILES" | wc -l)"
echo ""

# 忽略的文件
IGNORE_EXTENSIONS="\.png|\.jpg|\.jpeg|\.gif|\.ico|\.pdf|\.zip|\.tar\.gz|\.tar|\.gz|\.min\.js|\.min\.css|\.db|\.sqlite"

# 扫描函数
scan_file() {
    local file="$1"
    local ext="${file##*.}"
    
    # 检查是否忽略
    if [[ "$ext" =~ ^($IGNORE_EXTENSIONS)$ ]]; then
        return
    fi
    
    # 检查文件是否存在
    [ ! -f "$file" ] && return
    
    # 检查文件大小（跳过 > 10MB）
    local size
    size=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file" 2>/dev/null || echo "0")
    [ "$size" -gt 10485760 ] && return
    
    local content
    content=$(cat "$file" 2>/dev/null || return)
    
    # 高风险检测
    if echo "$content" | grep -E 'sk-[a-zA-Z0-9]{20,}' -q; then
        local match=$(echo "$content" | grep -Eo 'sk-[a-zA-Z0-9]{20,}' | head -1 | cut -c1-50)
        echo -e " ${RED}🚨${NC} $file"
        echo "    类型: API Key"
        echo "    内容: $match..."
        HIGH_COUNT=$((HIGH_COUNT + 1))
        ISSUES+=("HIGH|$file|API Key|$match")
    fi
    
    if echo "$content" | grep -E 'ghp_[a-zA-Z0-9]{36}' -q; then
        local match=$(echo "$content" | grep -Eo 'ghp_[a-zA-Z0-9]{36}' | head -1 | cut -c1-50)
        echo -e " ${RED}🚨${NC} $file"
        echo "    类型: GitHub Token"
        echo "    内容: $match..."
        HIGH_COUNT=$((HIGH_COUNT + 1))
        ISSUES+=("HIGH|$file|GitHub Token|$match")
    fi
    
    if echo "$content" | grep -E 'AKIA[0-9A-Z]{16}' -q; then
        local match=$(echo "$content" | grep -Eo 'AKIA[0-9A-Z]{16}' | head -1 | cut -c1-50)
        echo -e " ${RED}🚨${NC} $file"
        echo "    类型: AWS Key"
        echo "    内容: $match..."
        HIGH_COUNT=$((HIGH_COUNT + 1))
        ISSUES+=("HIGH|$file|AWS Key|$match")
    fi
    
    if echo "$content" | grep -E 'ntn_[a-zA-Z0-9_-]{43}' -q; then
        local match=$(echo "$content" | grep -Eo 'ntn_[a-zA-Z0-9_-]{43}' | head -1 | cut -c1-50)
        echo -e " ${RED}🚨${NC} $file"
        echo "    类型: Notion API Key"
        echo "    内容: $match..."
        HIGH_COUNT=$((HIGH_COUNT + 1))
        ISSUES+=("HIGH|$file|Notion API Key|$match")
    fi
    
    if echo "$content" | grep -E 'AIza[0-9A-Za-z\\-_]{35}' -q; then
        local match=$(echo "$content" | grep -Eo 'AIza[0-9A-Za-z\\-_]{35}' | head -1 | cut -c1-50)
        echo -e " ${RED}🚨${NC} $file"
        echo "    类型: Google API Key"
        echo "    内容: $match..."
        HIGH_COUNT=$((HIGH_COUNT + 1))
        ISSUES+=("HIGH|$file|Google API Key|$match")
    fi
    
    # 中风险检测
    if echo "$content" | grep -E 'cli_a[0-9a-f]{16,}' -q; then
        local match=$(echo "$content" | grep -Eo 'cli_a[0-9a-f]{16,}' | head -1 | cut -c1-50)
        echo -e " ${YELLOW}⚠️${NC} $file"
        echo "    类型: App Secret"
        echo "    内容: $match..."
        MEDIUM_COUNT=$((MEDIUM_COUNT + 1))
        ISSUES+=("MEDIUM|$file|App Secret|$match")
    fi
    
    if echo "$content" | grep -E 'Authorization:.*Bearer' -q; then
        echo -e " ${YELLOW}⚠️${NC} $file"
        echo "    类型: Authorization Header"
        MEDIUM_COUNT=$((MEDIUM_COUNT + 1))
        ISSUES+=("MEDIUM|$file|Authorization Header|")
    fi
    
    if echo "$content" | grep -E 'mysql://[^:]+:[^@]+@|postgres://[^:]+:[^@]+@|mongodb://[^:]+:[^@]+@' -q; then
        echo -e " ${YELLOW}⚠️${NC} $file"
        echo "    类型: Database URL with password"
        MEDIUM_COUNT=$((MEDIUM_COUNT + 1))
        ISSUES+=("MEDIUM|$file|Database URL|")
    fi
    
    if echo "$content" | grep -E '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' -q; then
        local match=$(echo "$content" | grep -Eo '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | head -1)
        echo -e " ${YELLOW}⚠️${NC} $file"
        echo "    类型: IP Address"
        echo "    内容: $match"
        MEDIUM_COUNT=$((MEDIUM_COUNT + 1))
        ISSUES+=("MEDIUM|$file|IP Address|$match")
    fi
    
    # 低风险检测
    if echo "$content" | grep -E '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}' -q; then
        local match=$(echo "$content" | grep -Eo '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}' | head -1)
        echo -e " ${BLUE}ℹ️${NC} $file"
        echo "    类型: Email"
        echo "    内容: $match"
        LOW_COUNT=$((LOW_COUNT + 1))
        ISSUES+=("LOW|$file|Email|$match")
    fi
    
    if echo "$content" | grep -E 'your_api_key|your_api_secret|your_password|YOUR_TOKEN_HERE' -q; then
        echo -e " ${BLUE}ℹ️${NC} $file"
        echo "    类型: Placeholder"
        LOW_COUNT=$((LOW_COUNT + 1))
        ISSUES+=("LOW|$file|Placeholder|")
    fi
}

# 扫描所有已暂存文件
while IFS= read -r file; do
    scan_file "$file"
done <<< "$STAGED_FILES"

# 输出报告
echo ""
echo "================================"
echo "📊 扫描结果摘要"
echo "================================"
echo -e "🚨 高风险: ${RED}$HIGH_COUNT${NC}"
echo -e "⚠️  中风险: ${YELLOW}$MEDIUM_COUNT${NC}"
echo -e "ℹ️  低风险: ${BLUE}$LOW_COUNT${NC}"
echo ""

# 决定退出码
if [ $HIGH_COUNT -gt 0 ]; then
    echo -e "${RED}❌ 安全审计未通过！${NC}"
    echo ""
    echo "处理建议："
    echo "1. 编辑文件移除敏感信息"
    echo "2. 运行 \`git add <file>\` 重新暂存"
    echo "3. 重新执行扫描"
    exit 1
elif [ $MEDIUM_COUNT -gt 0 ]; then
    echo -e "${YELLOW}⚠️  发现中风险问题${NC}"
    echo "建议检查并修复后提交"
    exit 0
else
    echo -e "${GREEN}✅ 安全审计通过！${NC}"
    exit 0
fi
