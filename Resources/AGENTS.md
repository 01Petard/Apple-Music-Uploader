# Resources/
> L2 | Parent: ../AGENTS.md

- Icon.swift 用 Core Graphics 绘制多尺寸图标。
- AppIcon.icns 供 build.sh 复制到应用包。
- icon.png 供 README.md 展示。
- window.png 展示空队列主窗口，供 README.md 使用。

从仓库根目录更新图标。

```sh
mkdir -p build/AppIcon.iconset
swift Resources/Icon.swift
iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns
cp build/AppIcon.iconset/icon_128x128.png Resources/icon.png
```

[PROTOCOL]: Update this header on change, then check AGENTS.md
