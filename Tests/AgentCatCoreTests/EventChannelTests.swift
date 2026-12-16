import Foundation
import Testing
@testable import AgentCatCore

@Suite struct EventChannelTests {
    @Test func deliversInOrderAndSkipsGarbage() throws {
        let path = "/tmp/agentcat-test-\(getpid()).sock"
        defer { unlink(path) }
        EventChannel.send(Data("nobody listening".utf8), to: path)
        let fd = try #require(EventChannel.listen(at: path))
        defer { close(fd) }
        let sent = (0..<200).map {
            AgentEvent(agent: .codex, sessionID: "\($0)", kind: .toolStarted, activity: .coding,
                       time: Date(timeIntervalSince1970: Double($0)))
        }
        EventChannel.send(Data("garbage".utf8), to: path)
        for event in sent { EventChannel.send(try event.encoded(), to: path) }
        #expect(EventChannel.drain(fd) == sent)
    }
}
