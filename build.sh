#!/bin/zsh
# [INPUT]: Swift 编译器、界面、应用图标和单曲执行器
# [OUTPUT]: 本机签名的 Apple Music Uploader.app
# [POS]: 本地打包入口
# [PROTOCOL]: Update this header on change, then check AGENTS.md
set -eu
cd "${0:A:h}"
stage=$(mktemp -d)
app="$stage/Apple Music Uploader.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
swiftc -parse-as-library -target "$(uname -m)-apple-macosx14.0" Sources/Uploader.swift -o "$app/Contents/MacOS/Uploader"
cp -X Resources/AppIcon.icns Sources/upload.py "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<'PL'
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>AppIcon.icns</string>
<key>CFBundleName</key><string>Apple Music Uploader</string>
<key>CFBundleIdentifier</key><string>local.hzx.AppleMusicUploader</string>
<key>CFBundleExecutable</key><string>Uploader</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSAppleEventsUsageDescription</key><string>导入所选歌曲、更新云端资料库并查询上传状态。</string>
<key>CFBundleDocumentTypes</key><array><dict><key>CFBundleTypeRole</key><string>Viewer</string><key>LSHandlerRank</key><string>Alternate</string><key>LSItemContentTypes</key><array><string>public.audio</string><string>public.mpeg-4</string></array></dict></array>
</dict></plist>
PL
xattr -cr "$app"
codesign --force --sign - "$app"
mkdir -p build
ditto --noextattr "$app" "build/Apple Music Uploader.app"
ditto -c -k --keepParent --norsrc --noextattr "$app" build/Apple-Music-Uploader.zip
