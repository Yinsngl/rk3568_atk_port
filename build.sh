#!/bin/bash
# 在 OH 6.1 LTS 源码树上对 rk3568_atk 启动全量编译。
# 用法: ./build.sh <OHOS_ROOT> [--jobs N] [--no-apply] [--skip-hb-set]
#   --jobs N       并行任务数（默认按 OH 构建系统自适应）
#   --no-apply     跳过 apply（增量已应用过时加快速度）
#   --skip-hb-set  跳过 hb set（ohos_config.json 已正确时）
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

# ---------- 解析参数 ----------
OHOS_ROOT="${1:-${OHOS_ROOT:-}}"
[ -z "$OHOS_ROOT" ] && { echo "ERROR: 用法: $0 <OHOS_ROOT> [--jobs N] [--no-apply] [--skip-hb-set]" >&2; exit 1; }
OHOS_ROOT="$(cd "$OHOS_ROOT" 2>/dev/null && pwd || { echo "ERROR: 目录不存在: $OHOS_ROOT" >&2; exit 1; })"
shift || true
JOBS=""
DO_APPLY=1
DO_HB_SET=1
while [ $# -gt 0 ]; do
  case "$1" in
    --jobs) JOBS="$2"; shift 2 ;;
    --no-apply) DO_APPLY=0; shift ;;
    --skip-hb-set) DO_HB_SET=0; shift ;;
    *) echo "WARN: 未知参数 $1" >&2; shift ;;
  esac
done

PRODUCT="rk3568_atk"

# ---------- 1. 应用增量 ----------
if [ "$DO_APPLY" -eq 1 ]; then
  "$REPO_DIR/apply.sh" "$OHOS_ROOT"
fi

# ---------- 2. 前置依赖自检 ----------
echo "==> 检查主机工具链 ..."
MISSING=""
for t in autoconf automake libtoolize flex bison bc patch; do
  command -v "$t" >/dev/null 2>&1 || MISSING="$MISSING $t"
done
if [ -n "$MISSING" ]; then
  echo "ERROR: 缺少主机工具:$MISSING" >&2
  echo "       请先安装: sudo apt install -y autoconf automake libtool flex bison bc build-essential" >&2
  exit 1
fi
command -v python >/dev/null 2>&1 || {
  PY="$(command -v python3)"
  echo "==> 创建 python -> $PY 软链（libnl configure 需要 python 命令）"
  ln -sf "$PY" /usr/local/bin/python 2>/dev/null || true
}

# ---------- 3. 环境 ----------
export PATH="$OHOS_ROOT/prebuilts/build-tools/linux-x86/bin:$OHOS_ROOT/prebuilts/clang/ohos/linux-x86_64/llvm/bin:$PATH"
export LC_ALL=C.UTF-8

# ---------- 4. hb set（重建 ohos_config.json，消除残留宿主机路径）----------
if [ "$DO_HB_SET" -eq 1 ]; then
  echo "==> hb set -p $PRODUCT@alientek"
  rm -f "$OHOS_ROOT/out/ohos_config.json"
  (cd "$OHOS_ROOT" && python3 build/hb/main.py set -p "$PRODUCT@alientek")
fi

# ---------- 5. 全量编译 ----------
BUILD_ARGS=(--product-name "$PRODUCT" --target-cpu arm --ccache)
if [ -n "$JOBS" ]; then
  BUILD_ARGS+=(--jobs "$JOBS")
fi
echo "==> 启动全量编译: ./build.sh ${BUILD_ARGS[*]}"
cd "$OHOS_ROOT"
./build.sh "${BUILD_ARGS[@]}"

echo "==> 全量编译结束。镜像输出目录: $OHOS_ROOT/out/$PRODUCT/packages/phone/images"
