# 飞书服务器部署指南

## 📋 部署架构

### 生产环境架构

```
用户浏览器（飞书内）
  ↓
Nginx (your-domain.com)
  ├─ /          → 前端静态文件 (dist/)
  └─ /api       → 代理服务器 (localhost:3001)
                    ↓
                  目标API (digitaltwin.meta42.indc.vnet.com)
```

## 🚀 一键部署（推荐）

### Linux/Mac 用户

```bash
# 给脚本添加执行权限
chmod +x deploy.sh

# 运行部署脚本
./deploy.sh
```

### Windows 用户

```powershell
# 以管理员身份运行 PowerShell
# 执行部署脚本
.\deploy.ps1
```

### 部署脚本功能

一键部署脚本会自动完成以下操作：

1. ✅ 检查本地依赖（Node.js、npm、ssh、scp）
2. ✅ 构建前端项目
3. ✅ 准备部署文件（生成 Nginx 和 PM2 配置）
4. ✅ 上传文件到服务器
5. ✅ 安装服务器依赖
6. ✅ 启动代理服务器（使用 PM2）
7. ✅ 配置 Nginx
8. ✅ 可选：配置 HTTPS（Let's Encrypt）

### 部署前准备

1. **服务器要求**：
   - 已安装 Node.js (v14+)
   - 已安装 Nginx
   - 已配置 SSH 密钥登录（推荐）
   - 有 sudo 权限

2. **本地要求**：
   - 已安装 Node.js 和 npm
   - 已安装 SSH 客户端
   - 可以通过 SSH 连接到服务器

3. **域名配置**：
   - 域名已解析到服务器 IP

---

## 📋 手动部署（5步）

如果不使用一键部署脚本，可以按照以下步骤手动部署：

### 1. 构建前端

```bash
npm install
npm run build
```

生成 `dist/` 目录

### 2. 准备文件

上传到服务器：
- `dist/` - 前端静态文件
- `proxy-server.js` - 代理服务器
- `package.json` - 依赖配置
- `.env.production` - 环境变量

### 3. 服务器配置

```bash
# 安装依赖
npm install --production

# 启动代理服务器
pm2 start proxy-server.js --name feishu-proxy
pm2 save
pm2 startup
```

### 4. 配置Nginx

创建 `/etc/nginx/sites-available/feishu-plugin`:

```nginx
server {
    listen 80;
    server_name your-domain.com;

    # 前端静态文件
    location / {
        root /var/www/feishu-plugin/dist;
        try_files $uri $uri/ /index.html;
    }

    # 代理API
    location /api {
        rewrite ^/api/(.*)$ /$1 break;
        proxy_pass http://localhost:3001;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }

    # Gzip压缩
    gzip on;
    gzip_types text/plain text/css application/json application/javascript;
}
```

启用配置：
```bash
sudo ln -s /etc/nginx/sites-available/feishu-plugin /etc/nginx/sites-enabled/
sudo nginx -t
sudo nginx -s reload
```

### 5. 在飞书中使用

```
添加插件: https://your-domain.com
```

## ⚙️ 环境变量配置

### .env.production

```env
# API配置
TARGET_API_URL=https://digitaltwin.meta42.indc.vnet.com/openapi/device_twin/reported/list
API_AUTH_HEADER=Basic dGVjaG5pcXVlX2NlbnRlcjoyMVZpYW5ldEBWbmV0LmNvbQ==

# 服务器配置
PORT=3001
NODE_ENV=production
```

## 🐳 Docker部署（可选）

### 使用Docker Compose

```bash
# 构建并启动
docker-compose up -d

# 查看日志
docker-compose logs -f

# 停止
docker-compose down
```

### docker-compose.yml

```yaml
version: '3.8'

services:
  feishu-plugin:
    build: .
    ports:
      - "3001:3001"
    environment:
      - NODE_ENV=production
      - PORT=3001
    restart: unless-stopped

  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
    volumes:
      - ./nginx.conf:/etc/nginx/conf.d/default.conf:ro
      - ./dist:/usr/share/nginx/html:ro
    depends_on:
      - feishu-plugin
    restart: unless-stopped
```

## 🔐 HTTPS配置（必需）

飞书要求使用HTTPS，使用Let's Encrypt免费证书：

```bash
# 安装certbot
sudo apt-get install certbot python3-certbot-nginx

# 申请证书
sudo certbot --nginx -d your-domain.com

# 自动续期
sudo certbot renew --dry-run
```

Nginx HTTPS配置会自动更新。

## 🔍 故障排查

### 1. 检查服务状态

```bash
# 检查代理服务器
pm2 status
pm2 logs feishu-proxy

# 检查Nginx
sudo nginx -t
sudo systemctl status nginx
```

### 2. 测试API连接

```bash
curl http://localhost:3001/device_twin/reported/list \
  -X POST \
  -H "Content-Type: application/json" \
  -d '["test"]'
```

### 3. 查看日志

```bash
# 代理服务器日志
pm2 logs feishu-proxy

# Nginx日志
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log
```

## 📊 性能优化

### 1. Nginx缓存

```nginx
location ~* \.(js|css|png|jpg|jpeg|gif|ico)$ {
    expires 1y;
    add_header Cache-Control "public, immutable";
}
```

### 2. Gzip压缩

```nginx
gzip on;
gzip_vary on;
gzip_min_length 1024;
gzip_types text/plain text/css application/json application/javascript;
```

### 3. PM2集群模式

```bash
pm2 start proxy-server.js -i max --name feishu-proxy
```

## 🔒 安全建议

1. **使用HTTPS** - 必需
2. **保护API密钥** - 使用环境变量
3. **限流保护** - Nginx限流配置
4. **防火墙** - 只开放必要端口
5. **定期更新** - 依赖包和系统

## 📝 部署检查清单

### 部署前
- [ ] 构建前端成功
- [ ] 测试构建产物
- [ ] 准备服务器和域名
- [ ] 配置DNS解析

### 部署中
- [ ] 上传文件到服务器
- [ ] 安装依赖
- [ ] 配置环境变量
- [ ] 启动代理服务器
- [ ] 配置Nginx
- [ ] 申请SSL证书

### 部署后
- [ ] 访问前端页面正常
- [ ] API调用成功
- [ ] 在飞书中测试
- [ ] 检查日志无错误
- [ ] 配置监控和备份

## 🔄 快速更新

使用一键部署脚本更新已部署的插件：

```bash
# Linux/Mac
./deploy.sh

# Windows
.\deploy.ps1
```

脚本会自动：
- 重新构建前端
- 上传新文件
- 重启代理服务器
- 重载 Nginx 配置

## 🆘 常见问题

### Q: 一键部署脚本执行失败？

**A:** 检查：
1. 是否有 SSH 连接权限：`ssh user@server`
2. 服务器是否已安装 Node.js 和 Nginx
3. 是否有 sudo 权限
4. 防火墙是否开放 80/443 端口

### Q: 部署后API调用失败？

**A:** 检查：
1. 代理服务器是否运行：`pm2 status`
2. Nginx配置是否正确：`sudo nginx -t`
3. 服务器能否访问目标API
4. 环境变量是否正确

### Q: 飞书中无法加载插件？

**A:** 检查：
1. 域名是否可访问
2. 是否使用HTTPS
3. 防火墙是否开放80/443端口
4. Nginx是否正常运行

### Q: 如何更新插件？

**A:** 
```bash
# 方式1: 使用一键部署脚本（推荐）
./deploy.sh  # 或 .\deploy.ps1

# 方式2: 手动更新
# 1. 本地构建
npm run build

# 2. 上传dist目录
scp -r dist/ user@server:/var/www/feishu-plugin/

# 3. 重启代理服务器（如果修改了）
ssh user@server 'pm2 restart feishu-proxy'
```

### Q: 如何查看部署日志？

**A:**
```bash
# 查看代理服务器日志
ssh user@server 'pm2 logs feishu-proxy'

# 查看 Nginx 日志
ssh user@server 'sudo tail -f /var/log/nginx/access.log'
ssh user@server 'sudo tail -f /var/log/nginx/error.log'
```

### Q: 如何回滚到之前的版本？

**A:**
```bash
# 1. 在本地切换到之前的 git 版本
git checkout <commit-hash>

# 2. 重新运行部署脚本
./deploy.sh
```

## 📞 技术支持

- 查看README了解功能
- 查看代理服务器日志排查问题
- 检查Nginx配置

---

**提示：** 确保服务器能访问目标API，并且配置了正确的环境变量。
