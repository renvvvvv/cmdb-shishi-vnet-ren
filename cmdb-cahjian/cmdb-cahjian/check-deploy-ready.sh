#!/bin/bash

###############################################################################
# 部署就绪检查脚本
# 用途：检查本地和服务器环境是否满足部署要求
###############################################################################

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo ""
    echo "=========================================="
    echo "$1"
    echo "=========================================="
}

print_check() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $2"
    else
        echo -e "${RED}✗${NC} $2"
    fi
}

# 检查本地环境
check_local() {
    print_header "检查本地环境"
    
    # Node.js
    if command -v node &> /dev/null; then
        NODE_VERSION=$(node --version)
        print_check 0 "Node.js 已安装 ($NODE_VERSION)"
    else
        print_check 1 "Node.js 未安装"
    fi
    
    # npm
    if command -v npm &> /dev/null; then
        NPM_VERSION=$(npm --version)
        print_check 0 "npm 已安装 ($NPM_VERSION)"
    else
        print_check 1 "npm 未安装"
    fi
    
    # ssh
    if command -v ssh &> /dev/null; then
        print_check 0 "SSH 客户端已安装"
    else
        print_check 1 "SSH 客户端未安装"
    fi
    
    # scp
    if command -v scp &> /dev/null; then
        print_check 0 "SCP 已安装"
    else
        print_check 1 "SCP 未安装"
    fi
    
    # 检查项目文件
    if [ -f "package.json" ]; then
        print_check 0 "package.json 存在"
    else
        print_check 1 "package.json 不存在"
    fi
    
    if [ -f "proxy-server.js" ]; then
        print_check 0 "proxy-server.js 存在"
    else
        print_check 1 "proxy-server.js 不存在"
    fi
    
    if [ -f ".env.production" ]; then
        print_check 0 ".env.production 存在"
    else
        print_check 1 ".env.production 不存在"
    fi
    
    # 检查 node_modules
    if [ -d "node_modules" ]; then
        print_check 0 "依赖已安装"
    else
        print_check 1 "依赖未安装（运行 npm install）"
    fi
}

# 检查服务器环境
check_server() {
    print_header "检查服务器环境"
    
    read -p "请输入服务器地址 (例: user@server.com): " SERVER
    
    if [ -z "$SERVER" ]; then
        echo -e "${YELLOW}跳过服务器检查${NC}"
        return
    fi
    
    echo "正在连接服务器..."
    
    # 测试 SSH 连接
    if ssh -o ConnectTimeout=5 "$SERVER" "echo 'SSH连接成功'" &> /dev/null; then
        print_check 0 "SSH 连接成功"
    else
        print_check 1 "SSH 连接失败"
        return
    fi
    
    # 检查 Node.js
    if ssh "$SERVER" "command -v node" &> /dev/null; then
        NODE_VERSION=$(ssh "$SERVER" "node --version")
        print_check 0 "服务器 Node.js 已安装 ($NODE_VERSION)"
    else
        print_check 1 "服务器 Node.js 未安装"
    fi
    
    # 检查 npm
    if ssh "$SERVER" "command -v npm" &> /dev/null; then
        NPM_VERSION=$(ssh "$SERVER" "npm --version")
        print_check 0 "服务器 npm 已安装 ($NPM_VERSION)"
    else
        print_check 1 "服务器 npm 未安装"
    fi
    
    # 检查 Nginx
    if ssh "$SERVER" "command -v nginx" &> /dev/null; then
        print_check 0 "服务器 Nginx 已安装"
    else
        print_check 1 "服务器 Nginx 未安装"
    fi
    
    # 检查 PM2
    if ssh "$SERVER" "command -v pm2" &> /dev/null; then
        print_check 0 "服务器 PM2 已安装"
    else
        print_check 1 "服务器 PM2 未安装（部署时会自动安装）"
    fi
    
    # 检查 sudo 权限
    if ssh "$SERVER" "sudo -n true" &> /dev/null; then
        print_check 0 "有 sudo 权限（无需密码）"
    else
        print_check 1 "需要 sudo 密码（部署时需要输入）"
    fi
}

# 显示建议
show_recommendations() {
    print_header "部署建议"
    
    echo "1. 确保所有必需软件已安装"
    echo "2. 配置 SSH 密钥登录以避免重复输入密码"
    echo "3. 准备好域名并解析到服务器 IP"
    echo "4. 确保防火墙开放 80 和 443 端口"
    echo "5. 建议先在测试服务器上试运行"
    echo ""
    echo "准备就绪后，运行部署脚本："
    echo "  ./deploy.sh  (Linux/Mac)"
    echo "  .\\deploy.ps1  (Windows)"
}

# 主函数
main() {
    print_header "飞书插件部署就绪检查"
    
    check_local
    check_server
    show_recommendations
}

main
