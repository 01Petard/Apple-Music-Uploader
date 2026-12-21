# Sources/
> L2 | Parent: ../AGENTS.md

- Uploader.swift 接收文件 URL，串行调用应用包中的 upload.py，保存任务历史。
- upload.py 调用 FFmpeg 准备音频，通过 Music 持久 ID 查询云端状态。--test 跳过资料库操作。

[PROTOCOL]: Update this header on change, then check AGENTS.md
