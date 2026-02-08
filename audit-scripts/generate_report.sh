#!/usr/bin/env bash
# generate_report.sh - 生成 HTML 安全报告

set -euo pipefail

OUTPUT_DIR="${1:-.}"
TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
OUTPUT_FILE="security_report_${TIMESTAMP}.html"

# 扫描函数（复用 scan_staged.sh 的逻辑）
scan_and_collect() {
    local issues=()
    local high_count=0
    local medium_count=0
    local low_count=0
    
    STAGED_FILES=$(git diff --cached --name-only 2>/dev/null || echo "")
    
    # 高风险模式
    HIGH_PATTERNS=(
        'sk-[a-zA-Z0-9]{20,}'
        'ghp_[a-zA-Z0-9]{36}'
        'AKIA[0-9A-Z]{16}'
        '-----BEGIN RSA PRIVATE KEY-----'
        'ntn_[a-zA-Z0-9_-]{43}'
    )
    
    while IFS= read -r file; do
        [ ! -f "$file" ] && continue
        
        content=$(cat "$file" 2>/dev/null || continue)
        
        for pattern in "${HIGH_PATTERNS[@]}"; do
            if echo "$content" | grep -Eiq "$pattern"; then
                high_count=$((high_count + 1))
                issues+=("HIGH|$file|$pattern")
            fi
        done
    done <<< "$STAGED_FILES"
    
    echo "$high_count|${#issues[@]}"
}

# 生成 HTML
generate_html() {
    local high_count=$1
    local total_issues=$2
    
    cat > "$OUTPUT_DIR/$OUTPUT_FILE" << 'HTML'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>安全审计报告</title>
    <style>
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            max-width: 900px;
            margin: 0 auto;
            padding: 20px;
            background: #f5f5f5;
        }
        .header {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 30px;
            border-radius: 10px;
            margin-bottom: 20px;
        }
        .header h1 { margin: 0; }
        .header p { margin: 10px 0 0 0; opacity: 0.9; }
        .summary {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
            gap: 15px;
            margin-bottom: 30px;
        }
        .card {
            background: white;
            padding: 20px;
            border-radius: 8px;
            text-align: center;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }
        .card.high { border-top: 4px solid #e74c3c; }
        .card.medium { border-top: 4px solid #f39c12; }
        .card.low { border-top: 4px solid #3498db; }
        .card h2 { margin: 0; font-size: 36px; }
        .card p { margin: 5px 0 0 0; color: #666; }
        .issue {
            background: white;
            padding: 20px;
            border-radius: 8px;
            margin-bottom: 15px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }
        .issue.high { border-left: 4px solid #e74c3c; }
        .issue.medium { border-left: 4px solid #f39c12; }
        .issue h3 { margin: 0 0 10px 0; }
        .issue code {
            background: #f8f9fa;
            padding: 2px 6px;
            border-radius: 4px;
            font-size: 14px;
        }
        .badge {
            display: inline-block;
            padding: 4px 12px;
            border-radius: 20px;
            font-size: 12px;
            font-weight: bold;
            color: white;
        }
        .badge.high { background: #e74c3c; }
        .badge.medium { background: #f39c12; }
        .badge.low { background: #3498db; }
        .footer {
            margin-top: 30px;
            text-align: center;
            color: #666;
            font-size: 14px;
        }
        .safe {
            background: linear-gradient(135deg, #11998e 0%, #38ef7d 100%);
            color: white;
            padding: 40px;
            border-radius: 10px;
            text-align: center;
        }
        .safe h2 { margin: 0; }
    </style>
</head>
<body>
HTML

    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local repo_url=$(git remote get-url origin 2>/dev/null || echo "本地仓库")
    
    cat >> "$OUTPUT_DIR/$OUTPUT_FILE" << HTML
    <div class="header">
        <h1>🔒 安全审计报告</h1>
        <p>生成时间: $timestamp | 仓库: $repo_url</p>
    </div>
    
    <div class="summary">
        <div class="card high">
            <h2>$high_count</h2>
            <p>🚨 高风险</p>
        </div>
        <div class="card medium">
            <h2>$medium_count</h2>
            <p>⚠️ 中风险</p>
        </div>
        <div class="card low">
            <h2>$low_count</h2>
            <p>ℹ️ 低风险</p>
        </div>
    </div>
    
    <h2>📋 详细问题</h2>
HTML

    if [ "$high_count" -eq 0 ] && [ "$medium_count" -eq 0 ] && [ "$low_count" -eq 0 ]; then
        cat >> "$OUTPUT_DIR/$OUTPUT_FILE" << 'HTML'
        <div class="safe">
            <h2>✅ 安全审计通过！</h2>
            <p>未发现敏感信息泄漏问题</p>
        </div>
HTML
    else
        # 输出问题列表
        while IFS='|' read -r severity file pattern; do
            cat >> "$OUTPUT_DIR/$OUTPUT_FILE" << HTML
        <div class="issue $severity">
            <h3>📁 $file</h3>
            <span class="badge $severity">$severity</span>
            <p>匹配模式: <code>$pattern</code></p>
        </div>
HTML
        done <<< "$ISSUES"
    fi
    
    cat >> "$OUTPUT_DIR/$OUTPUT_FILE" << 'HTML'
    <div class="footer">
        <p>由 OpenClaw Security Audit Skill 生成</p>
    </div>
</body>
</html>
HTML
}

# 主逻辑
case "${1:-}" in
    -h|--help)
        echo "用法: $(basename "$0") [OUTPUT_DIR]"
        echo ""
        echo "生成 HTML 格式的安全审计报告"
        echo ""
        echo "示例:"
        echo "  $(basename "$0")           # 当前目录"
        echo "  $(basename "$0") ~/reports # 指定输出目录"
        exit 0
        ;;
esac

echo "🔒 生成安全审计报告..."
echo "📁 输出目录: $OUTPUT_DIR"
echo "📄 文件名: $OUTPUT_FILE"

# 检查 git
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "❌ 错误：当前目录不是 Git 仓库"
    exit 1
fi

# 扫描并收集问题
SCAN_RESULT=$(scan_and_collect)
HIGH_COUNT=$(echo "$SCAN_RESULT" | cut -d'|' -f1)
TOTAL_ISSUES=$(echo "$SCAN_RESULT" | cut -d'|' -f2)

# 收集所有问题用于报告
ISSUES=()
MEDIUM_COUNT=0
LOW_COUNT=0

STAGED_FILES=$(git diff --cached --name-only 2>/dev/null || echo "")
HIGH_PATTERNS=('sk-[a-zA-Z0-9]{20,}' 'ghp_[a-zA-Z0-9]{36}' 'AKIA[0-9A-Z]{16}' '-----BEGIN RSA PRIVATE KEY-----' 'ntn_[a-zA-Z0-9_-]{43}')

while IFS= read -r file; do
    [ ! -f "$file" ] && continue
    content=$(cat "$file" 2>/dev/null || continue)
    for pattern in "${HIGH_PATTERNS[@]}"; do
        if echo "$content" | grep -Eiq "$pattern"; then
            ISSUES+=("HIGH|$file|$pattern")
        fi
    done
done <<< "$STAGED_FILES"

# 生成报告
generate_html "$HIGH_COUNT" "$TOTAL_ISSUES"

echo ""
echo "✅ 报告已生成: $OUTPUT_DIR/$OUTPUT_FILE"
echo ""
echo "💡 提示：用浏览器打开查看完整报告"
