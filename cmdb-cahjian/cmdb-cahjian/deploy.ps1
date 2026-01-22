# 飞书多维表格插件 - 一键部署脚本 (Windows PowerShell)
# 用途：自动化部署到飞书服务器

$ErrorActionPreference = "Stop"

# 颜色输出函数
function Print-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Blue
}

function Print-Success {
    param([string]$Message)
    Write-Host "[SUCCESS] $Message" -ForegroundColor Green
}

function Print-Warning {
    param([string]$Message)
    Write-Host "[WARNING] $Message" -ForegroundColor Yellow
}

function Print-Error {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

function Print-Header {
    param([string]$Message)
    Write-Host ""
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host $Message -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan
}

# 检查命令是否存在
function Check-Command {
    param([string]$Command)
    if (-not (Get-Command $Command -ErrorAction SilentlyContinue)) {
        Print-Error "$Command 未安装，请先安装"
        exit 1
    }
}

# 读取配置
function Read-Config {
    Print-Header "配置部署参数"
    
    # 服务器地址
    $script:ServerHost = Read-Host "请输入服务器地址 (例: user@your-server.com)"
    if ([string]::IsNullOrWhiteSpace($ServerHost)) {
        Print-Error "服务器地址不能为空"
        exit 1
    }
    
    # 部署路径
    $deployPathInput = Read-Host "请输入部署路径 (默认: /var/www/feishu-plugin)"
    $script:DeployPath = if ([string]::IsNullOrWhiteSpace($deployPathInput)) { "/var/www/feishu-plugin" } else { $deployPathInput }
    
    # 域名
    $script:Domain = Read-Host "请输入域名 (例: your-domain.com)"
    if ([string]::IsNullOrWhiteSpace($Domain)) {
        Print-Error "域名不能为空"
        exit 1
    }
    
    # 代理端口
    $proxyPortInput = Read-Host "请输入代理服务器端口 (默认: 3001)"
    $script:ProxyPort = if ([string]::IsNullOrWhiteSpace($proxyPortInput)) { "3001" } else { $proxyPortInput }
    
    # 确认信息
    Print-Info "部署配置："
    Write-Host "  服务器: $ServerHost"
    Write-Host "  路径: $DeployPath"
    Write-Host "  域名: $Domain"
    Write-Host "  代理端口: $ProxyPort"
    Write-Host ""
    $confirm = Read-Host "确认部署? (y/n)"
    if ($confirm -ne "y") {
        Print-Warning "部署已取消"
        exit 0
    }
}

# 步骤1: 检查依赖
function Step1-CheckDependencies {
    Print-Header "步骤 1/7: 检查本地依赖"
    
    Check-Command "node"
    Check-Command "npm"
    Check-Command "ssh"
    Check-Command "scp"
    
    Print-Success "所有依赖已安装"
}

# 步骤2: 构建前端
function Step2-BuildFrontend {
    Print-Header "步骤 2/7: 构建前端"
    
    Print-Info "安装依赖..."
    npm install
    
    Print-Info "构建前端..."
    npm run build
    
    if (-not (Test-Path "dist")) {
        Print-Error "构建失败，dist 目录不存在"
        exit 1
    }
    
    Print-Success "前端构建完成"
}

# 步骤3: 准备部署文件
function Step3-PrepareFiles {
    Print-Header "步骤 3/7: 准备部署文件"
    
    # 创建临时目录
    $script:TempDir = Join-Path $env:TEMP "feishu-deploy-$(Get-Date -Format 'yyyyMMddHHmmss')"
    New-Item -ItemType Directory -Path $TempDir | Out-Null
    Print-Info "临时目录: $TempDir"
    
    # 复制文件
    Print-Info "复制文件..."
    Copy-Item -Path "dist" -Destination $TempDir -Recurse
    Copy-Item -Path "proxy-server.js" -Destination $TempDir
    Copy-Item -Path "package.json" -Destination $TempDir
    Copy-Item -Path ".env.production" -Destination "$TempDir\.env"
    
    # 创建 Nginx 配置
    Print-Info "生成 Nginx 配置..."
    $nginxConfig = @"
server {
    listen 80;
    server_name $Domain;

    # 前端静态文件
    location / {
        root $DeployPath/dist;
        try_files `$uri `$uri/ /index.html;
        
        # 缓存静态资源
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }
    }

    # 代理API
    location /api {
        rewrite ^/api/(.*)$ /`$1 break;
        proxy_pass http://localhost:$ProxyPort;
        proxy_http_version 1.1;
        proxy_set_header Host `$host;
        proxy_set_header X-Real-IP `$remote_addr;
        proxy_set_header X-Forwarded-For `$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto `$scheme;
    }

    # Gzip压缩
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml application/xml+rss text/javascript;
}
"@
    Set-Content -Path "$TempDir\nginx.conf" -Value $nginxConfig
    
    # 创建 PM2 配置
    Print-Info "生成 PM2 配置..."
    $pm2Config = @"
module.exports = {
  apps: [{
    name: 'feishu-proxy',
    script: './proxy-server.js',
    instances: 1,
    autorestart: true,
    watch: false,
    max_memory_restart: '500M',
    env: {
      NODE_ENV: 'production',
      PORT: $ProxyPort
    }
  }]
};
"@
    Set-Content -Path "$TempDir\ecosystem.config.js" -Value $pm2Config
    
    Print-Success "部署文件准备完成"
}

# 步骤4: 上传文件到服务器
function Step4-UploadFiles {
    Print-Header "步骤 4/7: 上传文件到服务器"
    
    Print-Info "创建服务器目录..."
    ssh $ServerHost "mkdir -p $DeployPath"
    
    Print-Info "上传文件..."
    # 使用 scp 递归上传（Windows 需要转换路径）
    $tempDirUnix = $TempDir -replace '\\', '/'
    scp -r "$TempDir/*" "${ServerHost}:${DeployPath}/"
    
    Print-Success "文件上传完成"
}

# 步骤5: 服务器端配置
function Step5-ServerSetup {
    Print-Header "步骤 5/7: 服务器端配置"
    
    Print-Info "在服务器上执行配置..."
    
    $serverScript = @"
set -e

cd $DeployPath

# 检查 Node.js
if ! command -v node &> /dev/null; then
    echo "错误: Node.js 未安装"
    exit 1
fi

# 检查 npm
if ! command -v npm &> /dev/null; then
    echo "错误: npm 未安装"
    exit 1
fi

# 安装生产依赖
echo "安装依赖..."
npm install --production

# 检查 PM2
if ! command -v pm2 &> /dev/null; then
    echo "安装 PM2..."
    npm install -g pm2
fi

# 启动/重启代理服务器
echo "启动代理服务器..."
pm2 delete feishu-proxy 2>/dev/null || true
pm2 start ecosystem.config.js
pm2 save

# 设置 PM2 开机自启
pm2 startup | tail -n 1 | bash || true

echo "代理服务器配置完成"
"@
    
    $serverScript | ssh $ServerHost "bash -s"
    
    Print-Success "服务器配置完成"
}

# 步骤6: 配置 Nginx
function Step6-ConfigureNginx {
    Print-Header "步骤 6/7: 配置 Nginx"
    
    Print-Info "配置 Nginx..."
    
    $nginxScript = @"
set -e

# 检查 Nginx
if ! command -v nginx &> /dev/null; then
    echo "错误: Nginx 未安装，请先安装 Nginx"
    exit 1
fi

# 复制 Nginx 配置
sudo cp $DeployPath/nginx.conf /etc/nginx/sites-available/feishu-plugin

# 创建软链接
sudo ln -sf /etc/nginx/sites-available/feishu-plugin /etc/nginx/sites-enabled/feishu-plugin

# 测试配置
sudo nginx -t

# 重载 Nginx
sudo nginx -s reload

echo "Nginx 配置完成"
"@
    
    $nginxScript | ssh $ServerHost "bash -s"
    
    Print-Success "Nginx 配置完成"
}

# 步骤7: 配置 HTTPS (可选)
function Step7-SetupHttps {
    Print-Header "步骤 7/7: 配置 HTTPS (可选)"
    
    $setupHttps = Read-Host "是否配置 HTTPS? (y/n)"
    if ($setupHttps -ne "y") {
        Print-Warning "跳过 HTTPS 配置"
        $script:HttpsConfigured = $false
        return
    }
    
    $script:HttpsConfigured = $true
    Print-Info "配置 Let's Encrypt SSL 证书..."
    
    $httpsScript = @"
set -e

# 检查 certbot
if ! command -v certbot &> /dev/null; then
    echo "安装 certbot..."
    sudo apt-get update
    sudo apt-get install -y certbot python3-certbot-nginx
fi

# 申请证书
sudo certbot --nginx -d $Domain --non-interactive --agree-tos --email admin@$Domain || true

# 设置自动续期
sudo certbot renew --dry-run || true

echo "HTTPS 配置完成"
"@
    
    $httpsScript | ssh $ServerHost "bash -s"
    
    Print-Success "HTTPS 配置完成"
}

# 清理临时文件
function Cleanup {
    if ($TempDir -and (Test-Path $TempDir)) {
        Print-Info "清理临时文件..."
        Remove-Item -Path $TempDir -Recurse -Force
    }
}

# 显示部署结果
function Show-Result {
    Print-Header "部署完成！"
    
    Write-Host ""
    Print-Success "✓ 前端已部署到: $DeployPath/dist"
    Print-Success "✓ 代理服务器已启动在端口: $ProxyPort"
    Print-Success "✓ Nginx 已配置"
    
    Write-Host ""
    Print-Info "访问地址:"
    if ($HttpsConfigured) {
        Write-Host "  https://$Domain"
    } else {
        Write-Host "  http://$Domain"
    }
    
    Write-Host ""
    Print-Info "管理命令:"
    Write-Host "  查看代理服务器状态: ssh $ServerHost 'pm2 status'"
    Write-Host "  查看代理服务器日志: ssh $ServerHost 'pm2 logs feishu-proxy'"
    Write-Host "  重启代理服务器: ssh $ServerHost 'pm2 restart feishu-proxy'"
    Write-Host "  停止代理服务器: ssh $ServerHost 'pm2 stop feishu-proxy'"
    
    Write-Host ""
    Print-Info "下一步:"
    Write-Host "  1. 在飞书多维表格中添加插件"
    if ($HttpsConfigured) {
        Write-Host "  2. 输入地址: https://$Domain"
    } else {
        Write-Host "  2. 输入地址: http://$Domain"
    }
    Write-Host "  3. 开始使用"
    
    Write-Host ""
}

# 主函数
function Main {
    Print-Header "飞书多维表格插件 - 一键部署"
    
    try {
        # 读取配置
        Read-Config
        
        # 执行部署步骤
        Step1-CheckDependencies
        Step2-BuildFrontend
        Step3-PrepareFiles
        Step4-UploadFiles
        Step5-ServerSetup
        Step6-ConfigureNginx
        Step7-SetupHttps
        
        # 显示结果
        Show-Result
    }
    catch {
        Print-Error "部署失败: $_"
        exit 1
    }
    finally {
        # 清理临时文件
        Cleanup
    }
}

# 运行主函数
Main
