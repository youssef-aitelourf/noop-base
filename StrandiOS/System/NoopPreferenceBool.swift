import Foundation

/// Reads `noop.*` boolean preferences written as `Bool`, `Int`, `NSNumber`, or `YES`/`NO` strings.
enum NoopPreferenceBool {
  static func read(_ key: String, default defaultValue: Bool) -> Bool {
    guard let value = UserDefaults.standard.object(forKey: key) else { return defaultValue }
    switch value {
    case let flag as Bool:
      return flag
    case let number as Int:
      return number != 0
    case let number as NSNumber:
      return number.boolValue
    case let text as String:
      switch text.uppercased() {
      case "YES", "TRUE", "1": return true
      case "NO", "FALSE", "0": return false
      default: return defaultValue
      }
    default:
      return UserDefaults.standard.bool(forKey: key)
    }
  }
}