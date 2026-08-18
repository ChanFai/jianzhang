# 简账

简账是一款离线、私密的个人记账 Android 应用。它使用 Flutter 构建，账本数据保存在手机本地，不需要注册或连接服务器。

![简账 UI 预览](docs/ui-preview.png)

## 功能

- 收入、支出的新增、编辑与删除
- 常用分类和自定义分类
- 现金、微信、支付宝、银行卡等多账户管理
- 月度总预算与分类预算
- 分类支出饼图与近 7 天趋势图
- 按月份、收支类型、备注、分类和账户筛选流水
- 浅色、深色和跟随系统三种主题
- JSON 数据备份、分享与恢复
- SQLite 离线存储，无广告、无账号、无联网依赖

## 技术栈

- Flutter 3.44+
- Dart 3.12+
- Provider
- SQLite / sqflite
- fl_chart
- shared_preferences
- file_picker / share_plus

## 本地运行

```bash
flutter pub get
flutter run
```

需要 Flutter 3.44 或更高版本，以及已配置的 Android SDK。

## 构建 Android APK

```bash
flutter build apk --release
```

生成文件位于：

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 数据与隐私

- 流水、账户、分类和预算均保存在设备本地 SQLite 数据库中。
- 应用不会上传账本数据，也没有埋点或广告 SDK。
- 卸载应用会同时删除本地数据；请在“我的 → 备份并导出”中定期保存 JSON 备份。
- 从备份恢复会覆盖当前账本，恢复前建议先导出当前数据。

## 项目结构

```text
lib/
├── data/       # SQLite 数据库
├── models/     # 账目、分类、账户与预算模型
├── screens/    # 页面
├── services/   # 备份与恢复
├── state/      # 应用状态
├── theme/      # 主题和颜色
├── utils/      # 格式化与图标工具
└── widgets/    # 通用组件
```

## 测试

```bash
flutter analyze
flutter test
```

## 开源许可

本项目采用 [MIT License](LICENSE)。你可以自由使用、修改和分发，但需要保留原始版权和许可声明。

当前版本：`1.0.0`
