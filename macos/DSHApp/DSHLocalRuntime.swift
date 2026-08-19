import Foundation

struct DSHLocalInstallation {
  let executable: URL
  let searchPath: String
}

enum DSHLocalRuntimeError: LocalizedError {
  case invalidOverride(String)
  case notFound
  case timedOut
  case exited(Int32, String)

  var errorDescription: String? {
    switch self {
    case .invalidOverride(let path):
      return "DSH_EXECUTABLE 指向的文件不可执行：\(path)"
    case .notFound:
      return "未找到本机 DSH。请先运行 npm install -g @deepseek-ai/dsh，或用 DSH_EXECUTABLE 指定 dsh 可执行文件。"
    case .timedOut:
      return "本机 DSH Host 在 20 秒内未完成启动。请先在终端确认 dsh web 可正常运行，再重试。"
    case .exited(let status, let output):
      let detail = output.trimmingCharacters(in: .whitespacesAndNewlines)
      return detail.isEmpty ? "本机 DSH Host 已退出（状态码 \(status)）。" : "本机 DSH Host 已退出（状态码 \(status)）：\(detail)"
    }
  }
}

enum DSHExecutableResolver {
  static func resolve(
    environment: [String: String] = ProcessInfo.processInfo.environment,
    homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
    fileManager: FileManager = .default
  ) throws -> DSHLocalInstallation {
    if let rawOverride = environment["DSH_EXECUTABLE"], !rawOverride.isEmpty {
      let path = expand(rawOverride, homeDirectory: homeDirectory)
      guard fileManager.isExecutableFile(atPath: path) else { throw DSHLocalRuntimeError.invalidOverride(path) }
      let executable = URL(fileURLWithPath: path).standardizedFileURL
      return DSHLocalInstallation(executable: executable, searchPath: searchPath(executable: executable, environment: environment, homeDirectory: homeDirectory, fileManager: fileManager))
    }

    let directories = candidateDirectories(environment: environment, homeDirectory: homeDirectory, fileManager: fileManager)
    for directory in directories {
      let executable = directory.appendingPathComponent("dsh").standardizedFileURL
      if fileManager.isExecutableFile(atPath: executable.path) {
        let orderedDirectories = unique([executable.deletingLastPathComponent()] + directories)
        return DSHLocalInstallation(executable: executable, searchPath: joinedPath(orderedDirectories))
      }
    }
    throw DSHLocalRuntimeError.notFound
  }

  private static func searchPath(executable: URL, environment: [String: String], homeDirectory: URL, fileManager: FileManager) -> String {
    unique([executable.deletingLastPathComponent()] + candidateDirectories(environment: environment, homeDirectory: homeDirectory, fileManager: fileManager)).map(\.path).joined(separator: ":")
  }

  private static func candidateDirectories(environment: [String: String], homeDirectory: URL, fileManager: FileManager) -> [URL] {
    let pathDirectories = (environment["PATH"] ?? "").split(separator: ":").map { URL(fileURLWithPath: String($0), isDirectory: true) }
    let fixed = [
      "/opt/homebrew/bin", "/usr/local/bin", "/opt/local/bin", "/run/current-system/sw/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin",
      ".local/bin", ".npm-global/bin", ".volta/bin", ".bun/bin", "Library/pnpm",
      ".local/share/pnpm", ".asdf/shims", ".local/share/mise/shims", ".nix-profile/bin"
    ].map { path -> URL in
      path.hasPrefix("/") ? URL(fileURLWithPath: path, isDirectory: true) : homeDirectory.appendingPathComponent(path, isDirectory: true)
    }
    let versionedRoots = [
      homeDirectory.appendingPathComponent(".nvm/versions/node", isDirectory: true),
      homeDirectory.appendingPathComponent(".local/share/fnm/node-versions", isDirectory: true)
    ]
    var versioned: [URL] = []
    for root in versionedRoots {
      let children = (try? fileManager.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
      for child in children.sorted(by: { $0.lastPathComponent > $1.lastPathComponent }) {
        versioned.append(root.lastPathComponent == "node-versions" ? child.appendingPathComponent("installation/bin", isDirectory: true) : child.appendingPathComponent("bin", isDirectory: true))
      }
    }
    return unique(pathDirectories + fixed + versioned)
  }

  private static func expand(_ path: String, homeDirectory: URL) -> String {
    if path == "~" { return homeDirectory.path }
    if path.hasPrefix("~/") { return homeDirectory.appendingPathComponent(String(path.dropFirst(2))).path }
    return path
  }

  private static func unique(_ directories: [URL]) -> [URL] {
    var seen = Set<String>()
    return directories.filter { seen.insert($0.standardizedFileURL.path).inserted }
  }

  private static func joinedPath(_ directories: [URL]) -> String { directories.map(\.path).joined(separator: ":") }
}

enum DSHLegacyRuntimeMigration {
  private static let beginMarker = "# --- dsh-tool-session-relay: begin (managed by DeepSeek Harness settings, do not edit by hand) ---"
  private static let endMarker = "# --- dsh-tool-session-relay: end ---"

  static func removeBundledSessionRelay(from home: URL, fileManager: FileManager = .default) throws {
    let patch = home.appendingPathComponent("cordis.patch.yml")
    guard fileManager.fileExists(atPath: patch.path) else { return }
    var text = try String(contentsOf: patch, encoding: .utf8)
    var changed = false
    while let begin = text.range(of: beginMarker), let end = text.range(of: endMarker, range: begin.upperBound..<text.endIndex) {
      var removalEnd = end.upperBound
      if removalEnd < text.endIndex, text[removalEnd] == "\n" { removalEnd = text.index(after: removalEnd) }
      text.removeSubrange(begin.lowerBound..<removalEnd)
      changed = true
    }
    if changed { try text.write(to: patch, atomically: true, encoding: .utf8) }
  }
}
