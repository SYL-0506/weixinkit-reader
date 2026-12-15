# 微阅文档（WeiXinKit Reader）

一个轻量、免登录的手机文档阅读器。核心用途：在**微信里收到 HTML / PDF / Excel 文件时，选本 App 作为打开方式**，直接打开阅读；HTML 的 JS 动态效果与数学公式（MathML）完整保留。

- 不联网、不上传文件、不登录注册
- 安卓可直接编译出 APK 安装
- 苹果源码 + GitHub 云端编译出 IPA，再用爱思助手签名安装
- 支持：HTML（动态效果+公式）、PDF、Word、Excel、TXT

---

## 一、工程结构

```
weixinkit-reader/
├── app/                          # 安卓原生工程（Kotlin + WebView）
│   └── src/main/
│       ├── AndroidManifest.xml   # 注册文件类型 → 微信「用其他应用打开」能选到本 App
│       ├── java/com/weixinkit/reader/MainActivity.kt   # 接收分享/文件、桥接渲染
│       ├── res/                  # 图标、样式、FileProvider 路径
│       └── assets/               # 内置渲染内核（HTML/PDF/Excel）
│           ├── index.html
│           └── vendor/           # pdf.js / mammoth / SheetJS（本地，无外链）
├── ios/WeiXinKitReader/          # 苹果原生工程（Swift + WKWebView）
│   ├── WeiXinKitReader.xcodeproj/
│   └── WeiXinKitReader/
│       ├── Info.plist            # CFBundleDocumentTypes → 苹果「用其他应用打开」
│       ├── AppDelegate.swift
│       ├── ReaderViewController.swift
│       └── www/                  # 与安卓同一套渲染内核
└── .github/workflows/build-ipa.yml   # 云端 Mac 编译 IPA 的自动流程
```

两个平台共用同一套 `assets/index.html` 渲染内核。改了内核记得同步到 `ios/.../www/`。

---

## 二、安卓端：编译与安装

### 编译（本机已配好环境）
```bash
export JAVA_HOME=<JDK17路径>
export PATH="$JAVA_HOME/bin:$PATH"
gradle assembleDebug --no-daemon
```
产物：`app/build/outputs/apk/debug/app-debug.apk`

### 安装
把 APK 传到手机点击安装；首次需允许「安装未知来源应用」。

### 在微信里设为打开方式
1. 微信里收到 HTML/PDF/Excel 文件，点开或长按；
2. 点「…」→「用其他应用打开」（部分版本叫"更多打开方式"）；
3. 选「微阅文档」→ 以后可点「始终」。
   - 微信版本建议 8.0.62 及以上（新版对「用其他应用打开」支持更完整）。

---

## 三、苹果端：云端编译 → 爱思签名 → 安装

### 第 1 步：云端编译出 IPA（不用 Mac）
1. 在 GitHub 新建一个仓库（Public 或 Private 均可）；
2. 把本目录整个上传/推送到仓库（保留 `.github/workflows/build-ipa.yml`）；
3. 仓库页面点 **Actions** → 左侧选「云端编译 IPA（微阅文档）」→ **Run workflow**；
4. 等几分钟跑完，进入这次运行，页面底部 **Artifacts** 下载 `WeiXinKitReader-unsigned-IPA`（是个 zip，解压得到 `WeiXinKitReader_unsigned.ipa`）。

### 第 2 步：爱思助手签名 + 安装
1. 电脑装爱思助手，用数据线连 iPhone，点「信任此电脑」；
2. 工具箱 →「IPA 文件签名」→ 添加刚下载的 IPA；
3. 选「使用 Apple ID 签名」→ 添加你的 Apple ID（用你自己的账号）→ 开始签名；
4. 签名完成后点「打开已签名 IPA 位置」，双击用爱思助手安装；
5. 手机上首次打开前：设置 → 通用 → VPN与设备管理（或"描述文件"）→ 信任该开发者。

### 第 3 步：7 天续签
Apple ID 免费个人签名有效期 **7 天**，到期 App 会打不开。到期后重复第 2 步重签、重装即可（图标变灰不用删，直接覆盖安装）。想省事可考虑付费证书（1 年）或 TestFlight。

### 在微信里设为打开方式
微信里点文件 →「…」→「用其他应用打开」→ 选「微阅文档」。
首次可在 iOS 弹窗里允许。

---

## 四、常见问题

- **微信打开方式列表里没有本 App？** 把微信升到最新版；HTML 这种微信自己打不开的格式一定会给列表；PDF/Excel 长按文件再找「用其他应用打开」。若仍没有，先把文件存到手机「文件」App，再从本 App 里点「＋ 选择文件」打开。
- **HTML 动态效果/公式没了？** 用本 App 打开（不要用微信内置浏览器），内核完整保留 JS 与原生 MathML。
- **PDF/Excel 排版不够原样？** 点内嵌工具栏的「系统打开」转交 WPS/Office 获得 100% 原样排版。
- **iOS 提示"未受信任的企业级开发者"？** 见苹果端第 2 步第 5 条，去设置里信任。
