import Foundation

public enum Agent: String, Codable, Sendable {
    case claude, codex
}

/// What an agent is busy with, as far as the cat is concerned.
public enum Activity: String, Codable, Sendable, CaseIterable {
    case thinking, reading, coding, testing
}

public enum EventKind: String, Codable, Sendable {
    case sessionStarted, sessionEnded
    case promptSubmitted, turnFinished, turnFailed, interrupted, wentIdle
    case toolStarted, toolFinished
    /// A permission decision is pending; it may still be answered automatically.
    case permissionRequested
    /// The agent is definitely blocked on the user.
    case attentionNeeded
    case subagentStarted, subagentStopped
}

/// The only data that travels from the hook helper to the app. Prompts, commands and
/// file contents are deliberately absent.
public struct AgentEvent: Codable, Equatable, Sendable {
    public var agent: Agent
    public var sessionID: String
    public var subagentID: String?
    public var kind: EventKind
    public var activity: Activity?
    public var project: String?
    public var pid: Int32?
    public var time: Date

    public init(agent: Agent, sessionID: String, subagentID: String? = nil, kind: EventKind,
                activity: Activity? = nil, project: String? = nil, pid: Int32? = nil, time: Date) {
        self.agent = agent
        self.sessionID = sessionID
        self.subagentID = subagentID
        self.kind = kind
        self.activity = activity
        self.project = project
        self.pid = pid
        self.time = time
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }
    public init(encoded data: Data) throws { self = try JSONDecoder().decode(Self.self, from: data) }
}

// MARK: - Hook payloads

extension AgentEvent {
    /// Builds an event from the JSON that Claude Code or Codex passes to a hook.
    /// Returns nil for anything malformed or irrelevant. `approvalsReviewer` reads a Codex transcript.
    public init?(agent: Agent, hookPayload: Data, pid: Int32?, time: Date,
                 approvalsReviewer: (_ transcriptPath: String) -> String? = { _ in nil }) {
        guard let json = try? JSONSerialization.jsonObject(with: hookPayload) as? [String: Any],
              let sessionID = json["session_id"] as? String,
              let name = json["hook_event_name"] as? String
        else { return nil }

        var activity: Activity?
        let kind: EventKind
        switch name {
        case "SessionStart": kind = .sessionStarted
        case "SessionEnd": kind = .sessionEnded
        case "UserPromptSubmit": kind = .promptSubmitted
        case "PostToolUse", "PostToolUseFailure": kind = .toolFinished
        case "PermissionRequest":
            // With auto-review, Codex hands every request to a reviewer agent and never asks you.
            if agent == .codex, let path = json["transcript_path"] as? String, approvalsReviewer(path) == "auto_review" {
                return nil
            }
            kind = .permissionRequested
        case "SubagentStart": kind = .subagentStarted
        case "SubagentStop": kind = .subagentStopped
        case "Stop": kind = .turnFinished
        case "StopFailure": kind = .turnFailed
        case "Interrupt": kind = .interrupted
        case "PreToolUse":
            let input = json["tool_input"] as? [String: Any]
            let command = input?["command"] as? String
                ?? (input?["command"] as? [String])?.joined(separator: " ")
            switch ActivityClassifier.classify(tool: json["tool_name"] as? String ?? "", command: command) {
            case .asksUser: kind = .attentionNeeded
            case .activity(let value): kind = .toolStarted; activity = value
            }
        case "Notification":
            switch json["notification_type"] as? String {
            case "permission_prompt", "agent_needs_input", "elicitation_dialog", "elicitation_url_dialog":
                kind = .attentionNeeded
            case "idle_prompt": kind = .wentIdle
            default: return nil
            }
        default: return nil
        }

        let project = (json["cwd"] as? String).map { ($0 as NSString).lastPathComponent }
        self.init(
            agent: agent,
            sessionID: Self.clip(sessionID),
            subagentID: (json["agent_id"] as? String).map(Self.clip),
            kind: kind,
            activity: activity,
            project: project.map(Self.clip),
            pid: pid,
            time: time
        )
    }

    /// Keeps the encoded event under macOS's 2048-byte datagram limit.
    private static func clip(_ text: String) -> String {
        var result = ""
        var bytes = 0
        for scalar in text.unicodeScalars {
            // JSON escapes control characters to six bytes and "/" or "\" to two.
            bytes += scalar.value < 0x20 ? 6 : max(2, UTF8.width(scalar))
            if bytes > 400 { break }
            result.unicodeScalars.append(scalar)
        }
        return result
    }
}
