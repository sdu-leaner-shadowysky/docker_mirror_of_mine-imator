#!/bin/bash
# 获取 VirtualGL 官方 deb(Ubuntu 仓库无此包; 需 GitHub 可达, 国内建议走代理)
# 用法: bash scripts/get_virtualgl.sh [版本]
V="${1:-3.1.5}"
OUT="$(cd "$(dirname "$0")/.." && pwd)/pkgs/virtualgl_${V}_amd64.deb"
URL="https://github.com/VirtualGL/virtualgl/releases/download/${V}/virtualgl_${V}_amd64.deb"
echo "downloading: $URL"
curl -L --max-time 180 -o "$OUT" "$URL" || { echo "FAILED: 检查网络/代理"; exit 1; }
ls -la "$OUT"; file "$OUT"
echo "安装: dpkg -i $OUT   (postinst 报错通常无害, 只要 vglrun 可用)"