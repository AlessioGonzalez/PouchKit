import Foundation

enum Rule: String, Codable, CaseIterable {
  case native, quit, last
  var label: String {
    switch self {
    case .native: "Cierre habitual"
    case .quit: "Salir de la app"
    case .last: "Última ventana"
    }
  }
  func requestsQuit(windows: Int?, verified: Bool) -> Bool {
    self == .quit || (self == .last && verified && windows == 1)
  }
}

enum ConfigError: LocalizedError {
  case invalid, missing, oversized
  var errorDescription: String? {
    switch self {
    case .invalid: "Ajustes incompatibles o dañados. Recupera una copia válida."
    case .missing: "Todavía no hay una copia anterior."
    case .oversized: "El archivo supera el límite de 1 MB."
    }
  }
}

struct Preferences: Codable, Equatable {
  var version = 2
  var paused = false
  var general: Rule = .quit
  var rules: [String: Rule] = [:]

  var hasActiveRules: Bool { general != .native || rules.values.contains { $0 != .native } }

  func rule(_ id: String) -> Rule {
    guard !paused && accepts(id, []) else { return .native }
    return rules[id.lowercased()] ?? general
  }

  func reason(_ id: String) -> String {
    if paused { return "En pausa" }
    if !accepts(id, []) { return "Protegida" }
    return rules[id.lowercased()] == nil ? "Regla general" : "Regla propia"
  }

  static func validID(_ id: String) -> Bool {
    !id.isEmpty && id.utf8.count <= 255
      && id.utf8.allSatisfy {
        (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0)
          || [45, 46, 95].contains($0)
      }
  }

  private struct Legacy: Decodable {
    let version: Int
    let paused: Bool
    let exclusions: [String]
  }
  static func decode(_ data: Data) throws -> (Preferences, Bool) {
    guard data.count <= 1_000_000 else { throw ConfigError.oversized }
    let decoder = JSONDecoder()
    if let old = try? decoder.decode(Legacy.self, from: data), old.version == 1 {
      guard old.exclusions.count <= 2048, old.exclusions.allSatisfy(validID)
      else { throw ConfigError.invalid }
      var value = Preferences(paused: old.paused)
      for id in old.exclusions { value.rules[id.lowercased()] = .native }
      return (value, true)
    }
    guard var value = try? decoder.decode(Self.self, from: data),
      value.version == 2, value.general != .last, value.rules.count <= 2048
    else { throw ConfigError.invalid }
    var normalized = [String: Rule]()
    for (id, rule) in value.rules {
      guard validID(id), normalized.updateValue(rule, forKey: id.lowercased()) == nil
      else { throw ConfigError.invalid }
    }
    value.rules = normalized
    return (value, false)
  }

  func encoded() throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(self)
    guard try Self.decode(data).0 == self else { throw ConfigError.invalid }
    return data
  }
}

// The backup retains the original bytes, including the previous schema.
struct Store {
  let directory: URL
  var current: URL { directory.appendingPathComponent("preferences.json") }
  var previous: URL { directory.appendingPathComponent("previous.json") }
  func read(_ url: URL) throws -> Data {
    let file = try FileHandle(forReadingFrom: url)
    defer { try? file.close() }
    let data = try file.read(upToCount: 1_000_001) ?? Data()
    guard data.count <= 1_000_000 else { throw ConfigError.oversized }
    return data
  }
  func load() throws -> Preferences {
    guard FileManager.default.fileExists(atPath: current.path) else { return Preferences() }
    let (value, legacy) = try Preferences.decode(read(current))
    if legacy { try save(value, backup: true) }
    return value
  }
  func save(_ value: Preferences, backup: Bool) throws {
    let bytes = try value.encoded()
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    if backup {
      let old =
        FileManager.default.fileExists(atPath: current.path)
        ? try read(current) : try Preferences().encoded()
      try old.write(to: previous, options: .atomic)
    }
    try bytes.write(to: current, options: .atomic)
  }
  func restore() throws -> Preferences {
    guard FileManager.default.fileExists(atPath: previous.path) else { throw ConfigError.missing }
    return try Preferences.decode(read(previous)).0
  }
}

struct Calibration: Equatable {
  let id: String
  let pid: Int32
  let launched: Date
  let version: String
  var stage = 0
  static let counts = [2, 1, 2]
  var verified: Bool { stage == Self.counts.count }
  mutating func observe(_ count: Int?) -> Bool {
    guard !verified, count == Self.counts[stage] else {
      stage = 0
      return false
    }
    stage += 1
    return true
  }
}

struct Measures {
  private var samples = [[Int]](repeating: [], count: 4)
  var interruptions = 0
  mutating func add(_ micros: Int, category: Int) {
    if samples[category].count < 1000 { samples[category].append(micros) }
  }
  func summary(_ index: Int) -> String {
    let values = samples[index].sorted()
    guard !values.isEmpty else { return "Sin muestras" }
    let n = values.count
    return "\(n) · p50 \(values[(n-1)/2]) µs · p95 \(values[(95*n-1)/100]) µs"
  }
}
