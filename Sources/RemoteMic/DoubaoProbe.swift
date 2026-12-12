import Foundation
import CoreFoundation

/// Optional snapshot of Doubao IME's saved settings. Never writes the live MMKV file.
/// A missing/unknown field is inconclusive. This is not a test of the live event tap.
struct DoubaoProbe: Equatable {
    let globalEnabled: Bool?
    let holdKeyCode: Int?
    let microphoneID: String?
    /// Whether voice shortcuts are enabled and the long-press slot has a key.
    let holdEnabled: Bool?

    static func read() -> DoubaoProbe? {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Application Support/DoubaoIme/.com.apple.xpc.activityd/com.apple.xpc.activity"
        )
        guard let file = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? file.close() }
        // MMKV can leave stale bytes after the logical end. Never scan those for settings.
        guard let header = try? file.read(upToCount: 4), header.count == 4 else { return nil }
        let count = header.reversed().reduce(0) { ($0 << 8) | Int($1) }
        guard count > 0, count <= 2_097_152,
              let payload = try? file.read(upToCount: count), payload.count == count,
              (try? file.seek(toOffset: 0)) != nil,
              (try? file.read(upToCount: 4)) == header else { return nil }
        return decodePayload(payload)
    }

    static func decodePayload(_ bytes: Data) -> DoubaoProbe? {
        var position = bytes.startIndex
        func varint() -> Int? {
            var n = 0
            for shift in stride(from: 0, through: 28, by: 7) {
                guard position < bytes.endIndex else { return nil }
                let b = bytes[position]
                position += 1
                n |= Int(b & 127) << shift
                if b < 128 { return n }
            }
            return nil
        }
        func field() -> Range<Int>? {
            guard let n = varint(), n <= bytes.endIndex - position else { return nil }
            let start = position
            position += n
            return start..<position
        }
        guard varint() != nil else { return nil }
        var active: Range<Int>?
        while position < bytes.endIndex {
            guard let key = field(), let value = field() else { return nil }
            if key.count == 1 && bytes[key.lowerBound] == 0x64 { active = value } // "d"
        }
        guard let active, active.count <= 262144, bytes[active].starts(with: "bplist00".utf8),
              let archive = try? PropertyListSerialization.propertyList(
                from: bytes.subdata(in:active), options: [], format:nil) as? [String:Any],
              archive["$archiver"] as? String == "NSKeyedArchiver",
              let objects = archive["$objects"] as? [Any], objects.count <= 4096,
              let top = archive["$top"] as? [String:Any], let root = top["root"],
              let index = references([root])?.first, objects.indices.contains(index),
              let dict = objects[index] as? [String:Any],
              let rawKeys = dict["NS.keys"] as? [Any], let rawValues = dict["NS.objects"] as? [Any],
              rawKeys.count == rawValues.count, rawKeys.count <= 2048,
              let keys = references(rawKeys), let values = references(rawValues) else { return nil }

        var global: Bool?, code: Int?, mic: String?, enabled: Bool?
        func flag(_ v: Any) -> Bool? {
            guard let n = v as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID() else { return nil }
            return n.boolValue
        }
        for (k,v) in zip(keys,values) {
            guard objects.indices.contains(k), objects.indices.contains(v), let key = objects[k] as? String else { return nil }
            switch key {
            case "isGloableASRShortcutEnable", "isGlobalASRShortcutEnable": global = flag(objects[v])
            case "isStartASRShortcutEnable": enabled = flag(objects[v])
            case "asrLongPressShortcutKeyCode":
                if flag(objects[v]) == nil, let value = objects[v] as? Int, (-1...65535).contains(value) { code = value }
            case "selectedMicrophoneId":
                if let value = objects[v] as? String, value.utf8.count <= 512, !value.isEmpty { mic = value }
            default: break
            }
        }
        guard global != nil || code != nil || mic != nil || enabled != nil else { return nil }
        let hold: Bool? = (enabled == false || code == -1) ? false : (code != nil ? enabled : nil)
        return DoubaoProbe(globalEnabled: global, holdKeyCode: code, microphoneID: mic, holdEnabled: hold)
    }

    /// Foundation exposes keyed archive UIDs as opaque CF types. Read only their public
    /// plist XML form, avoiding NSKeyedUnarchiver, class loading and private APIs.
    private static func references(_ array: [Any]) -> [Int]? {
        guard let xml = try? PropertyListSerialization.data(fromPropertyList: array, format:.xml, options:0),
              let source = String(data:xml, encoding:.utf8), source.contains("<key>CF$UID</key>") else { return nil }
        let safe = source.replacingOccurrences(of:"<key>CF$UID</key>", with:"<key>ref</key>")
        guard let refs = try? PropertyListSerialization.propertyList(
            from:Data(safe.utf8), options:[], format:nil) as? [[String:Int]] else { return nil }
        let result = refs.compactMap { $0["ref"] }
        return result.count == array.count ? result : nil
    }
}
