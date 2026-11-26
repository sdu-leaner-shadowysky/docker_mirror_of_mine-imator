#!/bin/bash
# 在 WSL(Ubuntu 24.04)里运行:下载远程渲染所需的全部 .deb 到 kit/pkgs
# 用法: wsl -d Ubuntu-24.04 -- bash /mnt/d/remote-render-kit/scripts/download_kit_wsl.sh
set -u
KIT=/mnt/d/remote-render-kit/pkgs
mkdir -p "$KIT"
cd "$KIT" || exit 1

TARGETS="xvfb openbox xdotool mesa-utils ffmpeg strace libsndio7.0 libasound2t64 unzip"

# 1) 递归依赖(只取实际包名行; apt-cache depends --recurse 输出中包名可能缩进)
LIST=$(apt-cache depends --recurse --no-recommends --no-suggests \
        --no-conflicts --no-breaks --no-replaces --no-enhances \
        $TARGETS 2>/dev/null \
      | sed 's/^[[:space:]]*//' \
      | awk -F': ' 'NF==1 && $1 ~ /^[a-z0-9]/ {print $1}' \
      | grep -vE '^(libc6|libc-bin|dpkg|bash|coreutils)$' \
      | sort -u)

echo "=== resolve: $(echo "$LIST" | wc -l) packages"
echo "$LIST" | head -5

# 2) 逐包下载(虚拟包/无候选的跳过)
ok=0; fail=0
for p in $LIST $TARGETS; do
  if apt-get download -qq "$p" 2>/dev/null; then
    ok=$((ok+1))
  else
    fail=$((fail+1))
  fi
done

echo "=== downloaded_ok=$ok failed=$fail"
echo "=== deb count: $(ls -1 *.deb 2>/dev/null | wc -l)"
du -sh "$KIT"