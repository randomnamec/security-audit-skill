#!/usr/bin/env bash
# full_audit.sh - 完整安全审计（包含未暂存文件）

set -euo pipefail

# 包含基本扫描
source "$(dirname "$0")/scan_staged.sh"

# 额外检查：GitHub 远程仓库中的敏感文件
check_github_leaks() {
    echo ""
    echo "🔍 检查 GitHub 远程仓库..."
    echo "--------------------------------"
    
    # 获取远程仓库 URL
    REMOTE_URL=$(git remote get-url origin 2>/dev/null || echo "")
    
    if [ -z "$REMOTE_URL" ]; then
        echo "⚠️  没有配置远程仓库"
        return
    fi
    
    # 检查常见的敏感文件是否已推送到远程
    local sensitive_files=(
        ".env"
        "config.json"
        "secrets.txt"
        "credentials.json"
        "*.pem"
        "*.key"
    )
    
    echo "📁 已推送到远程的文件:"
    git ls-tree -r HEAD --name-only | while read -r file; do
        for pattern in "${sensitive_files[@]}"; do
            if [[ "$file" == $pattern ]]; then
                echo -e "  ${YELLOW}⚠️${NC} $file"
            fi
        done
    done
}

# 检查 .gitignore 是否覆盖敏感文件
check_gitignore() {
    echo ""
    echo "📋 检查 .gitignore 配置..."
    echo "--------------------------------"
    
    if [ ! -f ".gitignore" ]; then
        echo -e "  ${YELLOW}⚠️${NC} 没有找到 .gitignore 文件"
        echo "    建议：创建 .gitignore 保护敏感文件"
        return
    fi
    
    local missing=()
    
    # 检查必要规则
    local required_patterns=(
        "*.log"
        "*.pem"
        "*.key"
        ".env"
        "config/*.json"
    )
    
    for pattern in "${required_patterns[@]}"; do
        if ! grep -qE "$pattern" .gitignore 2>/dev/null; then
            missing+=("$pattern")
        fi
    done
    
    if [ ${#missing[@]} -gt 0 ]; then
        echo -e "  ${YELLOW}⚠️${NC} .gitignore 缺少以下规则："
        for p in "${missing[@]}"; do
            echo "    - $p"
        done
    else
        echo -e "  ${GREEN}✅${NC} .gitignore 配置良好"
    fi
}

# 检查最近的提交历史
check_commit_history() {
    echo ""
    echo "📜 检查最近的提交历史..."
    echo "--------------------------------"
    
    # 检查最近 5 个提交
    local last_commits
    last_commits=$(git log --oneline -5 2>/dev/null || echo "")
    
    if [ -n "$last_commits" ]; then
        echo "$last_commits"
        
        # 检查是否有敏感关键词
        local sensitive_keywords=("password" "secret" "api_key" "token" "credential")
        local found=false
        
        for keyword in "${sensitive_keywords[@]}"; do
            if git log --all -p -S "$keyword" --oneline -1 >/dev/null 2>&1; then
                echo ""
                echo -e "  ${YELLOW}⚠️${NC} 发现 '$keyword' 可能在历史提交中"
                found=true
            fi
        done
        
        if [ "$found" = false ]; then
            echo -e "  ${GREEN}✅${NC} 没有发现敏感关键词"
        fi
    fi
}

# 主函数
main() {
    echo "🔒 安全审计 - 完整扫描"
    echo "================================"
    echo "📅 时间: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "📂 仓库: $(git remote get-url origin 2>/dev/null || echo '本地仓库')"
    echo ""
    
    # 基本扫描（已暂存文件）
    echo "1️⃣ 扫描已暂存文件..."
    scan_staged
    local staged_result=$?
    echo ""
    
    # 完整审计
    echo "2️⃣ 检查 GitHub 远程仓库..."
    check_github_leaks
    
    echo "3️⃣ 检查 .gitignore 配置..."
    check_gitignore
    
    echo "4️⃣ 检查提交历史..."
    check_commit_history
    
    # 总结
    echo ""
    echo "================================"
    echo "📊 完整审计结果"
    echo "================================"
    
    if [ $HIGH_COUNT -gt 0 ]; then
        echo -e "${RED}❌ 发现高风险问题！${NC}"
        echo "请立即处理上述问题"
        exit 1
    elif [ $MEDIUM_COUNT -gt 0 ]; then
        echo -e "${YELLOW}⚠️  发现中低风险问题${NC}"
        echo "建议修复后提交"
        exit 0
    else
        echo -e "${GREEN}✅ 安全状态良好${NC}"
        exit 0
    fi
}

# 运行
main "$@"
