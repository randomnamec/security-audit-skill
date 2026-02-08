---
name: security-audit
description: Git repository security audit for sensitive information detection. Automatically scans staged files for API keys, passwords, tokens, credentials, and personal information before committing. Use before any git commit or push to GitHub. Provides real-time alerts and automatic remediation suggestions.
metadata:
  {
    "openclaw":
      {
        "emoji": "🔒",
        "os": ["darwin", "linux"],
        "requires": { "bins": ["git"], "env": [] }
      }
  }
---

# 🔒 Security Audit Skill

Git 仓库安全审计工具，自动检测敏感信息泄漏。

## 功能特性

- ✅ **API Key 检测** - OpenAI、GitHub、AWS、Notion 等
- ✅ **凭证扫描** - 密码、tokens、secrets、API keys
- ✅ **个人信息** - 电话、邮箱、身份证等
- ✅ **自动审计** - git add 后自动扫描
- ✅ **风险报告** - 按严重程度分级
- ✅ **修复建议** - 提供解决方案

## 使用场景

**场景 1：提交前审计**
```
用户："提交更改"
→ 自动触发安全扫描
→ 发现敏感信息 → 阻止提交并报警
```

**场景 2：推送到 GitHub 前**
```
用户："推送到 GitHub"
→ 执行完整安全审计
→ 清理敏感文件后推送
```

**场景 3：定期检查**
```
用户："检查我的代码安全"
→ 扫描所有已修改文件
→ 生成安全报告
```

## 触发方式

当用户提到以下关键词时自动触发：
- `安全检查`
- `安全审计`
- `检查敏感信息`
- `扫描代码`
- `git 提交前`
- `推送到 GitHub`

## 快速使用

### 基本命令

```bash
# 扫描已暂存文件
audit-scripts/scan_staged.sh

# 完整安全审计
audit-scripts/full_audit.sh

# 检查特定文件
audit-scripts/scan_file.sh path/to/file

# 生成安全报告
audit-scripts/generate_report.sh
```

### 在 OpenClaw 中使用

```python
# 1. 获取 git 状态
status = exec "git status --short"

# 2. 扫描敏感信息
result = exec "audit-scripts/scan_staged.sh"

# 3. 根据结果处理
if result.has_secrets:
    report("🚨 发现敏感信息！")
    suggest_fix(result.issues)
else:
    commit_and_push()
```

## 检测范围

### 🔴 高风险（立即阻止）

| 类型 | 模式 | 说明 |
|------|------|------|
| **API Keys** | `sk-[a-zA-Z0-9]{20,}` | OpenAI 风格 key |
| **GitHub Tokens** | `ghp_[a-zA-Z0-9]{36}` | GitHub Personal Access Token |
| **AWS Keys** | `AKIA[0-9A-Z]{16}` | AWS Access Key ID |
| **Private Keys** | `-----BEGIN.*PRIVATE KEY-----` | RSA/EC 私钥 |
| **Notion Keys** | `ntn_[a-zA-Z0-9_-]{43}` | Notion API Token |
| **Google API** | `AIza[0-9A-Za-z\\-_]{35}` | Google API Key |

### 🟡 中风险（警告）

| 类型 | 模式 | 说明 |
|------|------|------|
| **App Secrets** | `cli_a[0-9a-f]{16,}` | 飞书 App Secret |
| **Auth Headers** | `Authorization:.*Bearer` | 授权头包含 token |
| **Database URL** | `(mysql|postgres|mongodb)://[^:]+:[^@]+@` | 数据库连接含密码 |
| **IP Address** | `[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}` | 硬编码 IP |

### 🟢 低风险（提示）

| 类型 | 模式 | 说明 |
|------|------|------|
| **Email** | `[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}` | 邮箱地址 |
| **Placeholders** | `your_api_key\|YOUR_TOKEN` | 占位符 |

## 输出示例

### 审计报告

```
🔍 安全审计报告
====================

📁 已扫描文件: 12
🚨 高风险: 2
⚠️  中风险: 1
ℹ️  低风险: 3

🚨 高风险问题：
----------------
文件: config/database.json
类型: API Key
内容: sk-xxxxxx...
建议: 使用环境变量替代

文件: scripts/deploy.sh
类型: Password
内容: password=xxxxxx...
建议: 使用 CI/CD 密钥管理

处理建议：
1. 编辑文件移除敏感信息
2. 运行 git add 重新暂存
3. 重新执行安全审计
```

### 安全通过

```
✅ 安全审计通过！

📊 扫描结果：
- 已扫描文件: 8
- 发现敏感信息: 0
- 风险等级: ✅ 安全

💡 提示：
- 可以安全提交
- 建议添加 .gitignore 保护敏感文件
```

## 脚本说明

### scan_staged.sh

扫描所有已 `git add` 的文件：

```bash
audit-scripts/scan_staged.sh
```

### full_audit.sh

完整审计，包括未暂存文件：

```bash
audit-scripts/full_audit.sh --verbose
```

### scan_file.sh

扫描单个文件：

```bash
audit-scripts/scan_file.sh path/to/sensitive_file
```

### auto_fix.sh

自动修复（仅限占位符）：

```bash
audit-scripts/auto_fix.sh --dry-run  # 预览
audit-scripts/auto_fix.sh             # 执行
```

### generate_report.sh

生成 HTML 安全报告：

```bash
audit-scripts/generate_report.sh --html
# 输出: security_report_YYYY-MM-DD.html
```

## 配置文件

创建 `~/.config/security-audit/config.json`：

```json
{
  "custom_patterns": [
    {
      "name": "Internal API",
      "pattern": "internal-api-key-[0-9]+",
      "severity": "high"
    }
  ],
  "ignored_files": [
    "*.md",
    "docs/"
  ],
  "whitelisted_domains": [
    "@company.com"
  ]
}
```

## Git Hooks 集成

### pre-commit Hook

```bash
# 创建 hook
cat > .git/hooks/pre-commit <<'EOF'
#!/bin/bash
audit-scripts/scan_staged.sh
if [ $? -ne 0 ]; then
    echo "🚨 安全审计未通过，提交已取消"
    exit 1
fi
EOF
chmod +x .git/hooks/pre-commit
```

### pre-push Hook

```bash
# 创建 hook
cat > .git/hooks/pre-push <<'EOF'
#!/bin/bash
echo "🔒 执行提交前安全审计..."
audit-scripts/full_audit.sh
if [ $? -ne 0 ]; then
    echo "🚨 发现安全问题，推送已取消"
    exit 1
fi
EOF
chmod +x .git/hooks/pre-push
```

## 排除敏感文件

在项目根目录创建 `.gitignore`：

```gitignore
# 敏感配置
config/*.json
*.pem
*.key
.env
.env.*

# 凭证文件
credentials.json
secrets.txt

# 日志文件
*.log
npm-debug.log*

# macOS
.DS_Store
```

## 故障排除

### 误报率高

1. 添加自定义规则到配置文件
2. 使用 `--ignore` 参数排除文件
3. 更新 patterns 匹配规则

### 漏检

1. 添加自定义正则表达式
2. 检查文件编码（UTF-8）
3. 报告新类型泄漏

### 扫描速度慢

```bash
# 排除大文件
audit-scripts/scan_staged.sh --exclude="*.zip,*.tar.gz"

# 仅扫描代码文件
audit-scripts/scan_staged.sh --extensions="py,js,sh,json"
```

## 最佳实践

1. **提交前必扫描** - 将安全审计纳入工作流
2. **使用环境变量** - 永远不要硬编码凭证
3. **定期扫描** - 每周执行完整审计
4. **及时修复** - 发现问题立即处理
5. **教育团队** - 分享安全编码规范

## 依赖

- `git` - Git 操作
- `grep` - 文本搜索
- `Python 3` (可选) - 高级扫描
- `jq` (可选) - JSON 处理

## License

MIT

---

**记住**：安全无小事，提交前请扫描！🔒
