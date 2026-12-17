// Runs inside every agent hook, so it must be quick, silent and unable to fail:
// no output, no waiting, always exit 0.
import AgentCatCore
import Foundation

signal(SIGPIPE, SIG_IGN)
if CommandLine.arguments.count > 1,
   let agent = Agent(rawValue: CommandLine.arguments[1]),
   let payload = try? FileHandle.standardInput.readToEnd(),
   let event = AgentEvent(agent: agent, hookPayload: payload, pid: ProcessTree.agentPID(), time: Date(),
                          approvalsReviewer: { CodexTranscript.approvalsReviewer(atPath: $0) }),
   let message = try? event.encoded() {
    EventChannel.send(message)
}
exit(0)
