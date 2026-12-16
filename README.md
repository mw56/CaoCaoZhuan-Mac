# CaoCaoZhuan Mac

**正體中文** · [日本語](README.ja.md) · [English](README.en.md)

在 Apple Silicon Mac 上玩 1998 年《三國志曹操傳》的繁體中文 Windows Gr 版。第一次選擇自己的遊戲資料夾，之後雙擊 App 就能啟動。無須手動設定 Wine 或使用終端機。

**[下載 Mac 啟動器（DMG）](https://github.com/mw56/CaoCaoZhuan-Mac/releases/latest)** · [回報問題](https://github.com/mw56/CaoCaoZhuan-Mac/issues)

> 非官方開源啟動器，**不含遊戲，也不會下載遊戲**。它透過 Wine 執行你提供的 Windows 程式，並非重製引擎。請只匯入合法取得、來源可信的完整資料夾。

## 開始遊玩

- **Mac**：M 系列晶片、macOS 13 或更新版本、[Rosetta](https://support.apple.com/102527)。建議預留 4 GB 可用空間。
- **遊戲**：目前僅針對含 `三國志曹操傳_Gr.exe`、`Data.e5`、`Imsg.e5`、`mp3serv.dat` 及 `SoundTrk` 音軌的繁中 Gr 版。還需要其餘 DLL、劇本、音效等檔案，請保留完整目錄。其他版本及 MOD 尚未驗證。
- **語言**：啟動器介面為正體中文。日文與英文為說明文件翻譯，不會變更遊戲語言。

1. 下載發行頁的 `.dmg`，打開後將 **CaoCaoZhuan Mac** 拖入「應用程式」。
2. 雙擊 App，按「選擇遊戲資料夾…」。選擇直接包含上述 EXE 的資料夾，再按「匯入並啟動」。
3. 首次會下載約 **339 MB** 的 [Wine 11.0_1](https://github.com/Gcenx/macOS_Wine_builds/releases/tag/11.0_1) 與 [GStreamer 1.28.5](https://gstreamer.freedesktop.org/data/pkg/osx/1.28.5/)，核對 SHA-256 後在本機解包。接著設定系統中文字型、建立獨立 Wine 環境並複製遊戲與存檔。設定完成會自動啟動。
4. 之後可離線啟動，不必再次匯入。啟動器不會上傳遊戲或存檔。

## 存檔與疑難排解

在 Finder 按 `⇧⌘G`，貼上 `~/Library/Application Support/CaoCaoZhuan-Mac/`。

- **備份進度**：關閉遊戲後複製 `game/`，存檔為 `Sv*.e5s`。遊玩時寫入的是本機副本，不會同步回匯入來源。更新 App 時保留資料目錄。
- **重新匯入**：先備份，再將 `game/` 移到別處，重開 App。不要直接刪除含存檔的資料夾。
- **無法開啟**：此版使用本機簽章，未經 Apple 公證。請先核對來源與發行頁提供的 SHA-256。若你信任此版本，可依 [Apple 說明](https://support.apple.com/102445)在「系統設定 → 隱私權與安全性」確認開啟，也可以自行建置。
- **下載或執行失敗**：確認網路、磁碟空間及 Rosetta 後重試。可查看 `launcher.log`；回報問題時請註明晶片、macOS 版本和重現步驟，遮去個人路徑，勿上傳遊戲或存檔。

## 建置與測試

使用 Apple Silicon Mac 和 Xcode Command Line Tools（Swift 5.9 以上）。建置及離線測試不需要遊戲：

```sh
bash build.sh
swiftc Sources/Launcher.swift Tests/main.swift -o build/tests
build/tests
```

`build/` 會產生 DMG 和 SHA-256 校驗檔。測試使用合成檔案，檢查資料夾驗證、符號連結、存檔保護與雜湊比對。

## 授權

[MIT](LICENSE) 僅適用於本專案原創程式、圖示及文件。遊戲、商標、系統字型及外部元件各有其權利人與授權條款。本專案與光榮特庫摩無隸屬關係，亦未獲其背書。
