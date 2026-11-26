# docker_mirror_of_mine-imator

Mine-imator **Vexel Build 1.3.7**（Linux x64 community）的**无头渲染 Docker 镜像**：
开实例时直接从控制台拉取，无需再装依赖、无需图形界面，即可：

- **CLI 静帧渲染**（官方 `--visual-render`，输出 PNG + `visual-results.json`）
- **无头视频导出**（Xvfb + openbox + xdotool 驱动内置 FFmpeg/x264，输出 MP4）
- **GPU 加速**（VirtualGL `vglrun -d egl`：NVIDIA / AMD 均可；无 GPU 自动回退 CPU llvmpipe）

镜像名：

```
ghcr.io/sdu-leaner-shadowysky/docker_mirror_of_mine-imator:latest
ghcr.io/sdu-leaner-shadowysky/docker_mirror_of_mine-imator:1.3.7
```

> 镜像由 GitHub Actions 自动构建（见 `.github/workflows/build-ghcr.yml`），随仓库更新。

---

## 快速开始

### 1) 拉取

```bash
docker pull ghcr.io/sdu-leaner-shadowysky/docker_mirror_of_mine-imator:latest
```

### 2) 跑一次静帧渲染（CPU）

```bash
docker run --rm \
  -v /path/to/project:/work/proj \
  ghcr.io/sdu-leaner-shadowysky/docker_mirror_of_mine-imator:latest \
  mi-still "/work/proj/New Project.miproject" /work/out
# 产物: /path/to/project 侧可见 /work/out/render_1.png + visual-results.json
```

### 3) 跑视频导出（NVIDIA GPU）

```bash
docker run --rm --gpus all \
  -v /path/to/project:/work/proj \
  ghcr.io/sdu-leaner-shadowysky/docker_mirror_of_mine-imator:latest \
  mi-movie "/work/proj/New Project.miproject" /work/out.mp4 --gpu --fps 24
```

前置：宿主已装 **NVIDIA Container Toolkit**（云 GPU 控制台一般默认支持 `--gpus all`）。
先用 `mi-gpu-check` 验证链路（期望 `GL_VENDOR=NVIDIA` / `GL_RENDERER` 为显卡型号）：

```bash
docker run --rm --gpus all ghcr.io/sdu-leaner-shadowysky/docker_mirror_of_mine-imator:latest mi-gpu-check
```

- 出现 `llvmpipe` = 仍走 CPU（检查 `--gpus all` / toolkit / 容器内 `nvidia-smi`）
- VirtualGL 的 `-d egl` 为默认路径；个别 NVIDIA 环境若 EGL 失败，脚本会仍以 CPU 完成渲染（保底）

> **Windows + Git Bash 用户注意**：在 Git Bash 里执行 `docker run` 时，容器内路径（如 `/work/proj`）会被 MSYS 自动改写成本机路径。请加前缀 `MSYS_NO_PATHCONV=1`，例如：
> `MSYS_NO_PATHCONV=1 docker run --rm -v "D:/proj:/work/proj" ... mi-still "/work/proj/项目.miproject" /work/out`
> （PowerShell / CMD / Linux/macOS 无此问题）

### 4) 通过 SSH 进入容器（可选）

```bash
docker run -d --name mi --gpus all -p 2222:22 \
  -e SSH_PASSWORD=yourpass \
  -v /path/to/project:/work/proj \
  ghcr.io/sdu-leaner-shadowysky/docker_mirror_of_mine-imator:latest
ssh -p 2222 root@localhost
```

容器内预置命令（等价于套件脚本）：

| 命令 | 作用 |
|---|---|
| `mi-still <项目.miproject> <输出目录> [--gpu]` | CLI 静帧渲染 |
| `mi-movie <项目.miproject> <输出.mp4> [--gpu] [--fps 24]` | 无头视频导出 |
| `mi-gpu-check` | VirtualGL→GPU 链路验证 |
| `mi-sweep` | 弹窗清扫器（自动化脚本内部已自带） |

完整脚本与踩坑手册在镜像内 `/opt/render-kit/`（`远程渲染手册.md` 亦随仓库提供）。

---

## 云实例控制台使用

- 在实例控制台的"自定义镜像"处填上上面的 `ghcr.io/...` 地址即可（公开镜像，任意匿名拉取）
- 若控制台只支持 Docker Hub / 自建仓库：先在控制台宿主机 `docker pull ghcr.io/...` 再 `docker tag` / `docker save` 转存
- **NVIDIA 实例**：镜像已声明 `NVIDIA_VISIBLE_DEVICES=all`、`NVIDIA_DRIVER_CAPABILITIES=all`；启动时确保开启 GPU 直通（`--gpus all` 或其平台等价选项）
- 实例内验证顺序：`nvidia-smi` → `mi-gpu-check` → `mi-movie ... --gpu`

## 目录结构

```
.
├── Dockerfile                 # 镜像定义（ubuntu:24.04 + 离线 deb + 套件）
├── entrypoint.sh              # SSH 模式入口（SSH_PASSWORD 启用）
├── assets/
│   ├── Mine-imator.Vexel.Build.1.3.7.linux-x64-community.deb
│   └── virtualgl_3.1.5_amd64.deb
├── scripts/                   # 渲染自动化脚本（镜像内同步至 /opt/render-kit/scripts）
├── 远程渲染手册.md             # 完整经验手册（部署/三模式/踩坑/基准）
└── .github/workflows/build-ghcr.yml
```

## 版本与声明

- 应用：`mine-imator-vexel-build 1.3.7`（Vexel Studios 社区构建，原始软件版权归其作者）
- 运行栈：Ubuntu 24.04（glibc 2.39）、Qt 5.15.9（应用自带）、Xvfb + Mesa llvmpipe、VirtualGL 3.1.5
- 本仓库仅用于打包与分发渲染环境；应用行为/许可问题请遵循 Vexel 社区构建的原始许可

## 已知限制（详见 `远程渲染手册.md`）

- 视频导出范围 = **整条时间轴**（对话框无范围选项）→ 长音频项目请先截短音频
- 无头视频依赖 GUI 自动化，坐标对应 1.3.7 + 1600x1000 布局；升级版本需重新标定
- 首帧前 ETA 不可信，用两点采样计算稳态速率