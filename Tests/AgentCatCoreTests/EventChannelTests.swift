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

@Suite struct ProcessTreeTests {
    @Test func exitedButUncollectedProcessIsDead() throws {
        var child: pid_t = 0
        let arguments: [UnsafeMutablePointer<CChar>?] = [strdup("/bin/sleep"), strdup("30"), nil]
        defer { arguments.forEach { free($0) } }
        #expect(posix_spawn(&child, "/bin/sleep", nil, nil, arguments, nil) == 0)
        #expect(ProcessTree.isAlive(child))
        kill(child, SIGKILL)
        usleep(200_000)
        #expect(!ProcessTree.isAlive(child)) // a zombie until waitpid
        waitpid(child, nil, 0)
        #expect(!ProcessTree.isAlive(child))
        #expect(ProcessTree.isAlive(getpid()))
    }
}
