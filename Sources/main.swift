import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    let launcher = Launcher(root: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .child("CaoCaoZhuan-Mac"))
    let label = NSTextField(labelWithString: "準備啟動…")
    let panel = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 106),
                         styleMask: [.titled, .miniaturizable], backing: .buffered, defer: false)

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.activate(ignoringOtherApps: true)
        let menu = NSMenu()
        let app = NSMenu()
        app.addItem(withTitle: "結束 CaoCaoZhuan Mac", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let item = NSMenuItem()
        item.submenu = app
        menu.addItem(item)
        NSApp.mainMenu = menu
        var source: URL?
        if !launcher.installed {
            guard let folder = chooseFolder() else { NSApp.terminate(nil); return }
            source = folder
        }
        showProgress()
        launch(source)
    }

    func chooseFolder() -> URL? {
        let intro = NSAlert()
        intro.messageText = "匯入《三國志曹操傳》"
        intro.informativeText = """
        這是非官方 Mac 啟動器，不含遊戲。請選擇你合法持有且信任的繁體中文 Gr 版資料夾。啟動器會在本機複製遊戲與存檔，並執行其中的 Windows 程式。

        首次需 Rosetta，並會從 GitHub 和 GStreamer 官網下載約 339 MB 的相容元件。遊戲檔案不會上傳。
        """
        intro.addButton(withTitle: "選擇遊戲資料夾…")
        intro.addButton(withTitle: "取消")
        guard intro.runModal() == .alertFirstButtonReturn else { return nil }
        let picker = NSOpenPanel()
        picker.canChooseDirectories = true
        picker.canChooseFiles = false
        picker.prompt = "匯入並啟動"
        picker.message = "選擇包含 \(Launcher.executable) 和 SoundTrk 的資料夾"
        while picker.runModal() == .OK, let url = picker.url {
            do { try launcher.validate(url); return url }
            catch {
                let alert = NSAlert()
                alert.messageText = "無法匯入這個資料夾"
                alert.informativeText = error.localizedDescription
                alert.addButton(withTitle: "重新選擇")
                alert.addButton(withTitle: "取消")
                if alert.runModal() != .alertFirstButtonReturn { return nil }
            }
        }
        return nil
    }

    func showProgress() {
        panel.title = "CaoCaoZhuan Mac"
        panel.center()
        label.frame = NSRect(x: 28, y: 56, width: 404, height: 22)
        label.alignment = .center
        let bar = NSProgressIndicator(frame: NSRect(x: 30, y: 25, width: 400, height: 18))
        bar.isIndeterminate = true
        bar.startAnimation(nil)
        panel.contentView?.addSubview(label)
        panel.contentView?.addSubview(bar)
        panel.makeKeyAndOrderFront(nil)
        launcher.status = { text in
            DispatchQueue.main.async { self.label.stringValue = text }
        }
    }

    func launch(_ source: URL?) {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try self.launcher.play(source: source) {
                    DispatchQueue.main.async { self.panel.orderOut(nil) }
                }
                DispatchQueue.main.async { NSApp.terminate(nil) }
            } catch {
                DispatchQueue.main.async {
                    self.panel.orderOut(nil)
                    NSApp.activate(ignoringOtherApps: true)
                    let alert = NSAlert()
                    alert.messageText = "無法啟動遊戲"
                    alert.informativeText = error.localizedDescription
                    alert.addButton(withTitle: "結束")
                    alert.addButton(withTitle: "開啟資料目錄")
                    if alert.runModal() == .alertSecondButtonReturn {
                        NSWorkspace.shared.open(self.launcher.root)
                    }
                    NSApp.terminate(nil)
                }
            }
        }
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.setActivationPolicy(.regular)
application.delegate = delegate
application.run()
