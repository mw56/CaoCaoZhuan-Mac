import Foundation

func expectFailure(_ body: () throws -> Void) {
    do { try body(); fatalError("unexpected success") } catch {}
}

// Offline synthetic fixtures: never execute or require an actual game.
let fm = FileManager.default
let temp = fm.temporaryDirectory.child("ccz-test-\(UUID().uuidString)")
defer { try? fm.removeItem(at: temp) }
let source = temp.child("測試 game")
let target = Launcher(root: temp.child("Application Support/Launcher"))
try fm.createDirectory(at: source.child("SoundTrk"), withIntermediateDirectories: true)
expectFailure { try target.importGame(source) }
precondition(!target.installed)
for name in [Launcher.executable, "Data.e5", "Imsg.e5", "R_00.eex", "S_00.eex",
             "AutoDLL.dll", "Koeicda.dll", "mp3serv.dat", "mp3list.txt", "Sv01s.e5s",
             "SoundTrk/track 01.mp3", "unrelated.pdf"] {
    try Data("abc".utf8).write(to: source.child(name))
}
let symbolic = source.child("test.dll")
try fm.createSymbolicLink(at: symbolic, withDestinationURL: source.child("Data.e5"))
expectFailure { try target.importGame(source) }
precondition(!target.installed)
try fm.removeItem(at: symbolic)
try target.importGame(source)
try target.validate(target.game)
precondition(!fm.fileExists(atPath: target.game.child("unrelated.pdf").path))
let save = target.game.child("Sv01s.e5s")
try Data("progress".utf8).write(to: save)
expectFailure { try target.importGame(source) }
let saved = try Data(contentsOf: save)
let original = try Data(contentsOf: source.child("Sv01s.e5s"))
precondition(saved == Data("progress".utf8) && original == Data("abc".utf8))
let pin = Download(name: "test", url: "", bytes: 3,
    sha256: "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
try pin.verify(source.child("Data.e5"))
try Data("xyz".utf8).write(to: source.child("Data.e5"))
expectFailure { try pin.verify(source.child("Data.e5")) }
print("PASS: import validation, symlink rejection, saves, SHA-256")
