#!/bin/bash
# 弹窗自动清扫器: 反复关闭除主窗口外的所有对话框(按 Return)
# 用法: DISPLAY=:98 bash scripts/sweep_dialogs.sh &   (后台常驻)
#       环境变量 MAIN_TITLE 可指定主窗口标题前缀(默认 "Mine-imator")
DISP="${DISPLAY:-:98}"
MAIN_TITLE="${MAIN_TITLE:-Mine-imator}"
export DISPLAY="$DISP"

while true; do
  for wid in $(xdotool search --name ".+" 2>/dev/null); do
    nm=$(xdotool getwindowname "$wid" 2>/dev/null)
    case "$nm" in
      "Qt Selection Owner"*) continue ;;
      *"$MAIN_TITLE"*) continue ;;     # 主窗口(含标题)跳过
      *) xdotool key --window "$wid" Return 2>/dev/null ;;
    esac
  done
  sleep 3
done