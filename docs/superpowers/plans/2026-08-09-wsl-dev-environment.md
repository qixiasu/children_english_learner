# WSL 纯 Linux 开发环境迁移 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将开发环境从 Windows 迁移到 WSL2 Ubuntu，项目放在 `~/projects/children_english_learner`，通过一键脚本 `scripts/wsl_setup.sh` 完成 JDK/Android SDK/Linux Flutter 安装，实现纯 WSL 命令行开发 + 真机无线 ADB 调试。

**Architecture:** 分为两个工作域——Windows 端迁移操作（推分支，为 WSL clone 做准备）与 WSL 端初始化（bash 脚本自动化安装 + 环境变量 + 自检）。脚本幂等可重复运行，官方渠道下载，支持 `MIRROR` 环境变量切换国内镜像。

**Tech Stack:** bash (Ubuntu 24.x, apt 3.2.0), OpenJDK 17, Android cmdline-tools (sdkmanager), Flutter 3.41.7 stable (Linux tar.xz), git, ADB (无线连接真机)

## Global Constraints

- 官方渠道下载：dl.google.com / storage.googleapis.com / github.com/flutter
- Flutter 版本固定 3.41.7 stable，与 Windows 端对齐
- 项目代码路径固定 `~/projects/children_english_learner`
- SDK 路径固定 `~/Android/Sdk`
- Flutter 路径固定 `~/flutter`
- WSL 用户名：qinxuan；内核：6.18.33.2-microsoft-standard-WSL2
- 密钥（腾讯云）不落入仓库，经 `--dart-define` 传入
- 脚本幂等：重复运行不报错、不重复下载
- 脚本以普通用户（非 root）执行，sudo 仅用于 apt 安装

---

### Task 1: Windows 端推送剩余分支

**Files:**（无文件变更，纯 git 操作）
- 无

**Interfaces:**
- Consumes: 当前 Windows 仓库，本地已有 `dev`、`feat/content-supply-chain` 分支
- Produces: 远程 `origin/dev`、`origin/feat/content-supply-chain`，供 Task 3 clone

- [ ] **Step 1: 确认本地分支与远程状态**

Run: `git branch -a && git remote -v`
Expected: 本地 `main`/`dev`/`feat/content-supply-chain`；远程 `origin/main` 已存在

- [ ] **Step 2: 推送 dev 分支**

Run: `git push origin dev`
Expected: 推送成功，输出 `origin/dev`

- [ ] **Step 3: 推送 feat/content-supply-chain 分支**

Run: `git push origin feat/content-supply-chain`
Expected: 推送成功，输出 `origin/feat/content-supply-chain`

- [ ] **Step 4: 验证远程分支齐全**

Run: `git branch -r`
Expected: 输出 `origin/main`、`origin/dev`、`origin/feat/content-supply-chain` 三个远程分支

- [ ] **Step 5: 提交迁移决策记录到设计文档所在提交**

Run: `git log --oneline -2`
Expected: 最近提交为 `docs: add WSL dev environment migration design`（无需新提交，仅确认文档已入库）

---

### Task 2: 编写 WSL 初始化脚本

**Files:**
- Create: `scripts/wsl_setup.sh`

**Interfaces:**
- Consumes: 无（独立脚本，面向 WSL Ubuntu 环境）
- Produces: `~/flutter`（Linux Flutter 3.41.7）、`~/Android/Sdk`（cmdline-tools + platform-tools + platform + build-tools）、`~/.bashrc` 环境变量、`scripts/wsl_setup.sh` 供 Task 3 在 WSL 内执行

- [ ] **Step 1: 编写脚本 `scripts/wsl_setup.sh`**

```bash
#!/usr/bin/env bash
# WSL 纯 Linux 开发环境初始化脚本（幂等，可重复运行）
# 用法: bash scripts/wsl_setup.sh
# 环境变量: MIRROR=... 可切换国内镜像（默认官方）
set -euo pipefail

# 网络可用性探测：1=可用, 0=受限
if curl -sfI --max-time 8 https://dl.google.com >/dev/null 2>&1; then
  NET_OK=1
else
  NET_OK=0
  echo "⚠ 无法访问 dl.google.com；如网络受限，请设置 MIRROR（例: MIRROR=https://mirrors.tuna.tsinghua.edu.cn）"
fi

echo "==> 1/7 安装系统依赖"
sudo apt-get update -y
sudo apt-get install -y curl unzip git zip xz-utils openjdk-17-jdk

echo "==> 2/7 下载并安装 Linux Flutter (3.41.7)"
FLUTTER_ROOT="$HOME/flutter"
if [ ! -d "$FLUTTER_ROOT/.git" ]; then
  git clone -b 3.41.7 --depth 1 https://github.com/flutter/flutter.git "$FLUTTER_ROOT"
else
  echo "Flutter 已存在，跳过下载"
fi

echo "==> 3/7 下载 Android cmdline-tools"
SDK_ROOT="$HOME/Android/Sdk"
mkdir -p "$SDK_ROOT/cmdline-tools"
if [ ! -d "$SDK_ROOT/cmdline-tools/latest" ]; then
  TMP_ZIP="$(mktemp --suffix=.zip)"
  curl -fL -o "$TMP_ZIP" \
    "${MIRROR:-https://dl.google.com/android/repository}/commandlinetools-linux-11076708_latest.zip"
  unzip -q "$TMP_ZIP" -d "$SDK_ROOT/cmdline-tools"
  mv "$SDK_ROOT/cmdline-tools/cmdline-tools" "$SDK_ROOT/cmdline-tools/latest"
  rm -f "$TMP_ZIP"
else
  echo "cmdline-tools 已存在，跳过下载"
fi
SDKMANAGER="$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"

echo "==> 4/7 安装 Android SDK 组件"
yes | "$SDKMANAGER" --sdk_root="$SDK_ROOT" --licenses >/dev/null
"$SDKMANAGER" --sdk_root="$SDK_ROOT" "platform-tools" "platforms;android-36" "build-tools;36.0.0"

echo "==> 5/7 配置环境变量 (~/.bashrc)"
ENV_BLOCK='# >>> 口语喵 WSL 开发环境 >>>
export ANDROID_HOME="$HOME/Android/Sdk"
export JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"
export PATH="$FLUTTER_ROOT/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
# <<< 口语喵 WSL 开发环境 <<<'
# 幂等：仅当未包含标记时追加
if ! grep -q '口语喵 WSL 开发环境' "$HOME/.bashrc"; then
  {
    echo
    echo "$ENV_BLOCK"
  } >> "$HOME/.bashrc"
  echo "环境变量已写入 ~/.bashrc"
else
  echo "~/.bashrc 已配置，跳过"
fi
export ANDROID_HOME="$HOME/Android/Sdk"
export JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"
export PATH="$FLUTTER_ROOT/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"

echo "==> 6/7 权限设置"
sudo chown -R "$(whoami)" "$SDK_ROOT" "$FLUTTER_ROOT"

echo "==> 7/7 自检"
"$FLUTTER_ROOT/bin/flutter" doctor
"$FLUTTER_ROOT/bin/flutter" --version

echo "=========================================="
echo "完成! 新开一个终端，运行 flutter doctor 确认无 blocking 项。"
echo "密钥通过 --dart-define 传入，勿写入代码:"
echo "  flutter run -d <device> --dart-define=TENCENT_APP_ID=... --dart-define=TENCENT_SECRET_ID=... --dart-define=TENCENT_SECRET_KEY=..."
```

- [ ] **Step 2: 验证脚本语法**

Run: `bash -n scripts/wsl_setup.sh`
Expected: 无输出（退出码 0）

- [ ] **Step 3: 验证脚本幂等逻辑（静态检查关键分支）**

Run: `grep -c "已存在，跳过" scripts/wsl_setup.sh`
Expected: `>= 3`（Flutter、cmdline-tools、.bashrc 三处幂等分支）

- [ ] **Step 4: 提交**

```bash
git add scripts/wsl_setup.sh
git commit -m "feat: add WSL dev environment setup script"
```

- [ ] **Step 5: 推送**

Run: `git push origin main`
Expected: 推送成功

---

### Task 3: WSL 内执行迁移与验证

**Files:**（在 WSL 内操作，不修改仓库文件）
- 无仓库文件变更；运行 Task 2 产出的 `scripts/wsl_setup.sh`

**Interfaces:**
- Consumes: Task 1 推送的远程分支、Task 2 的 `scripts/wsl_setup.sh`
- Produces: `~/projects/children_english_learner`（clone）、完整工具链、真机 ADB 连通

- [ ] **Step 1: 在 WSL 内 clone 项目到 ~/projects/**

Run: `wsl bash -lc "mkdir -p ~/projects && git clone git@github.com:qixiasu/children_english_learner.git ~/projects/children_english_learner"`
Expected: clone 成功（若 SSH 未配置则退回 HTTPS：`git clone https://github.com/qixiasu/children_english_learner.git`）

- [ ] **Step 2: 在 WSL 内运行初始化脚本**

Run: `wsl bash -lc "cd ~/projects/children_english_learner && bash scripts/wsl_setup.sh"`
Expected: 脚本完整跑完，`flutter doctor` 输出无 blocking 项

- [ ] **Step 3: 验证 Linux 端工具链版本**

Run: `wsl bash -lc "source ~/.bashrc && flutter --version && java -version && adb version"`
Expected: Flutter 3.41.7、OpenJDK 17、ADB 版本号正常输出

- [ ] **Step 4: 构建冒烟测试**

Run: `wsl bash -lc "cd ~/projects/children_english_learner && flutter build apk --debug"`
Expected: 构建成功，输出 APK 路径

- [ ] **Step 5: 真机无线 ADB 连接**

Run: `wsl bash -lc "adb tcpip 5555 && adb connect <手机IP>:5555 && adb devices"`
Expected: `adb devices` 显示 `device` 状态（非 `unauthorized`/`offline`）

- [ ] **Step 6: WSL 内运行测试套件**

Run: `wsl bash -lc "cd ~/projects/children_english_learner && flutter test"`
Expected: 全部测试通过（与 Windows 端 283 个一致）

- [ ] **Step 7: 记录 WSL 工作流到 CLAUDE.md**

在 WSL 内编辑 `~/projects/children_english_learner/CLAUDE.md`，在「手机开发」段落追加 WSL 工作流说明（clone 路径、`wsl_setup.sh` 用法、无线 ADB 命令、`--dart-define` 密钥传入），提交并推送：
```bash
wsl bash -lc "cd ~/projects/children_english_learner && git add CLAUDE.md && git commit -m 'docs: document WSL workflow' && git push origin main"
```

- [ ] **Step 8: Windows 端同步（可选）**

Run: `git pull origin main`（Windows 端，如需保留归档副本）
Expected: 拉到 CLAUDE.md 更新，工作区干净
