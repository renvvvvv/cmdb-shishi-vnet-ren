# 部署脚本说明

## 📦 可用脚本

### 1. deploy.sh (Linux/Mac)
一键部署脚本，适用于 Linux 和 macOS 系统。

**使用方法：**
```bash
chmod +x deploy.sh
./deploy.sh
```

**或使用 npm：**
```bash
npm run deploy
```

### 2. deploy.ps1 (Windows)
一键部署脚本，适用于 Windows PowerShell。

**使用方法：**
```powershell
.\deploy.ps1
```

**或使用 npm：**
```powershell
npm run deploy:win
```

### 3. check-deploy-ready.sh
部署环境检查脚本，验证本地和服务器环境是否满足部署要求。

**使用方法：**
```bash
chmod +x check-deploy-ready.sh
./check-deploy-ready.sh
```

---

## 🔧 脚本功能详解

### deploy.sh / deploy.ps1

**自动化步骤：**

1. **检查本地依赖**
   - Node.js
   - npm
   - SSH 客户端
   - SCP 工具

2. **构建前端**
   - 安装依赖
   - 执行 `npm run build`
   - 生成 `dist/` 目录

3. **准备部署文件**
   - 创建临时目录
   - 复制必要文件
   - 生成 Nginx 配置
   - 生成 PM2 配置

4. **上传文件**
   - 通过 SCP 上传到服务器
   - 自动创建目标目录

5. **服务器配置**
   - 安装生产依赖
   - 安装/配置 PM2
   - 启动代理服务器
   - 设置开机自启

6. **配置 Nginx**
   - 复制配置文件
   - 创建软链接
   - 测试配置
   - 重载 Nginx

7. **配置 HTTPS（可选）**
   - 安装 certbot
   - 申请 SSL 证书
   - 配置自动续期

**交互式输入：**
- 服务器地址（如：user@server.com）
- 部署路径（默认：/var/www/feishu-plugin）
- 域名（如：your-domain.com）
- 代理端口（默认：3001）
- 是否配置 HTTPS（y/n）

### check-deploy-ready.sh

**检查项目：**

**本地环境：**
- ✓ Node.js 是否安装
- ✓ npm 是否安装
- ✓ SSH 客户端是否安装
- ✓ SCP 是否安装
- ✓ 项目文件是否完整
- ✓ 依赖是否已安装

**服务器环境：**
- ✓ SSH 连接是否正常
- ✓ Node.js 是否安装
- ✓ npm 是否安装
- ✓ Nginx 是否安装
- ✓ PM2 是否安装
- ✓ sudo 权限是否可用

---

## 📝 配置文件

### deploy.config.example
部署配置文件模板，可以预设部署参数。

**使用方法：**
```bash
# 1. 复制配置文件
cp deploy.config.example deploy.config

# 2. 编辑配置
vim deploy.config

# 3. 运行部署（脚本会读取配置）
./deploy.sh
```

**配置项：**
```bash
SERVER_HOST=user@your-server.com
DEPLOY_PATH=/var/www/feishu-plugin
DOMAIN=your-domain.com
PROXY_PORT=3001
SETUP_HTTPS=yes
SSL_EMAIL=admin@your-domain.com
```

**注意：** `deploy.config` 已在 `.gitignore` 中，不会被提交到 Git。

---

## 🎯 使用场景

### 场景 1: 首次部署

```bash
# 1. 检查环境
./check-deploy-ready.sh

# 2. 运行部署
./deploy.sh

# 3. 按提示输入信息
# 4. 等待部署完成
```

### 场景 2: 更新部署

```bash
# 直接运行部署脚本
./deploy.sh

# 脚本会自动：
# - 重新构建前端
# - 上传新文件
# - 重启服务
```

### 场景 3: 多环境部署

```bash
# 创建不同的配置文件
cp deploy.config.example deploy.config.dev
cp deploy.config.example deploy.config.prod

# 编辑配置文件
vim deploy.config.dev
vim deploy.config.prod

# 部署到不同环境
./deploy.sh --config deploy.config.dev
./deploy.sh --config deploy.config.prod
```

### 场景 4: CI/CD 集成

```yaml
# GitHub Actions 示例
name: Deploy to Server

on:
  push:
    branches: [ main ]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      
      - name: Setup Node.js
        uses: actions/setup-node@v2
        with:
          node-version: '18'
      
      - name: Install dependencies
        run: npm install
      
      - name: Build
        run: npm run build
      
      - name: Deploy
        env:
          SSH_PRIVATE_KEY: ${{ secrets.SSH_PRIVATE_KEY }}
        run: |
          mkdir -p ~/.ssh
          echo "$SSH_PRIVATE_KEY" > ~/.ssh/id_rsa
          chmod 600 ~/.ssh/id_rsa
          ./deploy.sh
```

---

## 🔒 安全建议

### 1. SSH 密钥认证

**生成密钥：**
```bash
ssh-keygen -t rsa -b 4096 -C "your_email@example.com"
```

**复制到服务器：**
```bash
ssh-copy-id user@server.com
```

### 2. 保护配置文件

```bash
# deploy.config 包含敏感信息，确保不被提交
echo "deploy.config" >> .gitignore

# 设置文件权限
chmod 600 deploy.config
```

### 3. 使用环境变量

```bash
# 在服务器上设置环境变量
export TARGET_API_URL="https://your-api.com"
export API_AUTH_HEADER="Basic xxx"

# 或在 .env.production 中配置
```

---

## 🐛 故障排查

### 问题 1: 权限被拒绝

```bash
# 错误：Permission denied
# 解决：给脚本添加执行权限
chmod +x deploy.sh
```

### 问题 2: SSH 连接失败

```bash
# 测试 SSH 连接
ssh user@server.com

# 检查 SSH 配置
cat ~/.ssh/config

# 使用详细模式查看错误
ssh -v user@server.com
```

### 问题 3: SCP 上传失败

```bash
# 测试 SCP
scp test.txt user@server.com:/tmp/

# 检查服务器磁盘空间
ssh user@server.com 'df -h'
```

### 问题 4: Nginx 配置错误

```bash
# 登录服务器检查
ssh user@server.com

# 测试 Nginx 配置
sudo nginx -t

# 查看错误日志
sudo tail -f /var/log/nginx/error.log
```

### 问题 5: PM2 启动失败

```bash
# 登录服务器检查
ssh user@server.com

# 查看 PM2 状态
pm2 status

# 查看日志
pm2 logs feishu-proxy

# 重启服务
pm2 restart feishu-proxy
```

---

## 📊 部署流程图

```
┌─────────────────┐
│  运行部署脚本    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  检查本地依赖    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  构建前端项目    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  准备部署文件    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  上传到服务器    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  配置服务器环境  │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  启动代理服务    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  配置 Nginx     │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  配置 HTTPS     │
│    (可选)       │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  部署完成！      │
└─────────────────┘
```

---

## 💡 最佳实践

1. **首次部署前先检查环境**
   ```bash
   ./check-deploy-ready.sh
   ```

2. **使用配置文件避免重复输入**
   ```bash
   cp deploy.config.example deploy.config
   vim deploy.config
   ```

3. **配置 SSH 密钥避免输入密码**
   ```bash
   ssh-copy-id user@server.com
   ```

4. **先在测试服务器上试运行**
   ```bash
   ./deploy.sh  # 输入测试服务器地址
   ```

5. **定期备份部署配置**
   ```bash
   cp deploy.config deploy.config.backup
   ```

6. **使用版本控制管理部署历史**
   ```bash
   git tag v1.0.0
   git push --tags
   ```

---

## 📞 获取帮助

- 查看快速部署指南：[QUICK_DEPLOY.md](QUICK_DEPLOY.md)
- 查看完整部署文档：[FEISHU_DEPLOY.md](FEISHU_DEPLOY.md)
- 查看项目文档：[README.md](README.md)

---

**提示：** 部署脚本会自动处理大部分配置，但建议先阅读文档了解部署流程。
