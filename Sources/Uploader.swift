// [INPUT]: Finder 文件 URL 和 upload.py 的进度输出
// [OUTPUT]: 拖放窗口、任务队列及本地历史
// [POS]: 应用入口，串行启动单曲任务
// [PROTOCOL]: Update this header on change, then check AGENTS.md
import SwiftUI
import UniformTypeIdentifiers

struct Song: Identifiable, Codable {
    var id = UUID()
    let url: URL
    var log = ["排队中"]
    var done = false
    var state: String { log.last ?? "" }
}
@MainActor final class Queue: ObservableObject {
    @Published var songs = [Song]() {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(songs), forKey: "songs") }
    }
    var busy = false
    init() {
        if let data = UserDefaults.standard.data(forKey: "songs"),
            var old = try? JSONDecoder().decode([Song].self, from: data)
        {
            for i in old.indices where !old[i].done {
                old[i].done = true
                old[i].log.append("任务中断，请核对音乐资料库")
            }
            songs = old
        }
    }
    func add(_ urls: [URL]) {
        for url in urls where url.isFileURL && !songs.contains(where: { !$0.done && $0.url == url })
        {
            songs.insert(Song(url: url), at: 0)
        }
        if !busy {
            busy = true
            Task { await process() }
        }
    }
    func process() async {
        while let song = songs.last(where: { !$0.done }) {
            let p = Process()
            let pipe = Pipe()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
            p.arguments = [
                "-u", Bundle.main.path(forResource: "upload", ofType: "py")!, song.url.path,
            ]
            p.standardOutput = pipe
            p.standardError = pipe
            func update(_ line: String) {
                if let i = songs.firstIndex(where: { $0.id == song.id }) {
                    songs[i].log.append(line)
                }
            }
            do {
                try p.run()
                for try await line in pipe.fileHandleForReading.bytes.lines { update(line) }
            } catch { update(error.localizedDescription) }
            if let i = songs.firstIndex(where: { $0.id == song.id }) { songs[i].done = true }
        }
        busy = false
    }
}
@main struct Uploader: App {
    @StateObject var queue = Queue()
    @State var hover = false
    @State var choosing = false
    var body: some Scene {
        Window("Apple Music Uploader", id: "main") {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    Image(systemName: "waveform.badge.plus").font(.system(size: 42))
                        .foregroundStyle(.pink)
                    Text("拖入歌曲即可上传").font(.title2.bold())
                    Text("自动处理音频并更新云端资料库 · 保留原文件").foregroundStyle(.secondary)
                    Button("选择文件…") { choosing = true }.buttonStyle(.borderedProminent).tint(.pink)
                }.frame(maxWidth: .infinity).padding(.vertical, 26)
                    .background(
                        .pink.opacity(hover ? 0.14 : 0.045), in: RoundedRectangle(cornerRadius: 16)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16).stroke(
                            .pink.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
                    )
                    .dropDestination(for: URL.self) { urls, _ in
                        queue.add(urls)
                        return true
                    } isTargeted: {
                        hover = $0
                    }
                    .fileImporter(
                        isPresented: $choosing, allowedContentTypes: [.audio, .mpeg4Movie, .movie],
                        allowsMultipleSelection: true
                    ) { result in
                        if let urls = try? result.get() { queue.add(urls) }
                    }
                HStack {
                    Text("上传队列").font(.headline)
                    Text("\(queue.songs.filter{!$0.done}.count) 项待完成").foregroundStyle(.secondary)
                    Spacer()
                    Button("清除已结束记录") { queue.songs.removeAll { $0.done } }.disabled(
                        !queue.songs.contains { $0.done })
                }
                if queue.songs.isEmpty {
                    ContentUnavailableView(
                        "暂无任务", systemImage: "music.note.list",
                        description: Text("支持多选 MP3、M4A、MP4、FLAC 和 WAV"))
                } else {
                    List(queue.songs) { s in
                        DisclosureGroup {
                            Text(s.log.joined(separator: "\n")).textSelection(.enabled).font(
                                .caption)
                        } label: {
                            HStack {
                                if !s.done {
                                    ProgressView().controlSize(.small)
                                } else if s.state.hasPrefix("已上传") {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(
                                        .green)
                                } else {
                                    Image(systemName: "info.circle").foregroundStyle(.orange)
                                }
                                VStack(alignment: .leading) {
                                    Text(s.url.lastPathComponent).bold()
                                    Text(s.state).foregroundStyle(.secondary).lineLimit(2)
                                }
                            }.padding(.vertical, 5)
                        }
                    }.listStyle(.inset)
                }
            }.padding(22).frame(minWidth: 560, minHeight: 500, maxHeight: .infinity, alignment: .top)
                .onOpenURL { queue.add([$0]) }
        }.defaultSize(width: 660, height: 570)
    }
}
