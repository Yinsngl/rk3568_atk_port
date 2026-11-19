# 正点原子 ATK-DLRK3568 — Bootloader 说明（**待替换**）

> ⚠ **当前目录里的二进制来自 HiHope（DAYU200 系）开发板，不能直接用于正点原子板！**
> 烧录前必须替换为正点原子 ATK-DLRK3568 对应的版本，否则大概率无法启动
> （DDR 初始化、存储控制器、分区表可能与正点原子板不一致）。

## 必须替换的文件

| 文件 | 说明 | 来源 |
|---|---|---|
| `MiniLoaderAll.bin` | Rockchip 一级 loader（含 DDR 初始化） | 正点原子官方资料；或 Rockchip 官方 `rkbin`（`github.com/rockchip-linux/rkbin`）对应 rk3568 版本 |
| `uboot.img` | U-Boot | 正点原子发布资料；或由 Rockchip u-boot 源码针对 ATK-DLRK3568 编译 |
| `parameter.txt` / `parameter_ab.txt` | 分区表 | 按正点原子板实际 eMMC 容量与分区规划核对 |
| `config.cfg` / `config_ab.cfg` | 烧录配置 | 通常可沿用，按实际分区核对 |

## 替换步骤

1. 从正点原子官网 <http://www.openedv.com/docs/index.html> 或资料网盘获取
   ATK-DLRK3568 的 loader/boot 镜像（其 Linux SDK 内通常带有
   `MiniLoaderAll.bin`、 `uboot.img` 与 `parameter.txt`）。
2. 覆盖本目录下的同名文件。
3. 核对 `parameter.txt` 中的分区名与 `cfg/fstab.rk3568_atk` 一致
   （system / vendor / userdata / misc / sys-prod / chip-prod / chip_ckm 等）。
4. 用 Rockchip 烧录工具（RKDevTool / upgrade_tool）进入 MaskROM 或 loader 模式烧录。

## 校验

- 串口（1500000 8N1）应能看到 U-Boot 启动日志，并识别到板型为 ATK-DLRK3568
- 若卡在 DDR 初始化，说明 `MiniLoaderAll.bin` 与板子不匹配
