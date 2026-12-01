# LuMusic

LuMusic 是基于 Go Music DL 的 Web 音乐搜索、播放、下载和本地曲库管理服务。本仓库只维护 Docker 版本，不包含桌面、Android、iOS 或其他平台的打包产物。

当前版本已同步上游 `v1.1.3` 及其后续主干更新。累计包含 WebDAV 同步、播放速度控制、批量复制下载链接、基础路径配置，以及排行榜（多平台榜单聚合）、咪咕音频流下载与播放、下载去重与文件存在性校验、设置弹窗标签页重构、汽水音乐会员整曲取流等更新。`v1.1.3` 新增搜索结果版本/时长筛选与繁简归一化、播放快捷键与歌词外观设置、本地音乐元数据缓存与索引、Cookie 捕获提示、前端静态资源本地化（不再依赖 CDN）、汽水客户端安装目录配置，并用入口脚本修复了数据目录权限问题。`v1.1.3` 之后的主干更新新增持久化下载队列与整张专辑/整个歌单下载、下载管理面板、Gzip 响应压缩（Web 默认每页 50 条）、播放清单持久化与清理、播放地址探测的自适应并发与重试机制，并优化了长列表渲染性能。 后续主干更新又加入保存音乐时同步生成同名 LRC 歌词、整单下载跳过无效曲目并上报跳过详情、歌曲操作收进“更多”下拉菜单（含无障碍适配）、排行榜封面本地回退，并修正了 `SourceRangeFetch.WriteTo` 的方法签名。`v1.1.5` 之后的主干更新加入多平台搜索失败时的聚合错误提示、歌词文件名统一遵循下载模板、播放地址检查的过期响应守卫与限流区分，以及定时停止（到点自动暂停，清单保留）。`v1.1.6` 同步加入主题自定义（浅色/深色/跟随系统、主色与歌词高亮色即时预览）、歌词字体与字号设置、播放速度滑条、设置弹窗响应式加载，以及按平台 Cookie 选择音质并在下载时自动降级的音质机制。`v1.1.8` 同步加入封面抓取的公网地址校验（阻止服务端请求内网与云元数据地址）、音源 Cookie 仅发往对应平台域名的限制、下载队列“完成但有警告”状态、结合平台标记的试听版过滤、5sing/Jamendo/JOOX/Bilibili 音质支持、文件命名模板的 `{album_artist}` 占位符，以及设置弹窗标签保持与收藏下载错误提示。随后主干更新把网易云搜索切换到 EAPI 接口并为搜索/歌单/详情响应补上 code 校验（失败会明确报错而不是返回空列表），让音质降级跳过网易云 AV3A（Audio Vivid）档位以免下载到播放器报损坏的 M4A，通过权限接口给网易云试听曲补上 `preview_only` 标记（这些曲目的时长是完整的，光看时长判不出来），新增顶部导航进度条、品牌标题点击动效和 `/` 聚焦搜索快捷键，并把模板封面兜底图从 `via.placeholder.com` 外链换成内联 SVG；新增播放音量归一化（响度均衡 + 限幅），以及默认关闭的本地下载登录要求。

## 快速启动

```bash
mkdir -p data
docker compose up -d
```

启动后直接访问 <http://localhost:8080/>。首页不会跳转，旧地址 <http://localhost:8080/music> 仍然兼容。

默认 Compose 配置使用 `ghcr.io/twamix/lumusic:latest`，并把当前目录的 `data/` 挂载到容器 `/home/appuser/data`，用于保存下载文件、曲库索引、设置和登录信息。

## 从源码构建

```bash
docker compose -f docker-compose.dev.yml up -d --build
```

也可以直接构建镜像：

```bash
docker build -t lumusic:local .
docker run -d --name LuMusic \
  -p 8080:8080 \
  -v "${PWD}/data:/home/appuser/data" \
  -e TZ=Asia/Shanghai \
  --restart unless-stopped \
  lumusic:local
```

镜像基于 Alpine，内置 `ffmpeg` 和 `ffprobe`，支持 `linux/amd64` 与 `linux/arm64`。

## 基础路径

默认内部 Web 路径为 `/music`，但根路径 `/` 会直接显示可用首页。反向代理需要自定义二级路径时，可以覆盖容器启动命令：

```bash
./music-dl web --port 8080 --no-browser --base-path /dl
```

## WebDAV 同步

Web 设置中可以开启“下载时同步到 WebDAV”，并配置 WebDAV 地址、用户名、密码和远端目录。密码保存在服务端 `data/settings.db`，设置接口不会回显密码。

## 数据与配置

请定期备份 `data/`。容器以 root 启动入口脚本，先把挂载的 `data/` 调整为 `appuser` 可写，再降权运行程序，因此宿主机目录不需要预先 `chmod 777`。如果通过反向代理公开服务，建议配置管理员账号，并使用 HTTPS 和访问控制。普通搜索、播放、浏览器下载和歌单浏览保持公开，系统设置和 Cookie 管理需要管理员登录。如果把服务暴露到公网，又希望阻止陌生人往容器里写文件，可以设置环境变量 `MUSIC_DL_REQUIRE_AUTH_FOR_LOCAL_DOWNLOAD=1`：此后“保存到本地目录”、下载队列、整张专辑/整个歌单下载以及本地音乐上传和删除都要求先登录管理员账号，浏览器直接下载仍然对所有人开放。该开关默认关闭，老部署不需要额外的管理员账号。

## 自动发布

推送到 `main` 分支或创建 `v*` 标签后，GitHub Actions 会构建多架构 Docker 镜像并发布到：

```text
ghcr.io/twamix/lumusic
```

## 许可证

本项目遵循 GNU Affero General Public License v3.0，详情见 [LICENSE](LICENSE)。
