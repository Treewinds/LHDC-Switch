# LHDC Switch

在 Windows 上，通过电脑内置蓝牙播放 **LHDC v5**。支持固定与自适应码率、实时链路监控、耳机音量调节和 Windows 蓝牙恢复。

**[下载便携版](https://github.com/lldvm/LHDC-Switch/releases/latest) · [使用说明](docs/USAGE.zh-CN.md) · [源码来源与致谢](ACKNOWLEDGEMENTS.md) · [构建说明](docs/BUILDING.zh-CN.md)**

> 支持 Intel AX201（**8087:0026**）和 MT7922（**13D3:3585**）。MT7922 已搭配 REDMI Buds 8 Pro 验证 LHDC v5 播放。接管期间，同一控制器上的其他蓝牙设备会断开。[MT7922 使用与构建说明](docs/MT7922.md)
>
> **随附 BTstack 的播放引擎限个人、非商业使用及再分发。** 本项目自编控制器源码为 MIT；上游引擎、编码库、固件和外部驱动各自遵循其许可证，不能把整个发行包理解为 MIT。见 [许可证说明](THIRD_PARTY_NOTICES.md)。

**2.4.6** 调整 MT7922 控制器的音频包等待时间，并增加无线传输失败诊断。[更新记录](docs/CHANGELOG.md)

MT7922 的 AOSP Rust 核心为本机实验构建，需显式设置 `LHDC_MT7922_AOSP=1` 才会使用。

## 功能

- 按需接管蓝牙，断开 / 退出时恢复原 Windows 蓝牙驱动及默认播放设备。
- 显示协商编码、采样率、发送速率、积压和本机丢弃计数。Intel 路径另外显示编码器实时目标。
- Intel 路径使用 AOSP Rust 编码器，提供 400 / 500 / 700 / 750 / 800 / 900 / 1000 kbps 固定目标和自动上限。
- MT7922 路径使用 BlueCaster 3.0.6，提供自适应模式和 400 / 500 / 900 / 1000 kbps 固定目标。
- AVRCP 音量调节与确认回包；关闭窗口驻留托盘，退出时恢复蓝牙。
- 通过 VB-CABLE 隔离系统声音，避免扬声器和耳机同时出声。
- Enco Free4 / 丹拿版实验性功能面板：高清音频、空间音频、降噪等；需先恢复 Windows 蓝牙。

## 快速开始

1. 将 `LHDC-Switch-v2.4.6-win-x64.zip` 完整解压到可写目录。需要 Windows x64、.NET Framework 4.8。
2. 需要“只在耳机播放”时，先安装 [VB-Audio 官方 VB-CABLE](https://vb-audio.com/Cable/)，按官方提示重启。发行包保留原始完整安装包及说明；安装由其官方独立安装器手动完成。
3. 双击 `配置设备.cmd`，填写你自己的耳机蓝牙地址；脚本只查询设备并写本地设置，不切换驱动。详见 [获取蓝牙地址](docs/USAGE.zh-CN.md#配置目标设备)。
4. 打开 `LHDC-Switch.exe`。首次连接时将耳机置于配对模式并临时断开手机连接。先用 **48 kHz、固定 400 kbps**，点击“连接 LHDC”并接受驱动切换的 UAC 提示。
5. 不需要播放时点击“断开并恢复蓝牙”；完全退出使用托盘菜单“退出并恢复蓝牙”。异常恢复可运行 `恢复蓝牙.cmd`。

程序会在首次切换前导出原驱动并记录恢复信息。突然断电、系统崩溃或恢复进程被强制结束时不能保证立即恢复，请保留整个目录及 `data/` 记录。详见 [恢复方法](docs/USAGE.zh-CN.md#停止与恢复)。

## 实现与来源

```mermaid
flowchart LR
    A[Windows 应用 / VB-CABLE] --> B[WASAPI 采集]
    B --> C[LHDC v5 编码]
    C --> D[RTP 媒体时钟 / 发送队列]
    D --> E[BTstack / WinUSB]
    E --> F[蓝牙控制器 / LHDC 耳机]
```

播放时由用户态引擎临时接管 Windows 的蓝牙控制器。Intel 引擎基于 A2DP Windows Bridge 2.0.1，编码器采用 DBeidachazi/liblhdcv5 收录的 AOSP Rust 源码。MT7922 使用 BlueCaster 3.0.6 的固件加载器和编码器。[源码来源](SOURCE.md) · [致谢](ACKNOWLEDGEMENTS.md)

## 已知限制与验证

验证覆盖 Intel AX201（8087:0026）和 MT7922（13D3:3585）。已实测的耳机组合分别为 OPPO Enco Free4 丹拿版和 REDMI Buds 8 Pro。播放稳定性和可持续码率受无线环境、距离、控制器吞吐与耳机缓冲影响。

“本机丢弃 0”不等于无线链路没有重传或耳机没有卡顿；“发送速率”含协议开销，不等于纯编码码率。44.1 kHz 的部分原生档位实际为 480 / 960 kbps，最终以协商值和界面为准。功能面板的协议支持也不代表所有耳机固件均已实测。

## 源码与构建

```powershell
git clone --recurse-submodules https://github.com/lldvm/LHDC-Switch.git
cd LHDC-Switch
powershell -ExecutionPolicy Bypass -File .\build-public.ps1
```

依赖 Windows x64、Rust MSVC 工具链（最低 1.90）、Visual Studio C++ Build Tools、Windows SDK 和 .NET Framework 编译器。不需要 Node、Tauri 前端或 Linux 虚拟机来构建本控制台。见 [完整构建与重新链接](docs/BUILDING.zh-CN.md)。

English. Windows LHDC v5 sender for Intel AX201 `8087:0026` and MediaTek MT7922 `13D3:3585`. The bundled BTstack-based engines are for personal, non-commercial use. See the source attribution and third-party notices before redistribution.
