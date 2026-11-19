#!/bin/bash
# 校验 rk3568_atk 增量是否已完整应用到 OH 基线树。
# 用法: ./verify.sh <OHOS_ROOT>
set -euo pipefail
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
OHOS_ROOT="${1:-${OHOS_ROOT:-}}"
[ -z "$OHOS_ROOT" ] && { echo "ERROR: 用法: $0 <OHOS_ROOT>" >&2; exit 1; }
OHOS_ROOT="$(cd "$OHOS_ROOT" 2>/dev/null && pwd || { echo "ERROR: 目录不存在: $OHOS_ROOT" >&2; exit 1; })"

FAIL=0
check_file() {
  if [ -e "$OHOS_ROOT/$1" ]; then echo "  OK   $1"; else echo "  MISS $1"; FAIL=1; fi
}
check_dir() { check_file "$1"; }
check_patch_applied() {
  local subrepo="$1" patch="$2"
  if (cd "$OHOS_ROOT/$subrepo" && git apply --reverse --check "$patch" >/dev/null 2>&1); then
    echo "  OK   patch: $(basename "$patch")"
  else
    echo "  MISS patch: $(basename "$patch") ($subrepo)"; FAIL=1
  fi
}

echo "==> 校验新增目录/文件:"
check_dir  device/board/alientek/rk3568_atk
check_file device/board/alientek/rk3568_atk/loader/MiniLoaderAll.bin
check_file device/board/alientek/rk3568_atk/loader/uboot.img
check_dir  vendor/alientek/rk3568_atk
check_file vendor/alientek/rk3568_atk/config.json
check_dir  kernel/linux/config/linux-6.6/rk3568_atk
for f in rk3568-alientek.dtsi rk3568-alientek-hdmi.dts rk3568-alientek-edp.dts rk3568-alientek-mipi800x1280-hdmi.dts; do
  check_file "kernel/linux/linux-6.6/arch/arm64/boot/dts/rockchip/$f"
done
check_dir kernel/linux/linux-6.6/drivers/net/wireless/realtek/rtl8733bu

echo "==> 校验基线补丁:"
P="$REPO_DIR/patches"
check_patch_applied "build"                    "$P/001-build-alientek-whitelist.patch"
check_patch_applied "third_party/libjpeg-turbo" "$P/002-libjpeg-turbo-visibility.patch"
check_patch_applied "kernel/linux/linux-6.6"   "$P/003-kernel-dts-and-realtek-kconfig.patch"
check_patch_applied "build"                    "$P/004-contacts-data-stamp-fix.patch"

echo "==> 校验 loader 已换 ATK 版（非 HiHope 445K）:"
SZ=$(stat -c%s "$OHOS_ROOT/device/board/alientek/rk3568_atk/loader/MiniLoaderAll.bin" 2>/dev/null || echo 0)
if [ "$SZ" -gt 450000 ]; then echo "  OK   MiniLoaderAll.bin = $SZ bytes"; else echo "  WARN MiniLoaderAll.bin = $SZ bytes（疑似 HiHope 445K 版）"; FAIL=1; fi

if [ "$FAIL" -eq 0 ]; then
  echo "==> 校验通过：增量完整。"
else
  echo "==> 校验未通过，请重新运行: $REPO_DIR/apply.sh $OHOS_ROOT" >&2
  exit 1
fi
