#!/usr/bin/env swift
//
// monitor-rgb – full-range RGB and smooth (HiDPI) text on external monitors.
//
// Uses undocumented macOS functions (SkyLight). It only ever picks modes that macOS itself
// lists for the monitor, and checks that the change really happened.
//
// MIT license, https://github.com/Thominho/monitor-rgb

import ColorSync
import CoreGraphics
import Foundation
import Security

let version = "1.0.0"
let repo = "Thominho/monitor-rgb"
let identifier = "io.github.thominho.monitor-rgb"
let teamID = "8782UU52UX"

// MARK: - Output

let czech = ["cs", "sk"].contains(String((Locale.preferredLanguages.first ?? "en").prefix(2)))
func t(_ cs: String, _ en: String) -> String { czech ? cs : en }

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((t("Chyba: ", "Error: ") + message + "\n").utf8))
    exit(1)
}

// MARK: - System functions

guard let skylight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW) else {
    fail(t("systémová knihovna SkyLight nejde načíst", "cannot load the SkyLight system library"))
}

func system<T>(_ name: String, _ type: T.Type) -> T {
    guard let address = dlsym(skylight, name) else {
        fail(t("tahle verze macOS nemá funkci \(name)", "this version of macOS has no \(name)"))
    }
    return unsafeBitCast(address, to: type)
}

typealias GetInt = @convention(c) (UInt32, UnsafeMutablePointer<Int32>) -> Int32
typealias ModeInfo = @convention(c) (UInt32, Int32, UnsafeMutableRawPointer, Int32) -> Int32
typealias SetMode = @convention(c) (CGDisplayConfigRef?, UInt32, Int32) -> Int32
typealias LinkCount = @convention(c) (UInt32, Int32, UnsafeMutablePointer<Int32>) -> Int32
typealias LinkList = @convention(c) (UInt32, Int32, UnsafeMutableRawPointer,
                                     UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32
// The link description is 16 bytes passed by value, which means two 64-bit registers.
typealias SetLink = @convention(c) (UInt32, UInt64, UInt64) -> Int32

let currentMode = system("SLSGetCurrentDisplayMode", GetInt.self)
let modeCount = system("SLSGetNumberOfDisplayModes", GetInt.self)
let modeInfo = system("SLSGetDisplayModeDescriptionOfLength", ModeInfo.self)
let configureMode = system("SLSConfigureDisplayMode", SetMode.self)
let linkCount = system("SLSGetDisplayOutputModeCount", LinkCount.self)
let linkList = system("SLSGetDisplayOutputModeLinkDescriptions", LinkList.self)
let setLink = system("SLSSetDisplayOutputMode", SetLink.self)

// MARK: - Monitor

/// Desktop size, pixel density and refresh rate.
struct Mode: Equatable, Codable {
    var width, height, hz: Int
    var density: Float

    var text: String {
        let smooth = density >= 2 ? t("hladké písmo", "smooth text") : t("obyčejné písmo", "standard text")
        return "\(width) × \(height), \(hz) Hz, \(smooth)"
    }
}

/// What goes through the cable.
struct Link: Equatable, Codable {
    var bits, range, eotf, encoding: Int32   // range 1 = full; eotf 0 = SDR; encoding 0 = RGB

    var isBest: Bool { encoding == 0 && range == 1 && eotf == 0 }
    var text: String {
        let color = [0: "RGB", 1: "YCbCr 4:4:4", 2: "YCbCr 4:2:2", 3: "YCbCr 4:2:0"][encoding] ?? "? (\(encoding))"
        let full = range == 1 ? t("plný rozsah", "full range") : t("omezený rozsah", "limited range")
        return "\(color), \(full), \(bits) bit\(eotf == 0 ? "" : ", HDR")"
    }
}

struct Original: Codable { var mode: Mode; var link: Link? }

struct Monitor {
    let id: CGDirectDisplayID

    static var external: [Monitor] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(16, &ids, &count) == .success else { return [] }
        return ids.prefix(Int(count)).filter { CGDisplayIsBuiltin($0) == 0 }.map(Monitor.init)
    }

    var uuid: String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return "\(id)" }
        return CFUUIDCreateString(nil, uuid) as String
    }
    var name: String {
        t("Monitor", "Monitor") + " \(CGDisplayVendorNumber(id))-\(CGDisplayModelNumber(id))"
    }

    private var modeIndex: Int32 {
        var index: Int32 = -1
        return currentMode(id, &index) == 0 ? index : -1
    }

    func mode(at index: Int32) -> Mode? {
        let size = 0xD4
        let data = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 8)
        defer { data.deallocate() }
        memset(data, 0, size)
        guard index >= 0, modeInfo(id, index, data, Int32(size)) == 0 else { return nil }
        return Mode(width: Int(data.load(fromByteOffset: 8, as: UInt32.self)),
                    height: Int(data.load(fromByteOffset: 12, as: UInt32.self)),
                    hz: Int(data.load(fromByteOffset: 0xBE, as: UInt16.self)),
                    density: data.load(fromByteOffset: 0xD0, as: Float.self))
    }
    var mode: Mode? { mode(at: modeIndex) }

    func index(of wanted: Mode) -> Int32? {
        var count: Int32 = 0
        guard modeCount(id, &count) == 0, count > 0 else { return nil }
        return (0..<count).first { mode(at: $0) == wanted }
    }

    var links: (all: [Link], current: Link?) {
        let mode = modeIndex
        var count: Int32 = 0
        guard mode >= 0, linkCount(id, mode, &count) == 0, count > 0 else { return ([], nil) }
        var raw = [Int32](repeating: 0, count: Int(count) * 4)
        var index: Int32 = -1
        guard raw.withUnsafeMutableBytes({ linkList(id, mode, $0.baseAddress!, &count, &index) }) == 0 else { return ([], nil) }
        let all = (0..<Int(count)).map {
            Link(bits: raw[$0 * 4], range: raw[$0 * 4 + 1], eotf: raw[$0 * 4 + 2], encoding: raw[$0 * 4 + 3])
        }
        return (all, all.indices.contains(Int(index)) ? all[Int(index)] : nil)
    }

    // Both setters return only after the system reports the new state, or give up after 5 seconds.
    func set(_ wanted: Mode) -> Bool {
        if mode == wanted { return true }
        guard let index = index(of: wanted) else { return false }
        var config: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&config) == .success else { return false }
        guard configureMode(config, id, index) == 0 else { CGCancelDisplayConfiguration(config); return false }
        guard CGCompleteDisplayConfiguration(config, .permanently) == .success else { return false }
        return wait { mode == wanted }
    }

    func set(_ wanted: Link) -> Bool {
        if links.current == wanted { return true }
        func pack(_ a: Int32, _ b: Int32) -> UInt64 {
            UInt64(UInt32(bitPattern: a)) | UInt64(UInt32(bitPattern: b)) << 32
        }
        guard links.all.contains(wanted),
              setLink(id, pack(wanted.bits, wanted.range), pack(wanted.eotf, wanted.encoding)) == 0 else { return false }
        return wait { links.current == wanted }
    }

    private func wait(_ done: () -> Bool) -> Bool {
        for _ in 0..<20 {
            usleep(250_000)
            if done() { return true }
        }
        return false
    }
}

// MARK: - Original settings, for undo

let stateFile = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/monitor-rgb/original.json")

func loadOriginals() -> [String: Original] {
    (try? JSONDecoder().decode([String: Original].self, from: Data(contentsOf: stateFile))) ?? [:]
}

func save(_ originals: [String: Original]) {
    do {
        try FileManager.default.createDirectory(at: stateFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(originals).write(to: stateFile, options: .atomic)
    } catch {
        fail(t("nejde uložit původní nastavení, nic neměním", "cannot save the original settings, nothing was changed")
             + ": \(error.localizedDescription)")
    }
}

// MARK: - Commands

func monitors() -> [Monitor] {
    let found = Monitor.external
    if found.isEmpty { fail(t("žádný externí monitor není připojený", "no external monitor is connected")) }
    return found
}

func show(_ monitor: Monitor) {
    print("  " + t("obraz  ", "display") + "  " + (monitor.mode?.text ?? "?"))
    print("  " + t("barvy  ", "colors ") + "  " + (monitor.links.current?.text ?? "?"))
}

func status() {
    for monitor in monitors() {
        print(monitor.name)
        show(monitor)
    }
}

/// Smooth text first: changing the mode can reset the colors.
func apply(text: Bool, color: Bool) {
    var ok = true
    for monitor in monitors() {
        print(monitor.name)
        guard let before = monitor.mode else {
            print("  " + t("nejde přečíst nastavení, přeskakuju", "cannot read its settings, skipping")); ok = false; continue
        }
        var originals = loadOriginals()
        if originals[monitor.uuid] == nil {
            originals[monitor.uuid] = Original(mode: before, link: monitor.links.current)
            save(originals)
        }
        if text && before.density < 2 {
            var smooth = before
            smooth.density = 2
            if monitor.index(of: smooth) == nil {
                print("  " + t("hladké písmo macOS pro tohle rozlišení nenabízí", "macOS has no smooth text mode for this resolution"))
            } else if !monitor.set(smooth) {
                _ = monitor.set(before)
                print("  " + t("hladké písmo se nezapnulo, vrátil jsem původní režim", "smooth text did not turn on, went back to the previous mode"))
                ok = false
            }
        }
        if color {
            if let best = monitor.links.all.filter(\.isBest).max(by: { $0.bits < $1.bits }) {
                if !monitor.set(best) { print("  " + t("barvy se nepřepnuly", "the colors did not switch")); ok = false }
            } else {
                print("  " + t("RGB s plným rozsahem macOS pro tenhle monitor nenabízí", "macOS does not offer full-range RGB for this monitor"))
            }
        }
        show(monitor)
    }
    exit(ok ? 0 : 1)
}

func undo() {
    var originals = loadOriginals()
    var ok = true
    for monitor in monitors() {
        print(monitor.name)
        guard let original = originals[monitor.uuid] else {
            print("  " + t("není co vracet", "nothing to undo")); continue
        }
        let modeBack = monitor.set(original.mode)
        let linkBack = original.link.map(monitor.set) ?? true
        if modeBack && linkBack { originals[monitor.uuid] = nil } else {
            print("  " + t("původní nastavení se nevrátilo celé", "the original settings were not fully restored")); ok = false
        }
        show(monitor)
    }
    save(originals)
    exit(ok ? 0 : 1)
}

// MARK: - Updates

func run(_ tool: String, _ arguments: [String]) -> (status: Int32, output: String) {
    let process = Process(), pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    guard (try? process.run()) != nil else { return (-1, "") }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
}

func download(_ url: URL) -> Data? {
    var request = URLRequest(url: url, timeoutInterval: 30)
    request.setValue("monitor-rgb", forHTTPHeaderField: "User-Agent")
    var result: Data?
    let done = DispatchSemaphore(value: 0)
    URLSession(configuration: .ephemeral).dataTask(with: request) { data, response, _ in
        if (response as? HTTPURLResponse)?.statusCode == 200 { result = data }
        done.signal()
    }.resume()
    done.wait()
    return result
}

/// Signed with the author's Developer ID certificate, and not modified since.
func isGenuine(_ file: URL) -> Bool {
    let rule = "anchor apple generic and identifier \"\(identifier)\" and certificate 1[field.1.2.840.113635.100.6.2.6] exists"
        + " and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = \"\(teamID)\""
    var code: SecStaticCode?
    var requirement: SecRequirement?
    guard SecStaticCodeCreateWithPath(file as CFURL, [], &code) == errSecSuccess, let code,
          SecRequirementCreateWithString(rule as CFString, [], &requirement) == errSecSuccess else { return false }
    return SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures), requirement) == errSecSuccess
}

let executable = (Bundle.main.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0])).resolvingSymlinksInPath()

func isNewer(_ a: String, than b: String) -> Bool { a.compare(b, options: .numeric) == .orderedDescending }

func update() {
    guard isGenuine(executable) else {
        fail(t("aktualizovat jde jen nainstalovanou verzi, ne skript", "only the installed version can update itself, not the script"))
    }
    guard let info = download(URL(string: "https://api.github.com/repos/\(repo)/releases/latest")!),
          let release = try? JSONSerialization.jsonObject(with: info) as? [String: Any],
          let tag = release["tag_name"] as? String else {
        fail(t("nejde zjistit nejnovější verze", "cannot find out the latest version"))
    }
    let latest = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    guard isNewer(latest, than: version) else {
        print(t("Máš nejnovější verzi \(version).", "You have the latest version, \(version).")); return
    }
    let folder = executable.deletingLastPathComponent().appendingPathComponent(".monitor-rgb-\(UUID().uuidString)")
    func stop(_ message: String) -> Never { try? FileManager.default.removeItem(at: folder); fail(message) }

    let zip = folder.appendingPathComponent("monitor-rgb.zip"), new = folder.appendingPathComponent("monitor-rgb")
    guard (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)) != nil else {
        fail(t("do složky s programem nejde zapisovat", "the program's folder is not writable"))
    }
    guard let data = download(URL(string: "https://github.com/\(repo)/releases/download/\(tag)/monitor-rgb.zip")!),
          (try? data.write(to: zip)) != nil, run("/usr/bin/ditto", ["-x", "-k", zip.path, folder.path]).status == 0 else {
        stop(t("stažení se nepovedlo", "the download failed"))
    }
    guard isGenuine(new) else { stop(t("stažený soubor nemá správný podpis, nic neměním", "the download is not signed by the author, nothing was changed")) }
    guard run(new.path, ["version"]).output == latest else { stop(t("stažený soubor má jinou verzi, nic neměním", "the download is a different version, nothing was changed")) }
    guard rename(new.path, executable.path) == 0 else { stop(t("program nejde nahradit", "cannot replace the program")) }
    try? FileManager.default.removeItem(at: folder)
    print(t("Aktualizováno: \(version) → \(latest)", "Updated: \(version) → \(latest)"))
}

func autoUpdate(_ on: Bool) {
    let agent = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(identifier).plist")
    let domain = "gui/\(getuid())"
    _ = run("/bin/launchctl", ["bootout", "\(domain)/\(identifier)"])
    guard on else {
        try? FileManager.default.removeItem(at: agent)
        print(t("Automatické aktualizace jsou vypnuté.", "Automatic updates are off.")); return
    }
    guard isGenuine(executable) else {
        fail(t("aktualizovat jde jen nainstalovanou verzi, ne skript", "only the installed version can update itself, not the script"))
    }
    let job: [String: Any] = ["Label": identifier, "ProgramArguments": [executable.path, "update"],
                              "StartInterval": 86_400, "RunAtLoad": true, "ProcessType": "Background"]
    do {
        try FileManager.default.createDirectory(at: agent.deletingLastPathComponent(), withIntermediateDirectories: true)
        try PropertyListSerialization.data(fromPropertyList: job, format: .xml, options: 0).write(to: agent, options: .atomic)
    } catch { fail(error.localizedDescription) }
    guard run("/bin/launchctl", ["bootstrap", domain, agent.path]).status == 0 else {
        fail(t("macOS úlohu nespustil", "macOS did not start the job"))
    }
    print(t("Automatické aktualizace jsou zapnuté, kontrola proběhne jednou denně.", "Automatic updates are on, checked once a day."))
}

// MARK: - Main

let help = t("""
monitor-rgb \(version) – plné barvy a hladké písmo na externím monitoru

  monitor-rgb                   zapne obojí: RGB s plným rozsahem (bez HDR) a hladké písmo
  monitor-rgb barvy             jen barvy
  monitor-rgb pismo             jen hladké písmo
  monitor-rgb stav              ukáže současné nastavení, nic nemění
  monitor-rgb zpet              vrátí nastavení, které bylo před prvním spuštěním
  monitor-rgb aktualizuj        stáhne novou verzi
  monitor-rgb autoupdate on     aktualizuje se samo jednou denně (vypnutí: off)
""", """
monitor-rgb \(version) – full colors and smooth text on external monitors

  monitor-rgb                   turns on both: full-range RGB (no HDR) and smooth text
  monitor-rgb color             colors only
  monitor-rgb text              smooth text only
  monitor-rgb status            shows the current settings, changes nothing
  monitor-rgb undo              brings back the settings from before the first run
  monitor-rgb update            downloads a new version
  monitor-rgb autoupdate on     updates itself once a day (off to stop)
""")

let arguments = Array(CommandLine.arguments.dropFirst())
switch (arguments.first ?? "", arguments.dropFirst().first) {
case ("", nil): apply(text: true, color: true)
case ("color", nil), ("barvy", nil), ("rgb", nil): apply(text: false, color: true)
case ("text", nil), ("pismo", nil): apply(text: true, color: false)
case ("status", nil), ("stav", nil): status()
case ("undo", nil), ("zpet", nil): undo()
case ("update", nil), ("aktualizuj", nil): update()
case ("autoupdate", "on"): autoUpdate(true)
case ("autoupdate", "off"): autoUpdate(false)
case ("version", nil), ("--version", nil): print(version)
case ("help", nil), ("--help", nil), ("-h", nil): print(help)
default: fail(t("neznámý příkaz, nápovědu ukáže: monitor-rgb help", "unknown command, for help run: monitor-rgb help"))
}
