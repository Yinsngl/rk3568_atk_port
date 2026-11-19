#!/bin/bash
# 把 rk3568_atk 移植增量应用到一个干净的 OpenHarmony 6.1 LTS 基线源码树。
# 用法: ./apply.sh <OHOS_ROOT>
#   OHOS_ROOT  已经 repo sync 好的 OH 6.1 LTS 根目录（包含 build/hb/main.py）。
# 可重复执行：已存在的增量会被覆盖，补丁重复应用会自动跳过。
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
OHOS_ROOT="${1:-${OHOS_ROOT:-}}"

if [ -z "$OHOS_ROOT" ]; then
  echo "ERROR: 请指定 OH 6.1 LTS 源码根目录: $0 <OHOS_ROOT>" >&2
  exit 1
fi
OHOS_ROOT="$(cd "$OHOS_ROOT" 2>/dev/null && pwd || { echo "ERROR: 目录不存在: $OHOS_ROOT" >&2; exit 1; })"

if [ ! -f "$OHOS_ROOT/build/hb/main.py" ]; then
  echo "ERROR: $OHOS_ROOT 不是 OpenHarmony 源码树（缺少 build/hb/main.py）" >&2
  exit 1
fi

echo "==> 目标源码树: $OHOS_ROOT"
echo "==> 增量来源:   $REPO_DIR/payload"

# ---------- 1. 复制新增/修改的目录与文件 ----------
copy_payload() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  cp -a "$src" "$dst"
  echo "  + ${dst#$OHOS_ROOT/}"
}

P="$REPO_DIR/payload"
copy_payload "$P/device/board/alientek/rk3568_atk" "$OHOS_ROOT/device/board/alientek/rk3568_atk"
copy_payload "$P/vendor/alientek/rk3568_atk"       "$OHOS_ROOT/vendor/alientek/rk3568_atk"
copy_payload "$P/kernel/linux/config/linux-6.6/rk3568_atk" "$OHOS_ROOT/kernel/linux/config/linux-6.6/rk3568_atk"

# DTS 四个文件（目标目录在基线中已存在）
for f in rk3568-alientek.dtsi rk3568-alientek-hdmi.dts rk3568-alientek-edp.dts rk3568-alientek-mipi800x1280-hdmi.dts; do
  copy_payload "$P/kernel/linux/linux-6.6/arch/arm64/boot/dts/rockchip/$f" \
               "$OHOS_ROOT/kernel/linux/linux-6.6/arch/arm64/boot/dts/rockchip/$f"
done

# RTL8733BU 驱动
copy_payload "$P/kernel/linux/linux-6.6/drivers/net/wireless/realtek/rtl8733bu" \
             "$OHOS_ROOT/kernel/linux/linux-6.6/drivers/net/wireless/realtek/rtl8733bu"

# ---------- 2. 应用对基线文件的补丁 ----------
# 每个补丁属于不同的 git 子仓，用 -d 指定子仓根目录。
apply_patch() {
  local subrepo="$1" patch="$2" label
  label="$(basename "$patch")"
  if (cd "$OHOS_ROOT/$subrepo" && git apply --check "$patch" >/dev/null 2>&1); then
    (cd "$OHOS_ROOT/$subrepo" && git apply "$patch")
    echo "  patch applied: $subrepo/$label"
  elif (cd "$OHOS_ROOT/$subrepo" && git apply --reverse --check "$patch" >/dev/null 2>&1); then
    echo "  patch already applied (skip): $subrepo/$label"
  else
    echo "  WARN: 补丁无法干净应用，请人工检查: $subrepo/$label" >&2
    echo "        尝试: cd $OHOS_ROOT/$subrepo && git apply --3way $patch" >&2
    return 1
  fi
}

PATCH_DIR="$REPO_DIR/patches"
apply_patch "build"                    "$PATCH_DIR/001-build-alientek-whitelist.patch"
apply_patch "third_party/libjpeg-turbo" "$PATCH_DIR/002-libjpeg-turbo-visibility.patch"
apply_patch "kernel/linux/linux-6.6"   "$PATCH_DIR/003-kernel-dts-and-realtek-kconfig.patch"
apply_patch "build"                    "$PATCH_DIR/004-contacts-data-stamp-fix.patch"

# ---------- 3. 标记 ----------
echo "$OHOS_ROOT" > "$REPO_DIR/.applied_to"
echo "==> apply 完成。现在可以运行: $REPO_DIR/build.sh $OHOS_ROOT"
