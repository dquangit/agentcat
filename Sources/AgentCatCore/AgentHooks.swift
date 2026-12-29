import Foundation

/// Looks for the hooks that `scripts/install-hooks.sh` adds to the agents' settings.
public enum AgentHooks {
    /// Whether Claude Code or Codex is set to report to the cat.
    public static var areInstalled: Bool {
        files(environment: ProcessInfo.processInfo.environment, home: NSHomeDirectory())
            .contains { FileManager.default.contents(atPath: $0).map(areIn) ?? false }
    }

    /// The same files as in `scripts/hooks-common.sh`.
    static func files(environment: [String: String], home: String) -> [String] {
        func folder(_ variable: String, _ name: String) -> String {
            environment[variable].flatMap { $0.isEmpty ? nil : $0 } ?? "\(home)/\(name)"
        }
        return [folder("CLAUDE_CONFIG_DIR", ".claude") + "/settings.json", folder("CODEX_HOME", ".codex") + "/hooks.json"]
    }

    static func areIn(_ settings: Data) -> Bool {
        guard let json = try? JSONSerialization.jsonObject(with: settings) as? [String: Any],
              let events = json["hooks"] as? [String: Any] else { return false }
        return events.values.contains { groups in
            (groups as? [[String: Any]] ?? []).contains { group in
                (group["hooks"] as? [[String: Any]] ?? []).contains {
                    ($0["command"] as? String)?.contains("/.agentcat/bin/agentcat-hook") ?? false
                }
            }
        }
    }
}
