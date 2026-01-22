#!/bin/bash

###############################################################################
# Git 提交前检查脚本
# 用途：确保 dist 目录已构建并准备提交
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

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# 检查 dist 目录
check_dist() {
    print_header "检查构建产物"
    
    if [ ! -d "dist" ]; then
        print_check 1 "dist 目录不存在"
        print_warning "需要运行: npm run build"
        return 1
    else
        print_check 0 "dist 目录存在"
    fi
    
    # 检查必要文件
    if [ ! -f "dist/index.html" ]; then
        print_check 1 "dist/index.html 不存在"
        return 1
    else
        print_check 0 "dist/index.html 存在"
    fi
    
    if [ ! -d "dist/assets" ]; then
        print_check 1 "dist/assets 目录不存在"
        return 1
    else
        print_check 0 "dist/assets 目录存在"
    fi
    
    # 检查 assets 文件
    local css_count=$(find dist/assets -name "*.css" | wc -l)
    local js_count=$(find dist/assets -name "*.js" | wc -l)
    
    if [ $css_count -eq 0 ]; then
        print_check 1 "没有找到 CSS 文件"
        return 1
    else
        print_check 0 "找到 $css_count 个 CSS 文件"
    fi
    
    if [ $js_count -eq 0 ]; then
        print_check 1 "没有找到 JS 文件"
        return 1
    else
        print_check 0 "找到 $js_count 个 JS 文件"
    fi
    
    return 0
}

# 检查源文件是否有修改
check_source_changes() {
    print_header "检查源文件修改"
    
    if ! command -v git &> /dev/null; then
        print_warning "Git 未安装，跳过检查"
        return 0
    fi
    
    # 检查是否在 Git 仓库中
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        print_warning "不在 Git 仓库中，跳过检查"
        return 0
    fi
    
    # 检查源文件是否有修改
    local source_files="index.html main.js api.js style.css"
    local has_changes=0
    
    for file in $source_files; do
        if [ -f "$file" ]; then
            if git diff --quiet "$file" 2>/dev/null; then
                print_check 0 "$file 无修改"
            else
                print_check 1 "$file 有修改"
                has_changes=1
            fi
        fi
    done
    
    if [ $has_changes -eq 1 ]; then
        print_warning "源文件有修改，建议重新构建"
        return 1
    fi
    
    return 0
}

# 检查 package.json 配置
check_package_json() {
    print_header "检查 package.json 配置"
    
    if [ ! -f "package.json" ]; then
        print_check 1 "package.json 不存在"
        return 1
    fi
    
    # 检查 output 字段
    if grep -q '"output".*"dist"' package.json; then
        print_check 0 'package.json 包含 "output": "dist"'
    else
        print_check 1 'package.json 缺少 "output": "dist"'
        return 1
    fi
    
    return 0
}

# 检查 .gitignore
check_gitignore() {
    print_header "检查 .gitignore 配置"
    
    if [ ! -f ".gitignore" ]; then
        print_warning ".gitignore 不存在"
        return 0
    fi
    
    # 检查是否忽略了 dist
    if grep -q "^dist$" .gitignore || grep -q "^dist/$" .gitignore; then
        print_check 1 ".gitignore 中忽略了 dist 目录"
        print_warning "需要从 .gitignore 中移除 dist"
        return 1
    else
        print_check 0 ".gitignore 不忽略 dist 目录"
    fi
    
    return 0
}

# 显示建议
show_recommendations() {
    print_header "提交建议"
    
    echo "1. 确保已运行 npm run build"
    echo "2. 检查 dist 目录包含完整文件"
    echo "3. 提交所有文件（包括 dist）："
    echo "   git add ."
    echo "   git commit -m 'build: 更新构建产物'"
    echo "   git push"
    echo ""
    echo "详细说明请查看: 飞书插件提交说明.md"
}

# 主函数
main() {
    print_header "飞书插件提交前检查"
    
    local all_passed=0
    
    # 执行检查
    check_dist
    if [ $? -ne 0 ]; then
        all_passed=1
    fi
    
    check_package_json
    if [ $? -ne 0 ]; then
        all_passed=1
    fi
    
    check_gitignore
    if [ $? -ne 0 ]; then
        all_passed=1
    fi
    
    check_source_changes
    if [ $? -ne 0 ]; then
        print_warning "建议重新构建: npm run build"
    fi
    
    # 显示结果
    echo ""
    if [ $all_passed -eq 0 ]; then
        echo -e "${GREEN}✓ 所有检查通过，可以提交！${NC}"
        show_recommendations
        exit 0
    else
        echo -e "${RED}✗ 检查未通过，请修复问题后再提交${NC}"
        echo ""
        echo "修复步骤："
        echo "1. 运行: npm run build"
        echo "2. 检查 package.json 包含 \"output\": \"dist\""
        echo "3. 确保 .gitignore 不忽略 dist 目录"
        echo "4. 重新运行此脚本"
        exit 1
    fi
}

main
