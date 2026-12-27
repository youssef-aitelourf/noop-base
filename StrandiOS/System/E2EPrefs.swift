#if DEBUG
import Foundation

/// Applies Maestro / `simctl launch` `-noop.*` preference overrides and normalizes string bools.
enum E2EPrefs {
  static func applyBeforeFirstRender() {
    applyLaunchArgumentPairs()
    normalizeStringBooleans()
  }

  private static func applyLaunchArgumentPairs() {
    let args = CommandLine.arguments
    var index = 0
    while index < args.count {
      let arg = args[index]
      guard arg.hasPrefix("-noop."), index + 1 < args.count else {
        index += 1
        continue
      }
      let key = String(arg.dropFirst())
      UserDefaults.standard.set(coerce(arg: args[index + 1]), forKey: key)
      index += 2
    }
  }

  /// Maestro writes launch `arguments` as string values; `@AppStorage` bool reads those as `false`.
  private static func normalizeStringBooleans() {
    let defaults = UserDefaults.standard
  defaults: for (key, value) in defaults.dictionaryRepresentation() {
      guard key.hasPrefix("noop.") || key.hasPrefix("-noop.") else { continue }
      let normalizedKey = key.hasPrefix("-") ? String(key.dropFirst()) : key
      if let number = value as? Int {
        switch number {
        case 1: defaults.set(true, forKey: normalizedKey)
        case 0: defaults.set(false, forKey: normalizedKey)
        default: continue defaults
        }
        if normalizedKey != key { defaults.removeObject(forKey: key) }
        continue
      }
      guard let text = value as? String else { continue }
      switch text.uppercased() {
      case "YES", "TRUE", "1":
        defaults.set(true, forKey: normalizedKey)
        if normalizedKey != key { defaults.removeObject(forKey: key) }
      case "NO", "FALSE", "0":
        defaults.set(false, forKey: normalizedKey)
        if normalizedKey != key { defaults.removeObject(forKey: key) }
      default:
        continue defaults
      }
    }
  }

  private static func coerce(arg raw: String) -> Any {
    switch raw.uppercased() {
    case "YES", "TRUE", "1": return true
    case "NO", "FALSE", "0": return false
    default:
      if let integer = Int(raw) { return integer }
      if let decimal = Double(raw), raw.contains(".") { return decimal }
      return raw
    }
  }
}

enum E2EPrefsEarlyBoot {
  static let applied: Void = E2EPrefs.applyBeforeFirstRender()
}
#endif