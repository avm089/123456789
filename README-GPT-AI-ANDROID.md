# GPT AI Android 客户端

本分支新增 Android WebView 客户端和 GitHub Actions APK 构建工作流。

## 已实现
- Android 客户端入口与聊天界面
- 15 个接口选择项，对应后端 `/chat/v1` 至 `/chat/v15`
- 可配置后端根地址，保存在设备本地
- 统一发送 `userMessage` 和标准 `messages` 历史
- GitHub Actions 自动构建 Debug APK 并上传为工作流 Artifact

## 重要：后端仍需部署
本客户端不会把第三方上游服务伪装成已上线。需要先部署原项目 https://github.com/OshekharO/GPT-AI ，其 Express 服务会挂载 15 个 scraper 路由。部署后，在 App 中填写服务根地址，例如你的 HTTPS 域名。

部分接口需要环境变量 API Key（例如 V1 的 `POLLINATIONS_API_KEY`、V2 的 `OPENROUTER_API_KEY`、V12 的 `AIRFORCE_API_KEY`）。请在后端托管平台的环境变量设置中配置，不要写入 APK 或提交到 Git。

## 构建 APK
推送本分支后，打开 GitHub 仓库的 Actions，运行 **Build Android APK**。完成后进入对应运行记录，在 Artifacts 下载 `GPT-AI-Android-debug`，解压得到 `app-debug.apk`。也可在 Actions 页面手动触发 workflow_dispatch。

## 兼容性说明
原项目的 15 个 scraper 使用不同请求协议和上游服务，且部分只接受单条 userMessage。客户端同时提交 userMessage 与 messages，但原 scraper 内部仍按各自实现处理。接口能否成功还取决于上游服务是否可用、授权和限流策略。
