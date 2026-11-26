#!/bin/bash
# 验证 GPU 无头 GL 链路(VirtualGL + EGL/GBM)
# 用法: bash scripts/gpu_check.sh [DISPLAY]  默认 :98
DISP="${1:-:98}"
export DISPLAY="$DISP"

echo "=== EGL/GBM 平台(不需要 X):"
eglinfo -B 2>/dev/null | grep -iE "renderer" | head -3

echo "=== X11 + VirtualGL(需要 Xvfb 已在 $DISP 运行):"
if ! pgrep -x Xvfb >/dev/null; then
  echo "(启动临时 Xvfb $DISP)"
  setsid Xvfb "$DISP" -screen 0 1600x1000x24 -nolisten tcp </dev/null >/tmp/xvfb_gpucheck.log 2>&1 &
  sleep 2
fi
vglrun -d egl glxinfo -B 2>&1 | grep -iE "renderer|vendor" | head -4

echo
echo "判定: 出现 'AMD Radeon ... (radeonsi' 或 NVIDIA 字样 = GPU 直通成功;"
echo "      出现 'llvmpipe' = 仍走 CPU 软件渲染(检查 vglrun -d egl / /dev/dri 权限)"