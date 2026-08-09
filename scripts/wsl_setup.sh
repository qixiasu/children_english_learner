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
export PATH="$HOME/flutter/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
# <<< 口语喵 WSL 开发环境 <<<'
# 幂等：仅当未包含标记时追加
if ! grep -q '口语喵 WSL 开发环境' "$HOME/.bashrc"; then
  {
    echo
    echo "$ENV_BLOCK"
  } >> "$HOME/.bashrc"
  echo "环境变量已写入 ~/.bashrc"
else
  echo "~/.bashrc 已存在，跳过"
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
