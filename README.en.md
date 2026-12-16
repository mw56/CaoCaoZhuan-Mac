# CaoCaoZhuan Mac

[正體中文](README.md) · [日本語](README.ja.md) · **English**

Play the Traditional Chinese Windows Gr edition of *Legend of Cao Cao* (1998) on an Apple Silicon Mac. Select your game folder once, then double-click the app to play. No Terminal commands or manual Wine configuration required.

**[Download the Mac launcher (DMG)](https://github.com/mw56/CaoCaoZhuan-Mac/releases/latest)** · [Report an issue](https://github.com/mw56/CaoCaoZhuan-Mac/issues)

> This unofficial open-source launcher **does not include or download the game**. It runs your Windows executable through Wine, rather than reimplementing the game engine. Only import a complete, legally obtained copy from a source you trust.

## Getting started

- **Mac:** M-series chip, macOS 13 or later, and [Rosetta](https://support.apple.com/102527). Allow 4 GB of free space for setup.
- **Game:** The supported target is the Traditional Chinese Gr edition with `三國志曹操傳_Gr.exe`, `Data.e5`, `Imsg.e5`, `mp3serv.dat`, and MP3 tracks in `SoundTrk`. Keep the entire folder, including DLLs, scenarios, and sound effects. Other editions and mods are untested.
- **Language:** The launcher uses Traditional Chinese. English and Japanese translations are for the documentation only; the launcher does not translate the game.

1. Open the `.dmg` from the release page and drag **CaoCaoZhuan Mac** into Applications.
2. Open the app and click **選擇遊戲資料夾…** (Choose game folder). Select the folder directly containing the EXE, then click **匯入並啟動** (Import and play).
3. First launch downloads [Wine 11.0_1](https://github.com/Gcenx/macOS_Wine_builds/releases/tag/11.0_1) and [GStreamer 1.28.5](https://gstreamer.freedesktop.org/data/pkg/osx/1.28.5/) (about **339 MB** total), verifies their SHA-256 hashes, and extracts them locally. The launcher configures a dedicated Wine environment and macOS Chinese fonts, copies the game and saves, and starts the game.
4. Subsequent launches work offline. The launcher does not upload your game files or saves.

## Saves and troubleshooting

Press `⇧⌘G` in Finder and enter `~/Library/Application Support/CaoCaoZhuan-Mac/`.

- **Back up:** Quit the game and copy `game/`. Save files are named `Sv*.e5s`. Progress is written to the local copy, not synced to the source folder. Keep this data directory when updating the app.
- **Import again:** Back up first, move `game/` elsewhere, and reopen the app. Do not delete the folder containing your saves.
- **macOS blocks the app:** This build is ad-hoc signed and not notarized by Apple. Check the source and the SHA-256 file on the release page. If you trust the build, follow [Apple's instructions](https://support.apple.com/102445) in System Settings → Privacy & Security, or build from source.
- **Download or startup failure:** Check your connection, disk space, and Rosetta, then retry. Check `launcher.log` for details. When reporting a problem, include your chip, macOS version, and steps to reproduce. Redact personal paths and do not attach the game or saves.

## Build and test

Use an Apple Silicon Mac with Xcode Command Line Tools (Swift 5.9+). No game is required to build or test:

```sh
bash build.sh
swiftc Sources/Launcher.swift Tests/main.swift -o build/tests
build/tests
```

The DMG and its SHA-256 file appear in `build/`. The offline tests use synthetic fixtures to check import validation, symlink rejection, save protection, and hash verification.

## License

The [MIT license](LICENSE) covers only this project's original code, icon, and documentation. The game, trademarks, system fonts, and external components remain subject to their respective owners' terms. This project is not affiliated with or endorsed by Koei Tecmo.
