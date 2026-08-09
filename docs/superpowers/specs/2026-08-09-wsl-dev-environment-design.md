# WSL 纯 Linux 开发环境迁移设计

日期：2026-08-09

## 背景与目标

当前项目开发环境基于 Windows（Flutter 3.41.7 stable + Android SDK 36 + JDK）。用户希望**彻底迁入 WSL2 Ubuntu，不再依赖 Windows**，项目代码放在 WSL 内 `~/projects/`。

## 现状

- Windows 端：Flutter/Android SDK/JDK 配置完整（`flutter doctor` 全绿），真机通过无线 ADB（`adb connect <手机IP>:5555`）连接
- WSL2 Ubuntu：已运行，但**无** Linux Flutter、Android SDK、JDK
- 远程仓库：`github.com/qixiasu/children_english_learner.git`，已推 `main`；`dev`、`feat/content-supply-chain` 尚未推送
- 工作流：命令行构建 APK + 真机无线调试，**不需要** Android Studio 或模拟器 GUI

## 约束

- 纯 WSL 开发，Windows 端项目副本只作归档，不参与日常同步
- 官方渠道下载（dl.google.com / storage.googleapis.com / flutter.dev）
- 沿用现有工作流：`flutter build apk` + 无线 ADB 真机调试
- 项目需要的密钥（腾讯云）由用户通过 `--dart-define` 传入，不落入仓库

## 方案：WSL 原生安装 + 一键初始化脚本

### 组件清单

| 组件 | 版本 | 安装方式 | 安装位置 |
|------|------|----------|----------|
| JDK | 17 | `apt install openjdk-17-jdk` | 系统 |
| Android cmdline-tools | latest | Google 官方 zip | `~/Android/Sdk/cmdline-tools` |
| Android platform-tools | latest | `sdkmanager` | `~/Android/Sdk` |
| Android build-tools / platform | 由 Gradle 按需 | `sdkmanager` | `~/Android/Sdk` |
| Flutter | 3.41.7 stable | Linux 版 tar.xz | `~/flutter` |

### 脚本 `scripts/wsl_setup.sh`

在 WSL 内以普通用户执行。幂等，可重复运行。

步骤：
1. **依赖检查/安装**：`apt install -y curl unzip git zip xz-utils openjdk-17-jdk`
2. **下载 Linux Flutter** 到 `~/flutter`，解压，`git checkout 3.41.7` 对齐 Windows 版本
3. **下载 Android cmdline-tools** 到 `~/Android/Sdk/cmdline-tools/latest`，接受 licenses
4. **安装 SDK 组件**：`sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0"`
5. **写 `~/.bashrc` 环境变量**：`export ANDROID_HOME=~/Android/Sdk`、`PATH` 追加 Flutter/bin、Android tools、`export JAVA_HOME`
6. **自检**：运行 `flutter doctor`，输出供人工确认
7. **提示**：设置 SDK 权限（`chmod -R a+w` 或属主），说明 `--dart-define` 密钥传入方式

### 迁移步骤（Windows → WSL）

1. Windows 端推送剩余分支：
   ```bash
   git push origin dev
   git push origin feat/content-supply-chain
   ```
2. WSL 内 clone 到 `~/projects/`：
   ```bash
   git clone git@github.com:qixiasu/children_english_learner.git ~/projects/children_english_learner
   ```
   （SSH 密钥已配置则用 SSH；否则 HTTPS）
3. 运行 `scripts/wsl_setup.sh`
4. 真机连接（无线 ADB，与 Windows 端一致）：
   ```bash
   adb tcpip 5555 && adb connect <手机IP>:5555
   flutter run -d <device>
   ```

### 验证清单

- `flutter doctor` 无 blocking 项
- `flutter build apk --debug` 成功
- `adb devices` 显示真机
- 在 WSL 内 `flutter test` 全通过

## 错误处理

- 下载失败：脚本使用 `curl -f`，失败即退出并提示网络/镜像
- 网络受限：提示用户改用国内镜像（清华 TUNA / 阿里），脚本预留 `MIRROR` 变量（默认空 = 官方）
- license 未接受：`sdkmanager --licenses` 管道自动接受
- 重复运行：已存在的组件跳过下载（`-f` 检测目录）

## 测试

- 脚本幂等性：运行两次，第二次不报错、不重复下载
- 环境变量：新开 shell 后 `flutter --version` / `adb version` 可用
- 构建冒烟：`flutter build apk --debug` 通过
