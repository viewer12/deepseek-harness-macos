import Foundation
@testable import DSHAppLib

private func withTemporaryDirectory(_ body: (URL) throws -> Void) throws {
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent("dsh-local-runtime-tests-\(UUID().uuidString)", isDirectory: true)
  try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
  defer { try? FileManager.default.removeItem(at: directory) }
  try body(directory)
}

private func testResolverUsesExplicitExecutable() throws {
  let installation = try DSHExecutableResolver.resolve(environment: ["DSH_EXECUTABLE": "/bin/sh", "PATH": "/usr/bin:/bin"])
  try expectEqual(installation.executable.path, "/bin/sh")
  try expect(installation.searchPath.split(separator: ":").contains("/bin"))
}

private func testResolverFindsExecutableOnSuppliedPath() throws {
  try withTemporaryDirectory { directory in
    let executable = directory.appendingPathComponent("dsh")
    try "#!/bin/sh\nexit 0\n".write(to: executable, atomically: true, encoding: .utf8)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: executable.path)
    let installation = try DSHExecutableResolver.resolve(environment: ["PATH": directory.path])
    try expectEqual(installation.executable.path, executable.path)
    try expectEqual(installation.searchPath.split(separator: ":").first.map(String.init), directory.path)
  }
}

private func testResolverRejectsInvalidOverride() throws {
  do {
    _ = try DSHExecutableResolver.resolve(environment: ["DSH_EXECUTABLE": "/definitely/missing/dsh"])
    throw TestFailure.message("invalid DSH_EXECUTABLE should fail")
  } catch DSHLocalRuntimeError.invalidOverride(let path) {
    try expectEqual(path, "/definitely/missing/dsh")
  }
}

private func testMigrationRemovesEveryManagedRelayBlock() throws {
  try withTemporaryDirectory { directory in
    let patch = directory.appendingPathComponent("cordis.patch.yml")
    let marker = """
    # --- dsh-tool-session-relay: begin (managed by DeepSeek Harness settings, do not edit by hand) ---
    - insert:
        - id: tool-session-relay
    # --- dsh-tool-session-relay: end ---
    """
    try "before: true\n\(marker)\nmiddle: kept\n\(marker)\nafter: true\n".write(to: patch, atomically: true, encoding: .utf8)
    try DSHLegacyRuntimeMigration.removeBundledSessionRelay(from: directory)
    let result = try String(contentsOf: patch, encoding: .utf8)
    try expect(result.contains("before: true"))
    try expect(result.contains("middle: kept"))
    try expect(result.contains("after: true"))
    try expect(!result.contains("dsh-tool-session-relay"))
    try expect(!result.contains("tool-session-relay"))
  }
}

let dshLocalRuntimeTests: [NamedTest] = [
  ("local runtime uses DSH_EXECUTABLE", testResolverUsesExplicitExecutable),
  ("local runtime searches supplied PATH", testResolverFindsExecutableOnSuppliedPath),
  ("local runtime rejects invalid override", testResolverRejectsInvalidOverride),
  ("local runtime removes legacy relay blocks", testMigrationRemovesEveryManagedRelayBlock),
]
