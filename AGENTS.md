# Apple Music Uploader

SwiftUI + Python 3 + FFmpeg + AppleScript，面向 macOS 14 及以上。

- Sources/ 包含应用界面和单曲执行器。见 [源码地图](Sources/AGENTS.md)。
- Resources/ 包含图标及绘制源码。见 [资源地图](Resources/AGENTS.md)。
- build.sh 编译 Swift，打包执行器和图标，生成本机签名的应用与 ZIP。
- README.md 说明环境、安装、权限和离线验证。
- build/ 存放构建和测试产物，不纳入版本管理。

运行 ./build.sh 验证构建。按 README.md 使用 --test 验证转换。
未经授权不得写入真实资料库。保留 Music 引用的文件。

[PROTOCOL]: Update this header on change, then check AGENTS.md
