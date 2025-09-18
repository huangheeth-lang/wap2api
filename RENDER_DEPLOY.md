# Warp2Api Render 部署指南

## 部署步骤

### 1. 准备 GitHub 仓库
将项目推送到 GitHub 仓库：
```bash
git add .
git commit -m "Add Render deployment configuration"
git push origin master
```

### 2. 在 Render 创建服务

#### 方式一：使用 render.yaml（推荐）
1. 登录 [Render Dashboard](https://dashboard.render.com)
2. 点击 "New" -> "Blueprint"
3. 连接你的 GitHub 仓库
4. Render 会自动读取 `render.yaml` 配置

#### 方式二：手动创建
1. 登录 [Render Dashboard](https://dashboard.render.com)
2. 点击 "New" -> "Web Service"
3. 连接你的 GitHub 仓库
4. 配置以下设置：
   - **Name**: warp2api
   - **Environment**: Python 3
   - **Region**: Oregon (或其他区域)
   - **Branch**: master
   - **Build Command**: `pip install -r requirements.txt`
   - **Start Command**: `chmod +x start_render.sh && ./start_render.sh`

### 3. 设置环境变量
在 Render Dashboard 的 Environment 标签中添加：

**必需变量：**
- `API_TOKEN`: 你的 API 访问令牌（如：0000 或自定义安全令牌）
- `WARP_REFRESH_TOKEN`: 从 Warp 应用获取的刷新令牌
- `WARP_JWT`: 从 Warp 应用获取的 JWT 令牌

**可选变量：**
- `W2A_VERBOSE`: false（日志级别）
- `NO_PROXY`: 127.0.0.1,localhost

### 4. 获取 Warp 认证信息
从你的 `.env` 文件中复制以下值到 Render 环境变量：
- WARP_REFRESH_TOKEN
- WARP_JWT

### 5. 部署验证
部署完成后，访问以下端点验证：
- Health Check: `https://your-app.onrender.com/healthz`
- API 文档: `https://your-app.onrender.com/docs`
- 模型列表: `https://your-app.onrender.com/v1/models`

### 6. 使用示例
```bash
curl -X POST https://your-app.onrender.com/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_API_TOKEN" \
  -d '{
    "model": "claude-4-sonnet",
    "messages": [{"role": "user", "content": "Hello"}],
    "stream": false
  }'
```

## 注意事项

1. **冷启动**: Render 免费计划会在 15 分钟无活动后休眠，首次请求可能需要等待
2. **端口配置**: Render 自动分配端口，通过 `PORT` 环境变量提供
3. **日志查看**: 在 Render Dashboard 的 Logs 标签查看运行日志
4. **安全性**: 请使用强密码作为 API_TOKEN，不要使用默认值

## 故障排除

### 常见问题：
1. **构建失败**: 检查 `requirements.txt` 是否正确
2. **启动失败**: 检查环境变量是否正确设置
3. **认证失败**: 确认 WARP_REFRESH_TOKEN 和 WARP_JWT 有效

### 查看日志：
```bash
# 在 Render Dashboard 的 Logs 标签中查看实时日志
```