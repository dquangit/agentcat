import Foundation
import Testing
@testable import AgentCatCore

@Suite struct AgentHooksTests {
    @Test func findsOwnHooks() {
        #expect(AgentHooks.areIn(Data(#"{"hooks":{"Stop":[{"hooks":[{"command":"say hi"}]},{"hooks":[{"type":"command","command":"/Users/me/.agentcat/bin/agentcat-hook","args":["claude"]}]}]}}"#.utf8)))
        #expect(AgentHooks.areIn(Data(#"{"hooks":{"Stop":[{"hooks":[{"command":"\"/Users/me/.agentcat/bin/agentcat-hook\" codex"}]}]}}"#.utf8)))
    }

    @Test(arguments: ["", "not json", "[]", "{}", #"{"hooks":{}}"#, #"{"hooks":{"Stop":[{"hooks":[{"command":"say hi"}]}]}}"#,
                      #"{"permissions":{"allow":["Bash(/Users/me/.agentcat/bin/agentcat-hook)"]}}"#])
    func ignoresEverythingElse(json: String) {
        #expect(!AgentHooks.areIn(Data(json.utf8)))
    }

    @Test func followsTheAgentsOwnFolderSettings() {
        #expect(AgentHooks.files(environment: [:], home: "/h") == ["/h/.claude/settings.json", "/h/.codex/hooks.json"])
        #expect(AgentHooks.files(environment: ["CLAUDE_CONFIG_DIR": "/c", "CODEX_HOME": "/x"], home: "/h")
            == ["/c/settings.json", "/x/hooks.json"])
    }
}
