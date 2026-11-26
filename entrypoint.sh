#!/bin/bash
# 容器入口: 设置了 SSH_PASSWORD 则启动 sshd, 否则执行 CMD(默认 sleep infinity)
set -e
if [ -n "${SSH_PASSWORD:-}" ]; then
  echo "root:${SSH_PASSWORD}" | chpasswd
  sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/'   /etc/ssh/sshd_config
  sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
  mkdir -p /run/sshd
  echo "[entrypoint] sshd on :22 (root / \$SSH_PASSWORD)"
  exec /usr/sbin/sshd -D -e
fi
exec "$@"