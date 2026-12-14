#!/usr/bin/env bash
# 在线安装 ros-humble-cartographer
# 适用: Ubuntu 22.04 (aarch64) + ROS 2 Humble，需联网
# 用法: sudo bash install_online.sh
set -euo pipefail

ROS_KEY_CN="https://mirrors.tuna.tsinghua.edu.cn/rosdistro/ros.key"
ROS_KEY_OFFICIAL="https://raw.githubusercontent.com/ros/rosdistro/master/ros.key"

if [ "$(id -u)" -ne 0 ]; then
  echo "请使用 sudo 运行: sudo bash $0"
  exit 1
fi

if [ ! -d /opt/ros/humble ]; then
  echo "错误: 未检测到 /opt/ros/humble，请先安装 ROS 2 Humble"
  exit 1
fi

echo ">>> [1/4] 刷新 ROS apt 签名密钥（旧密钥已过期）..."
if ! curl -fsSL --connect-timeout 10 "$ROS_KEY_CN" -o /usr/share/keyrings/ros-archive-keyring.gpg; then
  echo "    清华镜像下载失败，改用官方源..."
  curl -fsSL "$ROS_KEY_OFFICIAL" -o /usr/share/keyrings/ros-archive-keyring.gpg
fi

echo ">>> [2/4] 更新 apt 索引..."
apt-get update

echo ">>> [3/4] 安装 cartographer..."
DEBIAN_FRONTEND=noninteractive apt-get install -y ros-humble-cartographer-ros

echo ">>> [4/4] 验证安装..."
set +u
# shellcheck disable=SC1091
source /opt/ros/humble/setup.bash
ros2 pkg executables cartographer_ros

echo ""
echo "在线安装完成 ✅  cartographer_ros 已可用"
