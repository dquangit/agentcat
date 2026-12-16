import Foundation
import Testing
@testable import AgentCatCore

private func parse(_ json: String, _ agent: Agent = .claude) -> AgentEvent? {
    AgentEvent(agent: agent, hookPayload: Data(json.utf8), pid: 7, time: Date(timeIntervalSince1970: 0))
}

@Suite struct HookPayloadTests {
    @Test func claudeBashTest() {
        let e = parse(#"{"session_id":"s","cwd":"/Users/me/demo","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"swift test"},"agent_id":"sub1"}"#)
        #expect(e == AgentEvent(agent: .claude, sessionID: "s", subagentID: "sub1", kind: .toolStarted,
                                activity: .testing, project: "demo", pid: 7, time: Date(timeIntervalSince1970: 0)))
    }

    @Test func codexPatchAndNullTranscript() {
        let e = parse(#"{"session_id":"s","turn_id":"t","transcript_path":null,"cwd":"/x","model":"m","hook_event_name":"PreToolUse","tool_name":"apply_patch","tool_input":{"command":"*** Begin Patch"}}"#, .codex)
        #expect(e?.activity == .coding && e?.agent == .codex)
    }

    @Test func questionsNeedAttention() {
        #expect(parse(#"{"session_id":"s","hook_event_name":"PreToolUse","tool_name":"AskUserQuestion"}"#)?.kind == .attentionNeeded)
        #expect(parse(#"{"session_id":"s","hook_event_name":"PermissionRequest","tool_name":"Bash"}"#)?.kind == .permissionRequested)
        #expect(parse(#"{"session_id":"s","hook_event_name":"Notification","notification_type":"permission_prompt"}"#)?.kind == .attentionNeeded)
        #expect(parse(#"{"session_id":"s","hook_event_name":"Notification","notification_type":"idle_prompt"}"#)?.kind == .wentIdle)
        #expect(parse(#"{"session_id":"s","hook_event_name":"Notification","notification_type":"auth_success"}"#) == nil)
    }

    @Test(arguments: ["", "not json", "[]", "{}", #"{"session_id":"s"}"#, #"{"session_id":"s","hook_event_name":"Nope"}"#,
                      #"{"session_id":5,"hook_event_name":"Stop"}"#])
    func malformedIsIgnored(_ json: String) { #expect(parse(json) == nil) }

    @Test func wireFormatHoldsNoCommandAndFitsADatagram() throws {
        let long = String(repeating: "secret ", count: 50_000)
        let name = String(repeating: "é", count: 4000)
        let e = try #require(parse(#"{"session_id":"\#(name)","cwd":"/a/\#(name)","agent_id":"\#(name)","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"\#(long)"}}"#))
        let data = try e.encoded()
        #expect(data.count < 2048)
        #expect(!String(decoding: data, as: UTF8.self).contains("secret"))
        #expect(try AgentEvent(encoded: data) == e)
    }
}
