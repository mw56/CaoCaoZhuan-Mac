import Foundation
import CryptoKit

struct Problem: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

extension URL {
    func child(_ path: String) -> URL { appendingPathComponent(path) }
}

struct Download {
    let name: String
    let url: String
    let bytes: Int
    let sha256: String

    static let wine = Download(
        name: "Wine 11.0_1",
        url: "https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.0_1/wine-stable-11.0_1-macos-x64.tar.xz",
        bytes: 185303032,
        sha256: "b50dc50ec7f41d58b115a6b685d4d1315ba3c797bd3aa0f49213f2703cb82388"
    )
    static let gst = Download(
        name: "GStreamer 1.28.5",
        url: "https://gstreamer.freedesktop.org/data/pkg/osx/1.28.5/gstreamer-1.0-1.28.5-universal.pkg",
        bytes: 153437667,
        sha256: "0a8fc7a1cf8d7bac833ca0ebe2fd196a199c2465e810cd5b1e4b4f720c258f43"
    )

    func verify(_ file: URL) throws {
        let data = try Data(contentsOf: file, options: .mappedIfSafe)
        guard data.count == bytes,
              SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == sha256 else {
            throw Problem("\(name) 的 SHA-256 不符，已中止設定。請重新下載。")
        }
    }
}

final class Launcher {
    let root: URL
    let fm = FileManager.default
    var status: (String) -> Void = { _ in }
    var game: URL { root.child("game") }
    var runtime: URL { root.child("runtime-11.0_1-1.28.5") }
    var prefix: URL { root.child("prefix") }
    var marker: URL { root.child("ready-v1") }
    var log: URL { root.child("launcher.log") }
    var installed: Bool { fm.fileExists(atPath: game.path) }
    var prepared: Bool { fm.fileExists(atPath: marker.path) && fm.fileExists(atPath: prefix.child("system.reg").path) }
    static let executable = "三國志曹操傳_Gr.exe"

    init(root: URL) { self.root = root }

    func validate(_ folder: URL) throws {
        for name in [Self.executable, "Data.e5", "Imsg.e5", "R_00.eex", "S_00.eex",
                     "AutoDLL.dll", "Koeicda.dll", "mp3serv.dat", "mp3list.txt"] {
            guard let attrs = try? fm.attributesOfItem(atPath: folder.child(name).path),
                  attrs[.type] as? FileAttributeType == .typeRegular,
                  (attrs[.size] as? Int ?? 0) > 0 else {
                throw Problem("缺少或無法讀取 \(name)。請選擇繁體中文 Gr 版的完整遊戲資料夾。")
            }
        }
        let music = folder.child("SoundTrk")
        guard (try? music.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == false,
              let tracks = try? fm.contentsOfDirectory(atPath: music.path),
              tracks.contains(where: { $0.lowercased().hasSuffix(".mp3") }) else {
            throw Problem("找不到 SoundTrk 資料夾內的 MP3 音軌。")
        }
    }

    // Import only game files. Never merge with a previous installation or follow links.
    func importGame(_ source: URL) throws {
        guard !installed else { throw Problem("已有遊戲資料，為保護存檔，已取消匯入。") }
        try validate(source)
        let stage = root.child("import-\(UUID().uuidString)")
        try fm.createDirectory(at: stage.child("SoundTrk"), withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stage) }
        for sub in ["", "SoundTrk"] {
            let types = sub.isEmpty ? ["exe", "e5", "e5s", "eex", "wav", "dll", "dat", "ini", "txt", "avi"] : ["mp3"]
            let files = try fm.contentsOfDirectory(at: source.child(sub), includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey], options: .skipsHiddenFiles)
            for file in files where types.contains(file.pathExtension.lowercased()) {
                let attrs = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                guard attrs.isRegularFile == true, attrs.isSymbolicLink == false else {
                    throw Problem("請使用一般檔案，不支援連結：\(file.lastPathComponent)")
                }
                let dest = stage.child(sub).child(file.lastPathComponent)
                try fm.copyItem(at: file, to: dest)
                try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: dest.path)
            }
        }
        try validate(stage)
        try fm.moveItem(at: stage, to: game)
    }

    func run(_ tool: String, _ args: [String], env: [String: String] = [:],
             cwd: URL? = nil, progress: (() -> Void)? = nil) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = args
        process.currentDirectoryURL = cwd
        process.environment = ProcessInfo.processInfo.environment.merging(env) { _, new in new }
        let output = try FileHandle(forWritingTo: log)
        defer { try? output.close() }
        try output.seekToEnd()
        process.standardOutput = output
        process.standardError = output
        try process.run()
        if let progress = progress {
            while process.isRunning {
                progress()
                Thread.sleep(forTimeInterval: 0.5)
            }
        }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw Problem("\(URL(fileURLWithPath: tool).lastPathComponent) 執行失敗（\(process.terminationStatus)）。請查看 launcher.log。")
        }
    }

    // The GStreamer mirror can be slow. Keep completed ranges for the next launch.
    private func fetchMedia(_ item: Download, to file: URL) throws {
        let chunk = 10_000_000
        var args = ["-q", "--parallel", "--parallel-max", "4", "--fail-early"]
        var parts: [URL] = []
        func length(_ url: URL) -> Int {
            (try? fm.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        }
        for start in stride(from: 0, to: item.bytes, by: chunk) {
            let part = root.child("part-\(start / chunk)")
            let end = min(start + chunk, item.bytes) - 1
            parts.append(part)
            if length(part) == end - start + 1 { continue }
            if args.last == item.url { args.append("--next") }
            args += ["-fsSL", "--proto", "=https", "--retry", "2", "--max-time", "600",
                     "--range", "\(start)-\(end)", "-o", part.path, item.url]
        }
        if args.last == item.url {
            try run("/usr/bin/curl", args, progress: {
                let total = parts.reduce(0) { $0 + length($1) }
                self.status("下載 \(item.name) · \(min(total, item.bytes) * 100 / item.bytes)%")
            })
        }
        var data = Data()
        for part in parts {
            // A proxy may ignore Range and return a complete package.
            if length(part) == item.bytes {
                data = try Data(contentsOf: part)
                break
            }
            try data.append(Data(contentsOf: part))
        }
        try data.write(to: file, options: .atomic)
        for part in parts { try? fm.removeItem(at: part) }
    }

    func download(_ item: Download) throws -> URL {
        let file = root.child(URL(string: item.url)!.lastPathComponent)
        func size() -> Int { (try? fm.attributesOfItem(atPath: file.path)[.size] as? Int) ?? 0 }
        if size() < item.bytes {
            do {
                if item.url == Download.gst.url {
                    try fetchMedia(item, to: file)
                } else {
                    try run("/usr/bin/curl", ["-q", "-fsSL", "--proto", "=https", "--retry", "2",
                        "--connect-timeout", "20", "--speed-limit", "1024", "--speed-time", "90",
                        "-C", "-", "-o", file.path, item.url], progress: {
                        self.status("下載 \(item.name) · \(size() * 100 / item.bytes)%")
                    })
                }
            } catch {
                throw Problem("\(item.name) 下載中斷，請檢查網路後重開。\n\(error.localizedDescription)")
            }
        }
        status("驗證 \(item.name)…")
        do { try item.verify(file) } catch {
            try? fm.removeItem(at: file)
            throw error
        }
        return file
    }

    func installRuntime() throws {
        if fm.fileExists(atPath: runtime.path) { return }
        let wineArchive = try download(.wine)
        let gstArchive = try download(.gst)
        let stage = root.child("setup-\(UUID().uuidString)")
        let result = stage.child("runtime")
        try fm.createDirectory(at: result, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stage) }
        status("解開 Wine…")
        let wine = "Wine Stable.app/Contents/Resources/wine"
        try run("/usr/bin/tar", ["-xf", wineArchive.path, "-C", stage.path,
            "--exclude=*/share/wine/mono", "--exclude=*/share/wine/gecko", wine])
        try fm.moveItem(at: stage.child(wine), to: result.child("wine"))
        status("設定影音播放元件…")
        let expanded = stage.child("gst")
        try run("/usr/sbin/pkgutil", ["--expand-full", gstArchive.path, expanded.path])
        try installMedia(from: expanded, into: result)
        try fm.moveItem(at: result, to: runtime)
        try? fm.removeItem(at: wineArchive)
        try? fm.removeItem(at: gstArchive)
    }

    func installMedia(from expanded: URL, into result: URL) throws {
        let gst = result.child("gst")
        let plugins = gst.child("lib/gstreamer-1.0")
        let scanner = "libexec/gstreamer-1.0/gst-plugin-scanner"
        try fm.createDirectory(at: plugins, withIntermediateDirectories: true)
        try fm.createDirectory(at: gst.child(scanner).deletingLastPathComponent(), withIntermediateDirectories: true)
        let names = Set("""
        app coreelements typefindfunctions playback autodetect gio
        audioresample audioconvert audioparsers audiomixer audiorate volume
        mpg123 id3demux apetag wavparse adpcmdec mulaw alaw osxaudio
        avi libav rawparse videoconvertscale videorate deinterlace
        videobox videocrop videofilter videoparsersbad osxvideo applemedia
        """.split(whereSeparator: \.isWhitespace).map { "libgst\($0).dylib" })
        // Transitive dependencies of winegstreamer.so, scanner and the above plug-ins
        // from otool -arch x86_64 -L for the pinned builds. No developer tools at runtime.
        let libraries = Set("""
        MoltenVK avcodec.61 avfilter.10 avformat.61 avutil.59 bz2.1 ffi.7
        gio-2.0.0 glib-2.0.0 gmodule-2.0.0 gobject-2.0.0 gstapp-1.0.0
        gstaudio-1.0.0 gstbase-1.0.0 gstcodecparsers-1.0.0 gstgl-1.0.0
        gstpbutils-1.0.0 gstreamer-1.0.0 gstriff-1.0.0 gsttag-1.0.0
        gstvideo-1.0.0 gstvulkan-1.0.0 intl.8 mpg123.1 orc-0.4.0
        pcre2-8.0 swresample.5 swscale.8 z.1
        """.split(whereSeparator: \.isWhitespace).map { "lib\($0).dylib" })
        for pkg in try fm.contentsOfDirectory(at: expanded, includingPropertiesForKeys: nil) {
            let payload = pkg.child("Payload")
            if fm.fileExists(atPath: payload.child(scanner).path) {
                try fm.copyItem(at: payload.child(scanner), to: gst.child(scanner))
            }
            for sub in ["lib", "lib/gstreamer-1.0"] {
                guard let files = try? fm.contentsOfDirectory(at: payload.child(sub), includingPropertiesForKeys: nil) else { continue }
                for file in files where file.pathExtension == "dylib" {
                    let wanted = sub == "lib" ? libraries : names
                    let dest = gst.child(sub).child(file.lastPathComponent)
                    if wanted.contains(file.lastPathComponent) && !fm.fileExists(atPath: dest.path) {
                        try fm.copyItem(at: file, to: dest)
                    }
                }
            }
        }
        guard fm.isExecutableFile(atPath: gst.child(scanner).path),
              libraries.isSubset(of: try fm.contentsOfDirectory(atPath: gst.child("lib").path)),
              names.isSubset(of: try fm.contentsOfDirectory(atPath: plugins.path)) else {
            throw Problem("GStreamer 套件不完整，無法設定影音播放。")
        }
        // Wine looks in @loader_path first. Keep resolution local without changing the binary.
        let loader = result.child("wine/lib/wine/x86_64-unix")
        for file in try fm.contentsOfDirectory(atPath: gst.child("lib").path) where file.hasSuffix(".dylib") {
            try fm.createSymbolicLink(atPath: loader.child(file).path, withDestinationPath: "../../../../gst/lib/\(file)")
        }
    }

    var environment: [String: String] {
        let gst = runtime.child("gst")
        return ["WINEPREFIX": prefix.path, "WINEDEBUG": "-all",
                "LC_ALL": "zh_TW.UTF-8", "LANG": "zh_TW.UTF-8",
                "GST_PLUGIN_SYSTEM_PATH_1_0": gst.child("lib/gstreamer-1.0").path,
                "GST_PLUGIN_PATH_1_0": "",
                "GST_PLUGIN_SCANNER_1_0": gst.child("libexec/gstreamer-1.0/gst-plugin-scanner").path,
                "GST_REGISTRY_1_0": root.child("gst-registry.bin").path]
    }

    func configure() throws {
        if prepared { return }
        status("設定 Windows 環境和中文字型，可能需要一至兩分鐘…")
        var env = environment
        env["WINEDLLOVERRIDES"] = "mscoree,mshtml="
        let wine = runtime.child("wine/bin/wine").path
        let server = runtime.child("wine/bin/wineserver").path
        try run(wine, ["wineboot", "--init"], env: env)
        try run(server, ["-w"], env: env)
        let fonts = prefix.child("drive_c/windows/Fonts")
        let song = "/System/Library/Fonts/Supplemental/Songti.ttc"
        let hei = "/System/Library/Fonts/STHeiti Light.ttc"
        for path in [song, hei] where fm.isReadableFile(atPath: path) {
            let src = URL(fileURLWithPath: path)
            let link = fonts.child(src.lastPathComponent)
            if !fm.fileExists(atPath: link.path) { try fm.createSymbolicLink(at: link, withDestinationURL: src) }
        }
        try run(wine, ["wineboot", "-u"], env: env)
        try run(server, ["-w"], env: env)
        let serif = fm.isReadableFile(atPath: song) ? "Songti TC" : "PingFang TC"
        let sans = fm.isReadableFile(atPath: hei) ? "Heiti TC" : "PingFang TC"
        let key = #"HKLM\Software\Microsoft\Windows NT\CurrentVersion\FontSubstitutes"#
        let text = ["MS Shell Dlg", "MS Shell Dlg 2", "MS Sans Serif", "MS Serif", "System", "FixedSys",
                    "PMingLiU", "MingLiU", "新細明體", "細明體", "SimSun", "NSimSun", "宋体", "宋體", "標楷體", "DFKai-SB"]
        let bold = ["微軟正黑體", "Microsoft JhengHei", "Microsoft JhengHei UI", "Microsoft YaHei", "Microsoft YaHei UI", "黑体"]
        for name in text + bold {
            try run(wine, ["reg", "add", key, "/v", name, "/d", bold.contains(name) ? sans : serif, "/f"], env: env)
        }
        try run(server, ["-w"], env: env)
        try Data().write(to: marker, options: .atomic)
    }

    func play(source: URL?, started: () -> Void) throws {
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        try Data().write(to: log, options: .atomic)
        do { try run("/usr/bin/arch", ["-x86_64", "/usr/bin/true"]) }
        catch { throw Problem("需要 Rosetta。請先依 Apple 的指示安裝，再重新開啟。") }
        if let source = source { try validate(source) }
        else { try validate(game) }
        try installRuntime()
        try configure()
        if let source = source {
            status("匯入遊戲與存檔…")
            try importGame(source)
        }
        started()
        try run(runtime.child("wine/bin/wine").path, [Self.executable], env: environment, cwd: game)
    }
}
