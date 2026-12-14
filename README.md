# ros-humble-cartographer 安装说明

> 适用平台：**Ubuntu 22.04 (jammy) / ARM64 (aarch64)**，已安装 **ROS 2 Humble**
> 本目录同时提供**在线安装**和**离线安装**两种方式，离线 `.deb` 安装包已放在 `debs/` 下，可直接拷贝到相同板子使用。

## 目录结构

```
cartographer_install/
├── README.md              # 本说明文档
├── install_online.sh      # 在线安装一键脚本（板子能联网时用）
├── install_offline.sh     # 离线安装一键脚本（板子不能联网时用）
└── debs/                  # 离线安装包（13 个 .deb，arm64）
    ├── *.deb
    ├── Packages           # 本地 apt 源索引
    └── Packages.gz
```

安装内容（共 13 个包 = 5 个 ROS 包 + 8 个系统依赖库）：

| 包名 | 说明 |
|---|---|
| ros-humble-cartographer | Cartographer SLAM 核心库 |
| ros-humble-cartographer-ros | ROS 2 节点（cartographer_node 等） |
| ros-humble-cartographer-ros-msgs | Cartographer 消息定义 |
| ros-humble-pcl-msgs / pcl-conversions | PCL 消息与转换 |
| protobuf / abseil 相关 | Cartographer 编译期依赖的库 |

---

## 一、在线安装（板子可联网）

### 1. 刷新 ROS apt 签名密钥（必做）

ROS 官方旧密钥已于 2025 年过期，不更新会在 `apt update` 时报
`EXPKEYSIG F42ED6FBAB17C654 Open Robotics` 错误，导致无法下载 cartographer 包。

```bash
# 国内网络（清华镜像）
sudo curl -sSL https://mirrors.tuna.tsinghua.edu.cn/rosdistro/ros.key \
  -o /usr/share/keyrings/ros-archive-keyring.gpg

# 国外网络可用官方地址
# sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
#   -o /usr/share/keyrings/ros-archive-keyring.gpg
```

### 2. 确认 ROS 2 软件源已配置

检查 `/etc/apt/sources.list.d/ros2.list` 是否存在，内容类似：

```
deb [arch=arm64 signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] https://mirrors.tuna.tsinghua.edu.cn/ros2/ubuntu jammy main
```

若不存在则添加（清华源）：

```bash
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] https://mirrors.tuna.tsinghua.edu.cn/ros2/ubuntu jammy main" | \
  sudo tee /etc/apt/sources.list.d/ros2.list
```

### 3. 安装

```bash
sudo apt update
sudo apt install -y ros-humble-cartographer-ros
```

### 4. 一键脚本

```bash
cd cartographer_install
sudo bash install_online.sh
```

---

## 二、离线安装（目标板无网络）

### 前提

目标板必须与本机**系统镜像相同**：Ubuntu 22.04 (aarch64) + ROS 2 Humble。
`debs/` 里只包含本机安装 cartographer 时缺少的依赖包（其余系统库/ROS 基础包镜像中已自带）。

### 步骤

1. 把整个 `cartographer_install` 文件夹拷贝到目标板（U 盘、scp 均可）：

   ```bash
   # 在本机打包（在 src 目录下执行）
   tar czf cartographer_install.tar.gz cartographer_install/

   # 传到目标板
   scp cartographer_install.tar.gz sunrise@<目标板IP>:~/
   ```

2. 在目标板解压并安装：

   ```bash
   tar xzf ~/cartographer_install.tar.gz
   cd cartographer_install
   sudo bash install_offline.sh
   ```

### 方式 A：dpkg 直接安装（推荐，最简单）

```bash
cd cartographer_install/debs
sudo dpkg -i *.deb
```

### 方式 B：配置本地 apt 源（可用 apt 管理、方便卸载）

```bash
cd cartographer_install
echo "deb [trusted=yes] file:$(pwd)/debs ./" | sudo tee /etc/apt/sources.list.d/cartographer-offline.list
sudo apt update   # 若 ROS 官方源报密钥过期错误可忽略，不影响本地源
sudo apt install -y ros-humble-cartographer-ros
```

> `[trusted=yes]` 表示本地源不做签名校验，适合离线包分发。
> 卸载时记得同时删除 `/etc/apt/sources.list.d/cartographer-offline.list`。
> 若板子完全离线、且系统中仍保留 ROS 远程源的包索引，apt 可能优先尝试从远程下载；遇到这种情况直接改用方式 A（dpkg）即可。

---

## 三、验证安装

```bash
source /opt/ros/humble/setup.bash
ros2 pkg executables cartographer_ros
```

期望输出 7 个可执行文件：

```
cartographer_ros cartographer_assets_writer
cartographer_ros cartographer_node
cartographer_ros cartographer_occupancy_grid_node
cartographer_ros cartographer_offline_node
cartographer_ros cartographer_pbstream_map_publisher
cartographer_ros cartographer_pbstream_to_ros_map
cartographer_ros cartographer_rosbag_validate
```

再确认版本与包状态：

```bash
dpkg -l | grep cartographer
```

### 可选：跑官方 demo（需要联网下载示例 bag）

```bash
wget -P ~/Downloads https://storage.googleapis.com/cartographer-public-data/bags/backpack_2d/cartographer_paper_deutsches_museum.bag
source /opt/ros/humble/setup.bash
ros2 launch cartographer_ros demo_backpack_2d.launch.py \
  bag_filename:=$HOME/Downloads/cartographer_paper_deutsches_museum.bag
```

启动后 RViz 中可以看到建图效果。

---

## 四、拷贝/烧录到其他相同板子

1. 本目录（`cartographer_install/`）可以直接随工作空间一起烧录/拷贝到其他板子；
2. 目标板启动后执行：

   ```bash
   cd <工作空间>/src/cartographer_install
   sudo bash install_offline.sh
   ```

3. 也可以不用脚本，直接：

   ```bash
   cd <工作空间>/src/cartographer_install/debs && sudo dpkg -i *.deb
   ```

**注意：**

- 离线包是 **arm64** 架构，只适用于 aarch64 板子（如 RDK X5/X3、树莓派 4/5 的 64 位系统）；
- 目标板需为 **Ubuntu 22.04 + ROS 2 Humble** 的相同镜像。若镜像不同（例如缺少某些 ROS 基础包），
  请让目标板联网后按"在线安装"操作，或在那块板子上执行
  `sudo apt-get install -y ros-humble-cartographer-ros`（会自动补齐缺失依赖）。

---

## 五、常见问题

| 现象 | 原因 / 解决 |
|---|---|
| `EXPKEYSIG F42ED6FBAB17C654` | ROS 密钥过期，按"在线安装第 1 步"刷新密钥后 `sudo apt update` |
| `The following signatures were invalid` / `not signed` | 同上，刷新密钥 |
| `dpkg: dependency problems` | 目标板与打包机镜像不一致，缺少依赖。联网执行 `sudo apt-get install -f -y`，或在本机重新收集依赖包 |
| `ros2: command not found` | 未 source 环境：`source /opt/ros/humble/setup.bash` |
| `Package 'ros-humble-cartographer-ros' has no installation candidate` | ROS 2 源未配置或密钥过期，检查 `ros2.list` 与密钥 |
| dpkg 报 `package architecture (arm64) does not match system (amd64)` | 板子是 x86 平台，本离线包不适用，请在同一架构机器上重新下载 |

卸载：

```bash
sudo apt remove -y ros-humble-cartographer-ros ros-humble-cartographer-ros-msgs ros-humble-cartographer
sudo apt autoremove -y
```

---

## 六、离线包清单（arm64）

| 文件 | 版本 |
|---|---|
| ros-humble-cartographer_2.0.9004-1jammy.20261028.003607_arm64.deb | 2.0.9004-1jammy.20261028.003607 |
| ros-humble-cartographer-ros_2.0.9002-1jammy.20261106.194934_arm64.deb | 2.0.9002-1jammy.20261106.194934 |
| ros-humble-cartographer-ros-msgs_2.0.9002-1jammy.20261106.140708_arm64.deb | 2.0.9002-1jammy.20261106.140708 |
| ros-humble-pcl-msgs_1.0.0-7jammy.20261106.143555_arm64.deb | 1.0.0-7jammy.20261106.143555 |
| ros-humble-pcl-conversions_2.4.5-2jammy.20261106.185148_arm64.deb | 2.4.5-2jammy.20261106.185148 |
| libabsl20210324_0~20210324.2-2ubuntu0.3_arm64.deb | 0~20210324.2-2ubuntu0.3 |
| libabsl-dev_0~20210324.2-2ubuntu0.3_arm64.deb | 0~20210324.2-2ubuntu0.3 |
| libprotobuf23_3.12.4-1ubuntu7.22.04.6_arm64.deb | 3.12.4-1ubuntu7.22.04.6 |
| libprotobuf-dev_3.12.4-1ubuntu7.22.04.6_arm64.deb | 3.12.4-1ubuntu7.22.04.6 |
| libprotobuf-lite23_3.12.4-1ubuntu7.22.04.6_arm64.deb | 3.12.4-1ubuntu7.22.04.6 |
| libprotoc23_3.12.4-1ubuntu7.22.04.6_arm64.deb | 3.12.4-1ubuntu7.22.04.6 |
| libprotoc-dev_3.12.4-1ubuntu7.22.04.6_arm64.deb | 3.12.4-1ubuntu7.22.04.6 |
| protobuf-compiler_3.12.4-1ubuntu7.22.04.6_arm64.deb | 3.12.4-1ubuntu7.22.04.6 |

> 打包环境：RDK X5 (aarch64)，Ubuntu 22.04.5 LTS，ROS 2 Humble。
# cartographer_install
