<div align="center">
  <img src="Resources/icon.png" width="104" alt="Apple Music Uploader 图标">
  <h1>Apple Music Uploader</h1>
  <p>把本地歌曲拖进窗口，查看它们是否真的上传到了 Apple Music 云端资料库。</p>
  <p>
    <img src="https://img.shields.io/badge/macOS_14%2B-24292F?style=flat&amp;logo=apple&amp;logoColor=white" alt="macOS 14+">
    <img src="https://img.shields.io/badge/SwiftUI-F05138?style=flat&amp;logo=swift&amp;logoColor=white" alt="SwiftUI">
    <img src="https://img.shields.io/badge/Python_3-3776AB?style=flat&amp;logo=python&amp;logoColor=white" alt="Python 3">
    <img src="https://img.shields.io/badge/FFmpeg-167E32?style=flat&amp;logo=ffmpeg&amp;logoColor=white" alt="FFmpeg">
  </p>
</div>

Apple Music Uploader 是一款独立的 macOS 工具。它会检查音轨、准备兼容的音频文件，再调用 Mac 上的「音乐」App 导入歌曲。每首歌都有独立的处理记录，方便分辨导入失败、云端等待和版本重复。

适合整理个人收藏的 MP3、M4A、FLAC、WAV，以及只有一条音轨的 MP4。导入视频时只提取音频和内嵌封面。

<p align="center"><img src="Resources/window.png" width="660" alt="Apple Music Uploader 主窗口，包含文件拖放区和上传队列"></p>

## 快速开始

准备好已登录 Apple 账户并启用「同步资料库」的「音乐」App。构建需要 Xcode 命令行工具，运行时需要 `/usr/bin/python3`、`ffmpeg` 和 `ffprobe`。Python 只使用标准库。

如尚未安装命令行工具，先运行 `xcode-select --install`。使用 [Homebrew](https://brew.sh/) 安装 FFmpeg 后构建应用。

```sh
brew install ffmpeg
git clone https://github.com/01Petard/Apple-Music-Uploader.git
cd Apple-Music-Uploader
./build.sh
open build
```

将 `Apple Music Uploader.app` 拖到「应用程序」后打开。构建脚本还会生成同一架构的 ZIP。应用采用本机临时签名，未经过 Apple 公证。换一台 Mac 使用时仍需安装运行依赖。

## 上传歌曲

1. 将一首或多首歌曲拖入窗口，或点击「选择文件」。任务会依次执行。
2. 按系统提示允许应用控制「音乐」和「系统事件」。自动点击更新菜单还需要在「系统设置 → 隐私与安全性 → 辅助功能」中授权。
3. 展开队列记录查看进度。如果自动更新失败，在「音乐」中选择「文件 → 资料库 → 更新云端资料库」。这会同步整个资料库。

| 队列结果 | 含义与建议 |
| --- | --- |
| 已上传 | 「音乐」已返回 `uploaded`。 |
| 已匹配 | Apple 找到了匹配版本。若是混音或变速版，建议在其他设备试听确认。 |
| 发现相似版本 | 本次导入已停止。先核对资料库中的歌曲版本。 |
| 等待云端确认 | 应用每 10 秒查询一次，约 3 分钟后停止等待。超时后先查看「音乐」中的云端状态，避免重复导入。 |

## 文件如何处理

| 输入音轨 | 默认处理 |
| --- | --- |
| MP3，高于 96 kbps | 直接导入原文件 |
| AAC，高于 96 kbps，或 ALAC | 复制音轨并封装为 M4A，避免重复编码 |
| 其他可解码音轨 | 转换为 ALAC。转换不会恢复有损音频已丢失的细节 |

应用要求恰好一条音轨，检查时长、曲名、艺人、专辑和内嵌封面。超过 200 MB 的待导入文件会被拦截。码率阈值是本项目的处理策略。

**查重与重试**　应用查找名称包含目标曲名、时长相差不到两秒且艺人相同或一方缺失的记录。云端返回 `duplicate` 且复查没有可用版本时，应用最多用临时名称重试一次。仅在重试返回 `uploaded` 后恢复原曲名和专辑名。失败或匹配时可能保留临时条目。

**本地存储**　转换副本保存在 `~/Music/Apple Music Uploader/`。清除队列记录只移除应用内历史。清理文件前，请在「音乐」的歌曲简介中检查文件位置，避免删除仍被引用的原件或副本。

## 开发与验证

- [Sources/Uploader.swift](Sources/Uploader.swift) — SwiftUI 窗口、拖放队列和任务历史。
- [Sources/upload.py](Sources/upload.py) — 音频处理、Music 自动化和云端状态查询。
- [Resources](Resources/AGENTS.md) — 图标源码和重新生成步骤。
- [build.sh](build.sh) — 编译、签名和打包。

在仓库根目录运行以下命令即可验证音频转换。测试使用合成音频，输出写入 `build/`，不会调用「音乐」。

```sh
mkdir -p build
(
  cd build
  ffmpeg -v error -y -f lavfi -i 'sine=frequency=440:duration=3' -c:a aac -b:a 64k sample.mp4
  /usr/bin/python3 ../Sources/upload.py sample.mp4 --test
)
```

**请保留末尾的 `--test`**。省略该参数会进入真实导入流程。

欢迎通过 [Issues](https://github.com/01Petard/Apple-Music-Uploader/issues) 反馈问题。请附上 macOS 版本、音轨格式、码率和脱敏后的任务日志。无需上传原始歌曲或账户信息。

## Star History

<a href="https://www.star-history.com/#01Petard/Apple-Music-Uploader&amp;Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=01Petard/Apple-Music-Uploader&amp;type=Date&amp;theme=dark">
    <img alt="Apple Music Uploader 在 GitHub 上的 Star 数量变化" src="https://api.star-history.com/svg?repos=01Petard/Apple-Music-Uploader&amp;type=Date">
  </picture>
</a>
