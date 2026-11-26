#!/bin/bash
# 远程无头渲染 - 离线安装(Mine-imator deb 已在 pkgs/ 里)
# 用法: 把整个 remote-render-kit 上传到服务器后
#   bash scripts/install_offline.sh [--gpu]
# --gpu: 额外安装 VirtualGL(用于 GPU 加速, 需 pkgs/virtualgl_*.deb)
set -e
KIT="$(cd "$(dirname "$0")/.." && pwd)"
PKGS="$KIT/pkgs"

echo "=== 1) 安装全部离线包(dpkg 会自动排序依赖)"
dpkg -i "$PKGS"/*.deb 2>&1 | tail -5 || true
dpkg --configure -a 2>&1 | tail -2 || true

# 若仍有缺依赖: 只报告(离线环境无法自动补)
echo "=== 2) 检查 Mine-imator 安装状态"
if dpkg -l mine-imator-vexel-build 2>/dev/null | grep -q ' ii '; then
  echo "OK: mine-imator-vexel-build 已配置"
else
  echo "!! mine-imator 未完成配置, 缺依赖清单如下:"
  dpkg -l mine-imator-vexel-build 2>/dev/null | tail -1
  echo "(把上面 apt 的 depends 报错对照 pkgs/ 是否有对应 deb)"
fi

echo "=== 3) 组件自检"
for c in Xvfb openbox xdotool ffmpeg glxinfo eglinfo strace; do
  command -v $c >/dev/null && echo "  ok: $c" || echo "  MISSING: $c"
done

if [ "${1:-}" = "--gpu" ]; then
  echo "=== 4) 检查 VirtualGL"
  if command -v vglrun >/dev/null; then
    echo "ok: vglrun (提示: dpkg 安装时的 postinst 报错通常无害, 若 vglrun 可用即正常)"
  else
    echo "!! vglrun 缺失: 请确认 pkgs/virtualgl_*.deb 已安装"
  fi
fi

echo "=== 完成. 下一步: bash scripts/gpu_check.sh (如用 GPU) 或 scripts/run_still_render.sh"