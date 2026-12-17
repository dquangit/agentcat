import Foundation
import Testing
@testable import AgentCatCore

private func turn(_ reviewer: String) -> String {
    #"{"timestamp":"t","type":"turn_context","payload":{"turn_id":"x","approval_policy":"on-request","approvals_reviewer":"\#(reviewer)","cwd":"/w"}}"#
}
private let filler = #"{"timestamp":"t","type":"response_item","payload":{"type":"message","text":"\#(String(repeating: "a", count: 900))"}}"#

private func file(_ lines: [String]) throws -> String {
    let path = FileManager.default.temporaryDirectory.appendingPathComponent("transcript-\(UUID()).jsonl").path
    try (lines.joined(separator: "\n") + "\n").write(toFile: path, atomically: true, encoding: .utf8)
    return path
}

@Suite struct CodexTranscriptTests {
    @Test func latestTurnWins() throws {
        let path = try file([turn("user"), filler, turn("auto_review"), filler])
        #expect(CodexTranscript.approvalsReviewer(atPath: path) == "auto_review")
    }

    @Test func findsATurnFarFromTheEndAndAcrossReadBoundaries() throws {
        // About 2 MB of tool output after the turn began, read back in small pieces.
        let path = try file([turn("user"), turn("auto_review")] + Array(repeating: filler, count: 2200))
        #expect(CodexTranscript.approvalsReviewer(atPath: path, chunk: 1000) == "auto_review")
        #expect(CodexTranscript.approvalsReviewer(atPath: path, chunk: 7) == "auto_review")
    }

    @Test func givesUpPastTheLimit() throws {
        let path = try file([turn("auto_review")] + Array(repeating: filler, count: 50))
        #expect(CodexTranscript.approvalsReviewer(atPath: path, limit: 10_000) == nil)
    }

    @Test func nothingToFind() throws {
        #expect(CodexTranscript.approvalsReviewer(atPath: "/nonexistent/x.jsonl") == nil)
        #expect(CodexTranscript.approvalsReviewer(atPath: try file([filler, filler])) == nil)
        #expect(CodexTranscript.approvalsReviewer(atPath: try file([#"{"type":"turn_context","payload":"#])) == nil)
    }
}

@Suite struct AutoReviewedPermissionTests {
    private func permission(_ agent: Agent, reviewer: String?, path: String? = "/t.jsonl") -> AgentEvent? {
        let transcript = path.map { #""\#($0)""# } ?? "null"
        let json = #"{"session_id":"s","turn_id":"t","transcript_path":\#(transcript),"cwd":"/x","model":"m","permission_mode":"default","hook_event_name":"PermissionRequest","tool_name":"Bash","tool_input":{"command":"mkdir x"}}"#
        return AgentEvent(agent: agent, hookPayload: Data(json.utf8), pid: 7, time: .now,
                          approvalsReviewer: { $0 == "/t.jsonl" ? reviewer : nil })
    }

    @Test func codexAutoReviewNeverWaitsForYou() {
        #expect(permission(.codex, reviewer: "auto_review") == nil)
    }

    @Test func otherwiseAPermissionRequestStillCounts() {
        #expect(permission(.codex, reviewer: "user")?.kind == .permissionRequested)
        #expect(permission(.codex, reviewer: nil)?.kind == .permissionRequested)
        #expect(permission(.codex, reviewer: "auto_review", path: nil)?.kind == .permissionRequested)
        #expect(permission(.claude, reviewer: "auto_review")?.kind == .permissionRequested)
    }
}
