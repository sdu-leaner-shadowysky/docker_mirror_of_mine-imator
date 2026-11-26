#!/bin/bash
# CLI 静帧渲染(visual-render manifest) - 无头, 可选 GPU
# 用法: bash scripts/run_still_render.sh <项目.miproject> <输出目录> [--gpu]
#   --gpu: 走 VirtualGL(vglrun -d egl); 默认 CPU llvmpipe
# 说明: 输出 <输出目录>/render_1.png + visual-results.json
set -e
APP=/usr/local/bin/Mine-imator/Mine-imator
PROJ="$(readlink -f "$1")"
OUT="$(readlink -f "$2")"
GPU="${3:-}"
DISP=:97

mkdir -p "$OUT"
MANI=$(mktemp /tmp/mi-manifest-XXXX.json)
python3 - "$PROJ" <<'PY' > "$MANI"
import json, sys
print(json.dumps({"renders": [{"scene": sys.argv[1]}]}, ensure_ascii=False))
PY
cat "$MANI"

LAUNCH="$APP"
if [ "$GPU" = "--gpu" ]; then LAUNCH="vglrun -d egl $APP"; fi
SELF_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"

setsid Xvfb "$DISP" -screen 0 1600x1000x24 -nolisten tcp </dev/null >/tmp/xvfb_still.log 2>&1 &
XPID=$!
sleep 2

# 无 WM 也能渲染静帧, 但弹窗(如世界导入错误)会阻塞 → 后台清扫
DISPLAY=$DISP MAIN_TITLE="Mine-imator" bash "$SELF_DIR/sweep_dialogs.sh" >/dev/null 2>&1 &
SPID=$!

DISPLAY=$DISP timeout 600 $LAUNCH --visual-render "$MANI" --visual-output "$OUT" >/tmp/mi_still.log 2>&1 || true

kill $SPID $XPID 2>/dev/null || true
echo "=== 产物:"
ls -la "$OUT"
echo "=== results:"
head -c 600 "$OUT/visual-results.json" 2>/dev/null; echo