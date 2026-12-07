# 实时翻译 App（Flutter）

一款中英实时互译的手机 App：说话或输入文字，译文自动刷新，无需点提交。

## 已实现功能

- **实时翻译**：文字/语音输入变化后 400ms 防抖自动翻译，无需点提交
- **语音输入**：App 内置语音识别，可切换中文/英文识别语言
- **自动方向**：自动识别输入语言，英文→中文、中文→英文；也可手动锁定方向
- **混合翻译**：联网用免费翻译 API（支持任意句子），断网自动降级到本地词库（常用词句）
- **三态处理**：加载中 / 空结果 / 错误（带重试按钮）齐全
- **离线提示**：使用离线词库时明确提示，避免误导
- **译文朗读**：只朗读英文译文（中文→英文时）；语音输入结束后自动朗读，手动打字时点译文卡片的「朗读」按钮，再点一次停止。用手机系统语音引擎，音色为系统默认，无需额外权限

## 目录结构

```
realtime_translator/
├── lib/
│   ├── main.dart                        # 入口 + 状态注入
│   ├── app.dart                         # 主题配置
│   ├── models/translation.dart          # 数据模型与方向文案
│   ├── services/
│   │   ├── language_detector.dart       # 中英语言检测
│   │   ├── offline_dictionary.dart      # 离线词库（降级用）
│   │   ├── translation_service.dart     # 联网翻译 + 离线降级
│   │   ├── speech_service.dart          # 语音识别封装
│   │   └── tts_service.dart             # 译文朗读（文字转语音）
│   ├── providers/translator_provider.dart  # 状态管理 + 防抖 + 竞态处理
│   ├── pages/translator_page.dart       # 主翻译页
│   └── widgets/
│       ├── direction_chip.dart          # 方向指示器
│       ├── result_card.dart             # 原文/译文卡片
│       └── status_view.dart             # 加载/空/错误三态
├── android/app/src/main/AndroidManifest.xml  # Android 权限
├── ios/Runner/Info.plist                # iOS 权限
└── pubspec.yaml                         # 依赖配置
```

## 怎么在手机上使用（先看这里）

手机装不了源码，需要一个 **APK 安装包**。有三条路，按省心程度排序：

### 路线 A：云端自动打包（推荐，不用装任何开发环境）

我已经在 `.github/workflows/build-apk.yml` 配好了自动打包，你只需要：

> **最常见的坑**：用网页版传文件夹时，隐藏的 `.github` 文件夹会被漏掉，导致 Actions 里看不到 "Build Android APK"。
> 解决办法：在 GitHub 仓库页面点 `Add file` → `Create new file`，文件名直接填 `.github/workflows/build-apk.yml`（GitHub 会自动建目录），
> 把本仓库 `.github/workflows/build-apk.yml` 的内容完整粘贴进去 → `Commit new file`。然后刷新 Actions 就能看到工作流了。

> **第二个坑**：如果构建报错 `Build failed due to use of deleted Android v1 embedding`，
> 是因为仓库里只有 `AndroidManifest.xml`，缺 `build.gradle` / `MainActivity` 等安卓脚手架。
> 最新版本的工作流已内置修复：构建前自动执行 `flutter create . --platforms android` 补全脚手架，
> 并自动注入网络/麦克风权限与中文 App 名。把最新的 `.github/workflows/build-apk.yml` 内容更新到仓库即可。

> 你的仓库已存在时，用下面这套（克隆已有仓库 → 复制文件 → 推送）。如果是全新仓库还没建，才用"新建仓库"流程。

1. 下载安装 **GitHub Desktop**（desktop.github.com），用 GitHub 账号登录。
2. 菜单 `File` → `Clone repository`（文件 → 克隆仓库）→ 切到 **URL** 标签 → 填入仓库地址：
   `https://github.com/Luciano-cheng/Translator` → 选一个本地位置（如桌面）→ 点 **Clone**。
3. 打开资源管理器，进入刚克隆出来的 `Translator` 文件夹。
4. 再开一个资源管理器窗口，进入项目文件夹：
   `D:\workbuddy cache\2026-12-07-13-57-22\realtime_translator`
5. **先在项目窗口点顶部「查看 → 显示 → 隐藏的项目」打勾** —— 否则看不到 `.github` 文件夹，自动打包会失效！
6. 在项目文件夹按 `Ctrl+A` 全选 → `Ctrl+C` 复制 → 切到 `Translator` 文件夹 `Ctrl+V` 粘贴。
   - 弹出"文件已存在，是否替换"时，勾选"对所有文件执行此操作"→ 点**替换**（旧 README 会被新版覆盖）。
7. 回到 GitHub Desktop，左侧列出所有新增/修改文件 → 底部 Summary 写 `init flutter app` → 点蓝色 **Commit to main**。
8. 点右上 **Push origin** → 等几秒 → 打开 `github.com/Luciano-cheng/Translator` 刷新，确认文件都在。
9. 点仓库顶部 **Actions** 标签 → 左侧点 **Build Android APK** → 点 **Run workflow** → 绿色按钮运行。
10. 等 3–8 分钟，跑完后点进这次任务，页面底部 **Artifacts** 里有个 `app-release-apk`，下载并解压，得到 `app-release.apk`。
11. 把这个 APK 文件传到手机（微信文件传输助手 / USB 数据线 / 网盘都行），在手机上点开安装。
   - 首次安装需允许「安装未知来源应用」（系统提示时点允许）。

> 注意：GitHub 仓库必须是 Public 才能免登录下载构建产物（或用自己的账号登录下载）。

### 路线 B：在自己电脑上打包

适合电脑已装 Android Studio 的人：

```bash
cd realtime_translator
flutter pub get
flutter build apk --release
```

产物在 `build/app/outputs/flutter-apk/app-release.apk`，传到手机安装即可。详细环境安装见下方「打包 Android APK」章节。

### 路线 C：让有 Android 环境的朋友帮忙

把整个 `realtime_translator` 文件夹发给朋友，让ta执行路线 B 的两条命令，把得到的 APK 发回给你。

### 小米/华为等国内手机语音识别没反应怎么办

`speech_to_text` 依赖手机系统自带的语音识别引擎。国内品牌手机（小米/华为/OPPO/vivo）有的不带 Google 语音服务，会出现"点麦克风说话却没文字"。排查顺序：

1. **先看提示**：最新版 App 点麦克风后，按钮下方会显示"正在启动语音识别"→"正在聆听，请说话"。如果 6 秒还没识别出字，会给出明确错误提示。
2. **确认麦克风权限**：手机 设置 → 应用管理 → 实时翻译 → 权限 → 允许"录音"。
3. **听写模式兼容修复**：最新版已移除部分国内机型不兼容的 `ListenMode.dictation`，请重新打包后再试。
4. **安装语音服务**：部分机型需安装 Google 语音服务（Google Play 服务）才能识别；没有的话，可先用键盘打字输入，翻译和朗读功能都正常。
5. 如果仍不行，说明该机型系统语音引擎不可用，需要改用国内语音服务（百度/讯飞，需注册开发者账号拿密钥）——属于后续可扩展项。

### 关于 iPhone

iOS 不能像安卓那样直接安装未签名 App。需要 macOS + Xcode + 苹果开发者账号（年费）或 TestFlight 才能装到 iPhone，V1 以安卓为主，暂不展开。

---

## 本地运行

> 前提：本机已安装 Flutter SDK（建议 3.19+）并配置好 Android Studio / Android SDK。
> 当前交付环境未安装 Flutter，请在你自己的开发机上执行以下步骤。

```bash
cd realtime_translator

# 1. 拉取依赖
flutter pub get

# 2. 检查环境（按提示修复缺失项）
flutter doctor

# 3. 连接真机或启动模拟器后运行
flutter run
```

## 打包 Android APK

```bash
# 1. 生成签名密钥（只需一次，替换下面信息）
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

# 2. 在 android/key.properties 中配置（新建文件，不要提交到 git）
storePassword=你的密钥库密码
keyPassword=你的密钥密码
storeFile=/你的绝对路径/upload-keystore.jks
keyAlias=upload

# 3. 在 android/app/build.gradle 中启用签名（在 android {} 块内加入）
#    def keystoreProperties = new Properties()
#    keystoreProperties.load(new FileInputStream(rootProject.file('key.properties')))
#    signingConfigs { release { keyAlias keystoreProperties['keyAlias'] ... } }
#    buildTypes { release { signingConfig signingConfigs.release } }

# 4. 打包
flutter build apk --release

# 产物：build/app/outputs/flutter-apk/app-release.apk
# 真机安装：adb install build/app/outputs/flutter-apk/app-release.apk
```

> 调试阶段可直接 `flutter build apk --debug` 免签名，产物同样可安装测试。

## 打包 iOS IPA（可选，V1 以 Android 为主）

```bash
# 需在 macOS + Xcode 环境下
flutter build ipa --release
# 需要苹果开发者账号签名，或通过 TestFlight 分发
```

## 常见问题排查

| 报错 | 原因 | 解决 |
|---|---|---|
| `cmdline-tools not found` | 未装 Android SDK Command-line Tools | Android Studio → SDK Manager → 勾选 Command-line Tools |
| `Gradle build failed` | 缓存冲突 | 执行 `flutter clean && flutter pub get` 后重编 |
| 语音识别无反应 | 未授权麦克风 | 系统设置里给 App 开麦克风权限；确认 `AndroidManifest.xml` 含 `RECORD_AUDIO` |
| 翻译一直是离线词库 | 联网接口不通 | 检查网络；免费接口有额度限制，可在 `translation_service.dart` 换成自己的 API |
| iOS 启动崩溃 | 缺权限描述 | 确认 `Info.plist` 含 `NSSpeechRecognitionUsageDescription` 与 `NSMicrophoneUsageDescription` |

## 说明与边界

- 免费翻译接口有调用额度限制，仅适合体验与开发；正式产品请替换为自有 API（在 `lib/services/translation_service.dart` 的 `_onlineEndpoints` 处修改）。
- 离线方案是**高频词句词库**，不是完整离线大模型；任意长句的离线翻译需引入端侧模型，属后续版本范围。
- 本专家只提供本地打包指引，不涉及应用商店上架与资质审核。
