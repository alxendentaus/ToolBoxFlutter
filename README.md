# ToolBox Flutter

多功能工具箱 App（Material 3 风格），基于 Flutter 构建。

## 功能

- **倒计时**：新增/编辑/删除倒计时，本地到期通知，Material 3 卡片列表，每秒刷新
- **桌面小组件**：iOS WidgetKit 小组件，通过 App Group 与 Flutter 主 App 共享最近一个倒计时数据
- **文件管理**：App 沙盒文档目录浏览、新建文件夹、重命名、删除、导入、分享（iOS 文件 App 可见）

## 技术栈

- Flutter 3.50.3 / Dart 3.14.3
- 状态管理：provider
- 本地存储：shared_preferences
- 本地通知：flutter_local_notifications
- 桌面小组件：home_widget + 原生 SwiftUI WidgetKit target
- 文件：path_provider + file_picker + share_plus

## 本地开发

```bash
flutter pub get
flutter run
```

Web 构建验证（文件管理在 Web 上不可用，真机正常）：
```bash
flutter build web --release
```

## 云端打包（未签名 IPA）

`codemagic.yaml` 配置了 Codemagic 工作流：推送到 `main` 后自动构建，产出未签名 IPA。
下载后用 SideStore + 免费 Apple ID 签名安装，每 7 天在手机上 Refresh 续签，无需付费账号。

## 目录结构

```
lib/
  main.dart                       # 入口 + 底部导航 + Provider
  models/countdown_event.dart     # 倒计时模型
  services/
    countdown_store.dart          # 倒计时 CRUD + Widget 同步
    notification_service.dart     # 本地通知
    file_store.dart               # 文件管理
  screens/
    countdown_list_screen.dart
    countdown_edit_screen.dart
    file_manager_screen.dart
ios/
  Runner/                         # Flutter 主 App
  CountdownWidget/                # 原生 WidgetKit target
  Runner.xcodeproj/               # 已集成 Widget target
```
