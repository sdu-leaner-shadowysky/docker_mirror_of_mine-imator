#!/bin/bash
# Mine-imator 无头"渲染动画(视频)"全自动流水线(GUI 自动化方案, 实测可用)
#
# 原理: 官方无视频 CLI → 用 Xvfb+openbox 显示 GUI, xdotool 点击
#       Render 菜单 → Render animation → Export movie → Save movie
#
# 用法:
#   bash scripts/auto_export_movie.sh <项目.miproject> <输出.mp4> [--gpu] [--fps 24]
#
# 坐标说明(默认 1600x1000 屏, 1.3.7 版实测):
#   Render 菜单 (111,33); Render animation 项 (160,86)
#   Export movie 对话框 Save: 小项目(无自定义尺寸行) = (921,775)
#                              正常项目(FHD 行在)      = (921,721)  ← 本项目
#   Save movie 对话框: 文件名框 (790,611); Save (1058,611)
#   版本/布局变化后需重新标定: 每步 import 截图核对
set -u
APP_DIR=/usr/local/bin/Mine-imator
PROJ="$(readlink -f "$1")"
OUTMP4="$(readlink -f "$2")"
shift 2
GPU=0; FPS=24
for a in "$@"; do
  case "$a" in
    --gpu) GPU=1 ;;
    --fps) shift; FPS="$1" ;;
  esac
done
DISP=:98
export DISPLAY=$DISP

echo "=== $(date +%T) 启动 Xvfb + openbox"
pkill -9 -x Mine-imator-bin 2>/dev/null; pkill -9 -x openbox 2>/dev/null; pkill -9 -x Xvfb 2>/dev/null
sleep 1; rm -f /tmp/.X98-lock
setsid Xvfb $DISP -screen 0 1600x1000x24 -nolisten tcp </dev/null >/tmp/x98.log 2>&1 &
sleep 2
setsid openbox </dev/null >/tmp/ob.log 2>&1 &
sleep 1

echo "=== 启动应用($([ $GPU = 1 ] && echo 'GPU: vglrun -d egl' || echo 'CPU: llvmpipe'))"
cd "$APP_DIR"
if [ $GPU = 1 ]; then
  setsid vglrun -d egl ./Mine-imator "$PROJ" </dev/null >/tmp/mi_gui.log 2>&1 &
else
  setsid env LIBGL_ALWAYS_SOFTWARE=1 ./Mine-imator "$PROJ" </dev/null >/tmp/mi_gui.log 2>&1 &
fi

# 等待项目加载 + 清扫弹窗(世界导入错误等)
echo "=== 等待项目加载..."
ok=0
for i in $(seq 1 60); do
  sleep 5
  if [ "$(xdotool search --name ' - Mine-imator Vexel Build' 2>/dev/null | wc -l)" -gt 0 ]; then ok=1; echo "loaded ~$((i*5))s"; break; fi
  # 清扫: 标题含 error / 恰为 Mine-imator 的小窗 → Return
  for wid in $(xdotool search --name ".+" 2>/dev/null); do
    nm=$(xdotool getwindowname "$wid" 2>/dev/null)
    case "$nm" in
      "Qt Selection Owner"*|" - Mine-imator Vexel Build"*) ;;
      *error*|"Mine-imator") echo "sweep[$nm]"; xdotool key --window "$wid" Return 2>/dev/null ;;
    esac
  done
done
[ $ok = 1 ] || { echo "FAIL: 项目未加载"; exit 1; }
sleep 2

echo "=== 打开 Render → Render animation"
xdotool mousemove 111 33; sleep 1; xdotool mousedown 1; sleep 1; xdotool mouseup 1; sleep 2
xdotool mousemove 160 86; sleep 1; xdotool mousedown 1; sleep 1; xdotool mouseup 1; sleep 3

echo "=== 设置帧率 $FPS (下拉: 961,524 → 24:(770,564) 30:(770,578) 60:(770,591))"
xdotool mousemove 961 524; sleep 1; xdotool mousedown 1; sleep 1; xdotool mouseup 1; sleep 1
case "$FPS" in
  24) FY=564;; 30) FY=578;; 60) FY=591;; *) FY=564;;
esac
xdotool mousemove 770 $FY; sleep 1; xdotool mousedown 1; sleep 1; xdotool mouseup 1; sleep 1

echo "=== Export movie 对话框 → Save"
# 两种布局都尝试(先 721 后 775; 按当前项目对话框高度选择)
xdotool mousemove 921 721; sleep 1; xdotool mousedown 1; sleep 1; xdotool mouseup 1; sleep 4
if [ "$(xdotool search --name 'Save movie' 2>/dev/null | wc -l)" = 0 ]; then
  xdotool mousemove 921 775; sleep 1; xdotool mousedown 1; sleep 1; xdotool mouseup 1; sleep 4
fi
xdotool search --name "Save movie" >/dev/null || { echo "FAIL: Save movie 对话框未出现(坐标需重标)"; exit 1; }

echo "=== 填文件名并保存"
xdotool mousemove 790 611; sleep 1; xdotool mousedown 1; sleep 1; xdotool mouseup 1; sleep 1
xdotool key ctrl+a; sleep 1
xdotool type --delay 40 "$(basename "$OUTMP4")"; sleep 1
xdotool mousemove 1058 611; sleep 1; xdotool mousedown 1; sleep 1; xdotool mouseup 1
sleep 3

echo "=== 等待导出完成(监控 '<N>% done' 窗口 + 文件大小)"
BASE_DIR=$(dirname "$PROJ")
STARTED=$(date +%s)
for i in $(seq 1 720); do   # 最多 1 小时
  sleep 5
  n=$(xdotool search --name "done - Mine-imator" 2>/dev/null | wc -l)
  sz=$(stat -c %s "$BASE_DIR/$(basename "$OUTMP4")" 2>/dev/null || echo 0)
  title=$(xdotool search --name "done - Mine-imator" 2>/dev/null | head -1 | xargs -r -I{} xdotool getwindowname {})
  [ $((i % 6)) = 0 ] && echo "  t=$(( $(date +%s)-STARTED ))s $title size=$sz"
  if [ "$n" = 0 ] && [ "$sz" -gt 10000 ]; then
    echo "=== $(date +%T) 导出完成: $BASE_DIR/$(basename "$OUTMP4") ($sz bytes)"
    break
  fi
done

# 移动/命名到目标位置(应用默认存项目目录)
SRC="$BASE_DIR/$(basename "$OUTMP4")"
if [ -f "$SRC" ] && [ "$SRC" != "$OUTMP4" ]; then mv -f "$SRC" "$OUTMP4"; fi
ls -la "$OUTMP4" 2>/dev/null
echo "=== ffprobe:"
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,nb_frames -show_entries format=duration,size -of default=noprint_wrappers=1 "$OUTMP4" 2>&1 | head -12