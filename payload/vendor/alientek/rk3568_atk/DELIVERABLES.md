# rk3568_atk (Alientek RK3568) 移植适配交付清单

> OpenHarmony 6.1 LTS · 标准系统 (standard) · 参考 hihope rk3568 / dayu210(rk3588) 复制改造
> 文档日期：2026-10-01
> 状态：**配置与构建图校验通过（LOAD + GN 全量解析 + 单目标构建均成功）**

---

## 1. 概述

`rk3568_atk` 是 Alientek RK3568 开发板的 OH 6.1 适配工程，从 `device/board/hihope/rk3568`
与 `vendor/hihope/rk3568` 复制改造而来。板级代码位于 `device/board/alientek/rk3568_atk`，
产品配置位于 `vendor/alientek/rk3568_atk`，SoC 共享代码复用 `device/soc/rockchip/rk3568`。

### 1.1 自动生成的子系统（关键概念）

OH 构建系统（preloader）会根据 `config.json` 的 `board` 字段**自动生成**设备子系统：

- `_get_device_specific_subsystem()` → 子系统名 `device_${board}` = **`device_rk3568_atk`**，path = `device_build_path`
- `_get_product_specific_subsystem()` → 子系统名 `product_${product}` = **`product_rk3568_atk`**

同时 RK3568 的 SoC BUILD.gn（32 处）全部写死 `part_name = "rockchip_products"`，
因此 **`rockchip_products` part 必须被显式声明**，否则 SoC 目标无处归属。

### 1.2 三级 part 归属（已固化结论）

| part 名 | 声明位置 | 子系统 | 作用 |
|---|---|---|---|
| `device_rk3568_atk` | `device/board/alientek/rk3568_atk/ohos.build` | `device_rk3568_atk` | 板级模块（rk3568_group 等） |
| `rockchip_products` | `device/board/alientek/rk3568_atk/ohos.build` | `device_rk3568_atk` | 兜住 SoC 共享代码（`part_name="rockchip_products"`） |
| `product_rk3568_atk` | `vendor/alientek/rk3568_atk/ohos.build` | `product_rk3568_atk` | 产品级配置（etc/audio/hdf 等） |

> 与 dayu210(rk3588) 的区别：rk3588 SoC 用 `part_name="device_rk3588"`，故 dayu210 仅需
> `device_rk3588` 一个 part；rk3568 因 SoC 用 `rockchip_products`，必须**额外声明**该 part。

---

## 2. 目录交付物清单

### 2.1 `device/board/alientek/rk3568_atk/`（104 文件）

关键文件：

- `ohos.build` — **核心配置**：`subsystem: device_rk3568_atk`，声明 `device_rk3568_atk` + `rockchip_products` 两个 part
- `BUILD.gn` — `rk3568_group` 聚合：cfg / distributedhardware / kernel / updater / SoC hardware_group
- `config.gni`、`device.gni` — 板级构建变量
- `kernel/BUILD.gn` — 内核构建脚本（已修正 hihope→alientek 路径）；`build_kernel.sh` 等
- `cfg/` — `fstab.rk3568_atk`、`init.rk3568_atk.cfg`、`init.rk3568_atk.usb.cfg`
- `bootanimation/` — 开机动画资源 + BUILD.gn
- `camera/vdi_impl/v4l2/` — 摄像头 VDI 实现（pipeline_core / device_manager / demo / driver_adapter）
- `audio_alsa/`、`audio_drivers/` — 音频驱动（rk809/rk817 codec、dai、dsp、headset_monitor、soc）
- `wifi/bcmdhd_wifi6/` — WiFi HDF 适配
- `updater/`、`distributedhardware/`、`loader/`（MiniLoader、uboot、parameter 等烧录素材）

### 2.2 `vendor/alientek/rk3568_atk/`（约 70 文件 + hdf_config 80 文件）

关键文件：

- `config.json` — 产品配置，**双子系统块** `rockchip_products` + `device_rk3568_atk`
- `ohos.build` — `subsystem: product_rk3568_atk`，module_list 含 etc/audio/codec/hdf/window 等
- `etc/BUILD.gn` — `product_etc_conf` 目标（param 等配置拷贝）
- `etc/param/` — `hardware_rk3568.para`、`product_rk3568_atk.para`
- `bluetooth/` — `libbt_vendor` + `BCM4362A2.hcd`（board ohos.build 引用）
- `hals/audio/` — alsa/audio 适配 JSON 与 policy 配置
- `image_conf/`、`preinstall-config/`、`resourceschedule/`、`security_config/`、`updater_config/`、`window_config/`
- `hdf_config/`（80 文件）— HDF 设备配置（.hcs）

### 2.3 内核（复用，非本工程新增）

- 内核 DTS/defconfig **复用** `device/soc/rockchip/rk3568` 与 hihope 的 rk3568 共享配置；
  板级 `rk3568_atk` 未单独新建 DTS（沿用 rk3568 共用 dtsi）。

---

## 3. 关键修复记录（配置陷阱）

| # | 问题 | 根因 | 修复 |
|---|---|---|---|
| 1 | `find component rockchip_products failed` | board 误设为 `device_rk3568_atk`，丢失 `rockchip_products` part（SoC 代码无处归属） | board `ohos.build` 保留 `rockchip_products` part |
| 2 | `find component device_rk3568_atk failed` | preloader 自动生成空 part `device_rk3568_atk`，但 `part_subsystem.json` 无该 key | board `ohos.build` 改 `subsystem: device_rk3568_atk` 并**显式声明** `device_rk3568_atk` part |
| 3 | 单删 `device_rk3568_atk` 块仍报同名错 | 自动空 part 始终在 `parts.json`，与 config.json 无关 | 采用 dayu210 规范：board 同时声明 `device_rk3568_atk` + `rockchip_products` 双 part |
| 4 | `subsystem name config incorrect` 警告 | board ohos.build 的 subsystem 与自动设备子系统名不符 | board `subsystem` 字段改为 `device_rk3568_atk`（消除警告） |
| 5 | `kernel/BUILD.gn` 引用 hihope 路径 | 复制残留 | `//device/board/hihope/$device_name` → `//device/board/alientek/$device_name` |
| 6 | vendor `ohos.build` 残留 `product_hihope` | 复制残留 | 全目录 sed 改为 `product_rk3568_atk` |

### 3.1 最终正确配置（已验证）

`device/board/alientek/rk3568_atk/ohos.build`：
```json
{
  "subsystem": "device_rk3568_atk",
  "parts": {
    "device_rk3568_atk": { "module_list": [ rk3568_group, libbt_vendor, BCM4362A2.hcd, camera_board_vdi_impl ], "test_list": [...], "inner_kits": [] },
    "rockchip_products": { "module_list": [ "//device/soc/rockchip/rk3568/hardware:hardware_group" ], "inner_kits": [] }
  }
}
```

`vendor/alientek/rk3568_atk/config.json`：`subsystems` 中同时含
`{ "subsystem": "rockchip_products", "components": [{"component":"rockchip_products"}] }` 与
`{ "subsystem": "device_rk3568_atk", "components": [{"component":"device_rk3568_atk"}] }`。

---

## 4. 校验结果

| 阶段 | 命令 | 结果 |
|---|---|---|
| LOAD（子系统/组件一致性） | `hb build -T ...` 加载阶段 | **PASS**（无 `find component` / `subsystem name error`） |
| GN 全量解析 | `gn gen` | **PASS**（`out/rk3568_atk/build.ninja` 56MB，无错误） |
| 单目标构建 | `hb build -T vendor/alientek/rk3568_atk/etc:product_etc_conf` | **PASS（EXIT=0）** |

> 注：早期 `-T //vendor/...` 报 `unknown target` 仅为 `//` 前缀标签格式问题，ninja 实际目标
> `vendor/alientek/rk3568_atk/etc:product_etc_conf` 已存在于 build.ninja。

---

## 5. 已知限制（非本工程缺陷）

1. **全量标准系统构建**受限于环境（3GB RAM / 35GB 磁盘）及上游 `contacts_data` 的 ninja 冲突，
   未做全量编译——按既定决策"不再动编译阻塞"，仅验证配置与构建图正确性。
2. **内核 DTS** 【2026-10-09 更正】已落地：正点原子 6.1 SDK 的 `rk3568-alientek.dtsi` 及
   hdmi/edp/mipi800x1280 三个入口 dts 已位于 `kernel/linux/linux-6.6/arch/arm64/boot/dts/rockchip/`
   并在 Makefile 注册。本条此前"未新建板级 DTS"的表述过时；实测记录见
   `atk-rk3568-port/移植方案.md` §7bis/§8（6.6 基线 dtb/Image/RTL8733BU .ko 均编译通过）。
   如需其余显示变体（lvds/panfrost 等），材料在 `atk-rk3568-port/linux6.1/dts/`，补注册即可。
3. **WiFi 收尾（2026-10-09 完成）**：`arch/arm64_defconfig` 关闭 `CONFIG_AP6XXX_WIFI6`
   （bcmdhd 源码与 Kconfig 来自共享的 `rk3568_patch/kernel.patch`，板级只关开关；
   base_defconfig 与 product defconfig 均不含该符号，合并顺序下本修改生效）；
   `hdf_config/khdf/hdf.hcs` 移除 `wlan_chip_ap6275s.hcs` include。RTL8733BU（USB，非 HDF）
   已就位：内核树 `drivers/net/wireless/realtek/rtl8733bu/` + realtek Kconfig/Makefile 挂接 +
   `CONFIG_RTL8733BU=m`（product defconfig）+ config.json `wifi_feature_non_hdf_driver=true`。
   板级 `wifi/` 目录（bcmdhd_wifi6 + AP6XXX_WIFI6_HDF Kconfig）为 HiHope 残留，未被任何
   defconfig 使能，保留作参考未删。SoC 层 `hardware/wifi:ap6xxx` 固件 blob 仍会安装
   （共享 SoC 代码未动，对本板无害，仅多装几个文件）。
4. 烧录素材（`loader/` 下 MiniLoader、uboot、parameter）为 hihope 同源拷贝，需按 atk 硬件核对；
   正点原子对应版本需从其发布资料或 Rockchip rkbin 获取（原始 SDK 包已删，材料再提取方法见
   `atk-rk3568-port/移植方案.md` §7）。
5. `cfg/fstab.rk3568_atk` 分区名沿用 OH 标准（system/vendor 等按 by-name 挂载），烧录时须与
   parameter.txt 分区表一致；正点原子 eMMC 实际布局待真机核对。
6. `contacts_data` ninja 重复 stamp 冲突（OH 6.1 LTS 上游问题，HiHope 官方板同样触发）未修复，
   `ohos_app` 模板在 build/templates 下未定位到；待资源机按两条路线处理：
   A) 定位上游模板/组件中重复 stamp 声明并 patch；B) 产品层 config.json 调整 inherit/应用集
   去掉 contacts_data（需评估图形/桌面依赖）。

---

## 6. 交付物自检清单

- [x] `device/board/alientek/rk3568_atk/ohos.build`（双 part：device_rk3568_atk + rockchip_products）
- [x] `vendor/alientek/rk3568_atk/config.json`（双块：rockchip_products + device_rk3568_atk）
- [x] `vendor/alientek/rk3568_atk/ohos.build`（subsystem: product_rk3568_atk）
- [x] `device/board/alientek/rk3568_atk/BUILD.gn`（rk3568_group，alientek 路径已修正）
- [x] `device/board/alientek/rk3568_atk/kernel/BUILD.gn`（hihope→alientek 路径修正）
- [x] `device/board/alientek/rk3568_atk/cfg/`（fstab / init / usb 三件套）
- [x] 板级驱动：audio / camera / wifi / bootanimation / updater / distributedhardware
- [x] `vendor/.../hdf_config/`（80 个 .hcs 设备配置）
- [x] 内核 WiFi 切换（2026-10-09）：RTL8733BU 驱动入树 + realtek Kconfig/Makefile 挂接 +
      CONFIG_RTL8733BU=m；arch defconfig 关闭 AP6XXX_WIFI6（bcmdhd）；hdf.hcs 移除
      wlan_chip_ap6275s.hcs
- [x] LOAD + GN 解析 + 单目标构建 三项校验通过
