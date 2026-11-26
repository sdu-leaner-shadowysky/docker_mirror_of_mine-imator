# Mine-imator Vexel Build 1.3.7 — 无头渲染镜像
# 内置: Mine-imator + 全部运行依赖 + Xvfb/openbox/xdotool + ffmpeg + VirtualGL
# 支持: CLI 静帧渲染 / GUI 自动化视频导出 / NVIDIA·AMD GPU(VirtualGL EGL 直通) / CPU(llvmpipe)
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=all

# 1) 基础运行栈(阿里云源,本地与 GitHub Runner 均可访问)
RUN sed -i 's|http://archive.ubuntu.com/ubuntu|https://mirrors.aliyun.com/ubuntu|g; \
            s|http://security.ubuntu.com/ubuntu|https://mirrors.aliyun.com/ubuntu|g' \
        /etc/apt/sources.list.d/ubuntu.sources \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      xvfb openbox xdotool ffmpeg strace mesa-utils \
      libsndio7.0 libasound2t64 \
      libgl1 libegl1 libglx0 libglvnd0 \
      openssh-server python3 unzip ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*

# 2) Mine-imator + VirtualGL(随仓库分发的离线 deb)
COPY assets/Mine-imator.Vexel.Build.1.3.7.linux-x64-community.deb /tmp/mi.deb
COPY assets/virtualgl_3.1.5_amd64.deb /tmp/vgl.deb
RUN dpkg -i /tmp/mi.deb || true \
 && dpkg -i /tmp/vgl.deb || true \
 && apt-get update \
 && apt-get install -y -f --no-install-recommends \
 && rm -f /tmp/mi.deb /tmp/vgl.deb \
 && rm -rf /var/lib/apt/lists/* \
 && dpkg -l mine-imator-vexel-build | grep -q '^ii' \
 && command -v vglrun \
 && test -x /usr/local/bin/Mine-imator/Mine-imator

# 3) 渲染套件脚本与手册
COPY scripts/ /opt/render-kit/scripts/
COPY 远程渲染手册.md /opt/render-kit/远程渲染手册.md
COPY entrypoint.sh /opt/render-kit/entrypoint.sh
RUN chmod +x /opt/render-kit/scripts/*.sh /opt/render-kit/entrypoint.sh \
 && ln -sf /opt/render-kit/scripts/auto_export_movie.sh /usr/local/bin/mi-movie \
 && ln -sf /opt/render-kit/scripts/run_still_render.sh   /usr/local/bin/mi-still \
 && ln -sf /opt/render-kit/scripts/gpu_check.sh          /usr/local/bin/mi-gpu-check \
 && ln -sf /opt/render-kit/scripts/sweep_dialogs.sh      /usr/local/bin/mi-sweep

EXPOSE 22
ENTRYPOINT ["/opt/render-kit/entrypoint.sh"]
CMD ["sleep", "infinity"]