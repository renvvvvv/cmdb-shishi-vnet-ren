#!/bin/bash

###############################################################################
# 飞书多维表格插件 - 一键部署脚本
# 用途：自动化部署到飞书服务器
###############################################################################

set -e  # 遇到错误立即退出

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo ""
    echo "=========================================="
    echo "$1"
    echo "=========================================="
}

# 检查命令是否存在
check_command() {
    if ! command -v $1 &> /dev/null; then
        print_error "$1 未安装，请先安装"
        exit 1
    fi
}

# 读取配置
read_config() {
    print_header "配置部署参数"
    
    # 服务器地址
    read -p "请输入服务器地址 (例: user@your-server.com): " SERVER_HOST
    if [ -z "$SERVER_HOST" ]; then
        print_error "服务器地址不能为空"
        exit 1
    fi
    
    # 部署路径
    read -p "请输入部署路径 (默认: /var/www/feishu-plugin): " DEPLOY_PATH
    DEPLOY_PATH=${DEPLOY_PATH:-/var/www/feishu-plugin}
    
    # 域名
    read -p "请输入域名 (例: your-domain.com): " DOMAIN
    if [ -z "$DOMAIN" ]; then
        print_error "域名不能为空"
        exit 1
    fi
    
    # 代理端口
    read -p "请输入代理服务器端口 (默认: 3001): " PROXY_PORT
    PROXY_PORT=${PROXY_PORT:-3001}
    
    # 确认信息
    print_info "部署配置："
    echo "  服务器: $SERVER_HOST"
    echo "  路径: $DEPLOY_PATH"
    echo "  域名: $DOMAIN"
    echo "  代理端口: $PROXY_PORT"
    echo ""
    read -p "确认部署? (y/n): " CONFIRM
    if [ "$CONFIRM" != "y" ]; then
        print_warning "部署已取消"
        exit 0
    fi
}

# 步骤1: 检查依赖
step1_check_dependencies() {
    print_header "步骤 1/7: 检查本地依赖"
    
    check_command "node"
    check_command "npm"
    check_command "ssh"
    check_command "scp"
    
    print_success "所有依赖已安装"
}

# 步骤2: 构建前端
step2_build_frontend() {
    print_header "步骤 2/7: 构建前端"
    
    print_info "安装依赖..."
    npm install
    
    print_info "构建前端..."
    npm run build
    
    if [ ! -d "dist" ]; then
        print_error "构建失败，dist 目录不存在"
        exit 1
    fi
    
    print_success "前端构建完成"
}

# 步骤3: 准备部署文件
step3_prepare_files() {
    print_header "步骤 3/7: 准备部署文件"
    
    # 创建临时目录
    TEMP_DIR=$(mktemp -d)
    print_info "临时目录: $TEMP_DIR"
    
    # 复制文件
    print_info "复制文件..."
    cp -r dist "$TEMP_DIR/"
    cp proxy-server.js "$TEMP_DIR/"
    cp package.json "$TEMP_DIR/"
    cp .env.production "$TEMP_DIR/.env"
    
    # 创建 Nginx 配置
    print_info "生成 Nginx 配置..."
    cat > "$TEMP_DIR/nginx.conf" << EOF
server {
    listen 80;
    server_name $DOMAIN;

    # 前端静态文件
    location / {
        root $DEPLOY_PATH/dist;
        try_files \$uri \$uri/ /index.html;
        
        # 缓存静态资源
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }
    }

    # 代理API
    location /api {
        rewrite ^/api/(.*)$ /\$1 break;
        proxy_pass http://localhost:$PROXY_PORT;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }

    # Gzip压缩
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml application/xml+rss text/javascript;
}
EOF
    
    # 创建 PM2 配置
    print_info "生成 PM2 配置..."
    cat > "$TEMP_DIR/ecosystem.config.js" << EOF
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
      PORT: $PROXY_PORT
    }
  }]
};
EOF
    
    print_success "部署文件准备完成"
}

# 步骤4: 上传文件到服务器
step4_upload_files() {
    print_header "步骤 4/7: 上传文件到服务器"
    
    print_info "创建服务器目录..."
    ssh "$SERVER_HOST" "mkdir -p $DEPLOY_PATH"
    
    print_info "上传文件..."
    scp -r "$TEMP_DIR"/* "$SERVER_HOST:$DEPLOY_PATH/"
    
    print_success "文件上传完成"
}

# 步骤5: 服务器端配置
step5_server_setup() {
    print_header "步骤 5/7: 服务器端配置"
    
    print_info "在服务器上执行配置..."
    
    ssh "$SERVER_HOST" << EOF
set -e

cd $DEPLOY_PATH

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
EOF
    
    print_success "服务器配置完成"
}

# 步骤6: 配置 Nginx
step6_configure_nginx() {
    print_header "步骤 6/7: 配置 Nginx"
    
    print_info "配置 Nginx..."
    
    ssh "$SERVER_HOST" << EOF
set -e

# 检查 Nginx
if ! command -v nginx &> /dev/null; then
    echo "错误: Nginx 未安装，请先安装 Nginx"
    exit 1
fi

# 复制 Nginx 配置
sudo cp $DEPLOY_PATH/nginx.conf /etc/nginx/sites-available/feishu-plugin

# 创建软链接
sudo ln -sf /etc/nginx/sites-available/feishu-plugin /etc/nginx/sites-enabled/feishu-plugin

# 测试配置
sudo nginx -t

# 重载 Nginx
sudo nginx -s reload

echo "Nginx 配置完成"
EOF
    
    print_success "Nginx 配置完成"
}

# 步骤7: 配置 HTTPS (可选)
step7_setup_https() {
    print_header "步骤 7/7: 配置 HTTPS (可选)"
    
    read -p "是否配置 HTTPS? (y/n): " SETUP_HTTPS
    if [ "$SETUP_HTTPS" != "y" ]; then
        print_warning "跳过 HTTPS 配置"
        return
    fi
    
    print_info "配置 Let's Encrypt SSL 证书..."
    
    ssh "$SERVER_HOST" << EOF
set -e

# 检查 certbot
if ! command -v certbot &> /dev/null; then
    echo "安装 certbot..."
    sudo apt-get update
    sudo apt-get install -y certbot python3-certbot-nginx
fi

# 申请证书
sudo certbot --nginx -d $DOMAIN --non-interactive --agree-tos --email admin@$DOMAIN || true

# 设置自动续期
sudo certbot renew --dry-run || true

echo "HTTPS 配置完成"
EOF
    
    print_success "HTTPS 配置完成"
}

# 清理临时文件
cleanup() {
    if [ -n "$TEMP_DIR" ] && [ -d "$TEMP_DIR" ]; then
        print_info "清理临时文件..."
        rm -rf "$TEMP_DIR"
    fi
}

# 显示部署结果
show_result() {
    print_header "部署完成！"
    
    echo ""
    print_success "✓ 前端已部署到: $DEPLOY_PATH/dist"
    print_success "✓ 代理服务器已启动在端口: $PROXY_PORT"
    print_success "✓ Nginx 已配置"
    
    echo ""
    print_info "访问地址:"
    if [ "$SETUP_HTTPS" == "y" ]; then
        echo "  https://$DOMAIN"
    else
        echo "  http://$DOMAIN"
    fi
    
    echo ""
    print_info "管理命令:"
    echo "  查看代理服务器状态: ssh $SERVER_HOST 'pm2 status'"
    echo "  查看代理服务器日志: ssh $SERVER_HOST 'pm2 logs feishu-proxy'"
    echo "  重启代理服务器: ssh $SERVER_HOST 'pm2 restart feishu-proxy'"
    echo "  停止代理服务器: ssh $SERVER_HOST 'pm2 stop feishu-proxy'"
    
    echo ""
    print_info "下一步:"
    echo "  1. 在飞书多维表格中添加插件"
    if [ "$SETUP_HTTPS" == "y" ]; then
        echo "  2. 输入地址: https://$DOMAIN"
    else
        echo "  2. 输入地址: http://$DOMAIN"
    fi
    echo "  3. 开始使用"
    
    echo ""
}

# 主函数
main() {
    print_header "飞书多维表格插件 - 一键部署"
    
    # 读取配置
    read_config
    
    # 设置清理函数
    trap cleanup EXIT
    
    # 执行部署步骤
    step1_check_dependencies
    step2_build_frontend
    step3_prepare_files
    step4_upload_files
    step5_server_setup
    step6_configure_nginx
    step7_setup_https
    
    # 显示结果
    show_result
}

# 运行主函数
main
