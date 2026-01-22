# 快速部署指南

## 🚀 3分钟部署到飞书服务器

### 前提条件

- ✅ 有一台 Linux 服务器（Ubuntu/CentOS）
- ✅ 服务器已安装 Node.js (v14+) 和 Nginx
- ✅ 有服务器的 SSH 访问权限
- ✅ 域名已解析到服务器 IP

**💡 提示：** 运行检查脚本验证环境：
```bash
chmod +x check-deploy-ready.sh
./check-deploy-ready.sh
```

### 快速开始

#### 1. 运行部署脚本

**Linux/Mac:**
```bash
chmod +x deploy.sh
./deploy.sh
```

**Windows:**
```powershell
.\deploy.ps1
```

#### 2. 按提示输入信息

```
请输入服务器地址: user@your-server.com
请输入部署路径: /var/www/feishu-plugin  (直接回车使用默认)
请输入域名: your-domain.com
请输入代理服务器端口: 3001  (直接回车使用默认)
确认部署? (y/n): y
```

#### 3. 等待部署完成

脚本会自动完成：
- ✅ 构建前端
- ✅ 上传文件
- ✅ 配置服务器
- ✅ 启动服务
- ✅ 配置 Nginx

#### 4. 配置 HTTPS（可选但推荐）

```
是否配置 HTTPS? (y/n): y
```

脚本会自动申请 Let's Encrypt 免费证书。

#### 5. 在飞书中使用

1. 打开飞书多维表格
2. 点击"扩展" → "添加脚本"
3. 输入：`https://your-domain.com`
4. 开始使用！

---

## 📝 部署示例

### 示例 1: 部署到阿里云服务器

```bash
./deploy.sh

# 输入信息：
服务器地址: root@123.456.789.0
部署路径: /var/www/feishu-plugin
域名: feishu.example.com
代理端口: 3001
配置 HTTPS: y
```

### 示例 2: 部署到腾讯云服务器

```bash
./deploy.sh

# 输入信息：
服务器地址: ubuntu@cloud.tencent.com
部署路径: /home/ubuntu/feishu-plugin
域名: app.mycompany.com
代理端口: 3001
配置 HTTPS: y
```

---

## 🔧 服务器准备

如果服务器还没有安装必要软件，先执行：

### Ubuntu/Debian

```bash
# 更新系统
sudo apt-get update

# 安装 Node.js
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs

# 安装 Nginx
sudo apt-get install -y nginx

# 启动 Nginx
sudo systemctl start nginx
sudo systemctl enable nginx
```

### CentOS/RHEL

```bash
# 更新系统
sudo yum update -y

# 安装 Node.js
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo yum install -y nodejs

# 安装 Nginx
sudo yum install -y nginx

# 启动 Nginx
sudo systemctl start nginx
sudo systemctl enable nginx
```

---

## 🔐 SSH 密钥配置（推荐）

为了避免每次输入密码，建议配置 SSH 密钥：

```bash
# 1. 生成 SSH 密钥（如果还没有）
ssh-keygen -t rsa -b 4096

# 2. 复制公钥到服务器
ssh-copy-id user@your-server.com

# 3. 测试连接
ssh user@your-server.com
```

---

## ✅ 部署检查清单

部署前确认：

- [ ] 服务器已安装 Node.js (v14+)
- [ ] 服务器已安装 Nginx
- [ ] 可以通过 SSH 连接服务器
- [ ] 域名已解析到服务器 IP
- [ ] 防火墙已开放 80 和 443 端口

部署后确认：

- [ ] 可以访问 `http://your-domain.com`
- [ ] 可以访问 `https://your-domain.com`（如果配置了 HTTPS）
- [ ] 在飞书中可以加载插件
- [ ] 插件功能正常

---

## 🆘 遇到问题？

### 问题 1: SSH 连接失败

```bash
# 检查 SSH 连接
ssh user@your-server.com

# 如果失败，检查：
# 1. 服务器 IP 是否正确
# 2. SSH 端口是否正确（默认 22）
# 3. 防火墙是否开放 SSH 端口
```

### 问题 2: 构建失败

```bash
# 清理并重新安装依赖
rm -rf node_modules package-lock.json
npm install
npm run build
```

### 问题 3: Nginx 配置失败

```bash
# 登录服务器检查 Nginx
ssh user@your-server.com
sudo nginx -t
sudo systemctl status nginx
```

### 问题 4: 代理服务器未启动

```bash
# 登录服务器检查 PM2
ssh user@your-server.com
pm2 status
pm2 logs feishu-proxy
```

---

## 📞 获取帮助

- 查看完整部署文档：[FEISHU_DEPLOY.md](FEISHU_DEPLOY.md)
- 查看项目文档：[README.md](README.md)
- 查看部署日志：`ssh user@server 'pm2 logs feishu-proxy'`

---

**提示：** 首次部署建议先在测试服务器上试运行，确认无误后再部署到生产环境。
