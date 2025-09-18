#!/bin/bash

# Warp2Api Render 部署启动脚本
# 基于原版 start.sh 改写，适配 Render 云平台

set -e  # 遇到错误立即退出

# 从环境变量加载配置，Render 会自动注入环境变量
# 设置默认值
export API_TOKEN="${API_TOKEN:-0000}"
export WARP_REFRESH_TOKEN="${WARP_REFRESH_TOKEN}"
export WARP_JWT="${WARP_JWT}"
export W2A_VERBOSE="${W2A_VERBOSE:-false}"
export NO_PROXY="${NO_PROXY:-127.0.0.1,localhost}"
export PORT="${PORT:-10000}"

# 设置代理排除列表，避免本地服务被代理干扰
if [ -z "$NO_PROXY" ]; then
    export NO_PROXY="127.0.0.1,localhost"
fi

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')] INFO: $1${NC}"
}

log_success() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}"
}

log_error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
}

# 检查Python版本
check_python() {
    log_info "检查Python版本..."
    if ! command -v python3 &> /dev/null; then
        log_error "未找到python3，请确保Python 3.9+已安装"
        exit 1
    fi

    PYTHON_VERSION=$(python3 --version 2>&1 | awk '{print $2}')
    log_info "Python版本: $PYTHON_VERSION"

    # 检查是否为Python 3.9+
    PYTHON_MAJOR=$(echo $PYTHON_VERSION | cut -d. -f1)
    PYTHON_MINOR=$(echo $PYTHON_VERSION | cut -d. -f2)

    if [ "$PYTHON_MAJOR" -lt 3 ] || ([ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -lt 9 ]); then
        log_warning "推荐使用Python 3.9+，当前版本 $PYTHON_VERSION"
    fi
}

# 检查依赖（Render 构建时已安装）
check_dependencies() {
    log_info "检查项目依赖..."

    # 定义需要检查的包
    PACKAGES=("fastapi" "uvicorn" "httpx" "protobuf" "websockets" "openai")
    MISSING_PACKAGES=()

    # 检查每个包
    for package in "${PACKAGES[@]}"; do
        if ! python3 -c "import $package" 2>/dev/null; then
            MISSING_PACKAGES+=("$package")
        fi
    done

    if [ ${#MISSING_PACKAGES[@]} -eq 0 ]; then
        log_success "所有依赖包已安装"
        return 0
    fi

    log_warning "缺少以下依赖包: ${MISSING_PACKAGES[*]}"
    log_error "依赖缺失，请检查 requirements.txt 和构建过程"
    exit 1
}

# 检查网络连通性
check_network() {
    log_info "检查网络连通性..."

    # 检查 https://app.warp.dev 的连通性
    if curl -s --connect-timeout 10 --max-time 30 https://app.warp.dev >/dev/null 2>&1; then
        log_success "网络连通性检查通过"
        echo "✅ 网络连接正常: https://app.warp.dev"
    else
        log_warning "网络连通性检查失败，请确保可以访问 https://app.warp.dev"
        echo "⚠️ 网络连接可能有问题，服务可能无法正常工作"
    fi

    # 终端即时测试联通性并打印结果
    STATUS=$(curl -s -o /dev/null -w "%{http_code} %{time_total}" https://app.warp.dev 2>/dev/null || echo "000 0")
    CODE=$(echo "$STATUS" | awk '{print $1}')
    RTT=$(echo "$STATUS" | awk '{print $2}')
    if [ "$CODE" = "200" ] || [ "$CODE" = "301" ] || [ "$CODE" = "302" ]; then
        echo "🌐 当前 https://app.warp.dev 联通: 是 (HTTP $CODE, 耗时 ${RTT}s)"
    else
        echo "🌐 当前 https://app.warp.dev 联通: 否 (HTTP $CODE)"
    fi
}

# 启动Protobuf桥接服务器
start_bridge_server() {
    log_info "启动Protobuf桥接服务器..."

    # 使用固定端口28888
    BRIDGE_PORT=28888
    
    # 启动服务器（后台运行）
    nohup python3 server.py --port $BRIDGE_PORT > bridge_server.log 2>&1 &
    BRIDGE_PID=$!

    # 等待服务器启动
    log_info "等待Protobuf桥接服务器启动..."
    for i in {1..30}; do
        if curl -s http://localhost:$BRIDGE_PORT/healthz >/dev/null 2>&1; then
            log_success "Protobuf桥接服务器启动成功 (PID: $BRIDGE_PID)"
            log_info "📍 Protobuf桥接服务器地址: http://localhost:$BRIDGE_PORT"
            return 0
        fi
        sleep 1
    done

    log_error "Protobuf桥接服务器启动失败"
    cat bridge_server.log
    exit 1
}

# 启动OpenAI兼容API服务器
start_openai_server() {
    log_info "启动OpenAI兼容API服务器..."
    log_info "📍 OpenAI兼容API服务器将启动在端口: $PORT"

    # 直接启动服务器（前台运行，Render需要）
    python3 openai_compat.py --port $PORT
}

# 显示服务器状态
show_status() {
    echo
    echo "=========================================="
    echo "🚀 Warp2Api 在 Render 上启动"
    echo "=========================================="
    echo "📍 Protobuf桥接服务器: http://localhost:28888"
    echo "📍 OpenAI兼容API服务器: http://localhost:$PORT"
    echo "📍 对外访问地址: https://your-app.onrender.com"
    echo "📍 API文档: https://your-app.onrender.com/docs"
    echo "🔗 BaseUrl: https://your-app.onrender.com/v1"
    echo
    echo "🔧 支持的模型:"
    echo "   • claude-4-sonnet"
    echo "   • claude-4-opus"
    echo "   • claude-4.1-opus"
    echo "   • gemini-2.5-pro"
    echo "   • gpt-4.1"
    echo "   • gpt-4o"
    echo "   • gpt-5"
    echo "   • gpt-5 (high reasoning)"
    echo "   • o3"
    echo "   • o4-mini"
    echo
    echo "🔑 当前API接口Token: $API_TOKEN"
    echo "=========================================="
}

# 主函数
main() {
    echo "=========================================="
    echo "🚀 Warp2Api Render 部署启动脚本"
    echo "=========================================="

    # 检查环境
    check_python
    check_dependencies
    check_network

    # 显示状态信息
    show_status

    # 启动桥接服务器
    start_bridge_server

    # 启动OpenAI兼容服务器（前台运行）
    start_openai_server
}

# 执行主函数
main "$@"