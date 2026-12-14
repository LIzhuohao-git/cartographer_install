#!/usr/bin/env bash
# 离线安装 ros-humble-cartographer
# 适用: Ubuntu 22.04 (aarch64) + ROS 2 Humble
# 用法: sudo bash install_offline.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEB_DIR="$SCRIPT_DIR/debs"

if [ "$(id -u)" -ne 0 ]; then
  echo "请使用 sudo 运行: sudo bash $0"
  exit 1
fi

if [ ! -d "$DEB_DIR" ] || ! ls "$DEB_DIR"/*.deb >/dev/null 2>&1; then
  echo "错误: 在 $DEB_DIR 下未找到 .deb 安装包"
  exit 1
fi

echo ">>> [1/3] 安装本地 deb 包 (共 $(ls "$DEB_DIR"/*.deb | wc -l) 个)..."
dpkg -i "$DEB_DIR"/*.deb

echo ">>> [2/3] 检查依赖..."
if ! apt-get check >/dev/null 2>&1; then
  echo "    检测到未满足的依赖，尝试自动修复（需要网络或本地 apt 源）..."
  apt-get install -f -y || {
    echo "!!! 依赖修复失败，请确认目标板镜像与打包机一致"
    exit 1
  }
fi

echo ">>> [3/3] 验证安装..."
set +u
# shellcheck disable=SC1091
source /opt/ros/humble/setup.bash
if ros2 pkg executables cartographer_ros; then
  echo ""
  echo "离线安装完成 ✅  cartographer_ros 已可用"
else
  echo "!!! 安装失败: cartographer_ros 不可用"
  exit 1
fi
