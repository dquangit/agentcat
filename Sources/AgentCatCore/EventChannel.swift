import Darwin
import Foundation

/// A Unix datagram socket between the hook helper and the app.
public enum EventChannel {
    public static var defaultPath: String {
        ProcessInfo.processInfo.environment["AGENTCAT_SOCKET"]
            ?? NSHomeDirectory() + "/.agentcat/cat.sock"
    }

    /// Sends one message without ever blocking. Failures are ignored: no app, no cat.
    public static func send(_ data: Data, to path: String = defaultPath) {
        let fd = socket(AF_UNIX, SOCK_DGRAM, 0)
        guard fd >= 0 else { return }
        defer { close(fd) }
        _ = withAddress(path) { address, length in
            data.withUnsafeBytes { sendto(fd, $0.baseAddress, $0.count, MSG_DONTWAIT, address, length) }
        }
    }

    /// Binds the receiving end, replacing a socket left behind by an earlier run.
    public static func listen(at path: String = defaultPath) -> Int32? {
        let folder = (path as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let fd = socket(AF_UNIX, SOCK_DGRAM, 0)
        guard fd >= 0 else { return nil }
        unlink(path)
        guard withAddress(path, { bind(fd, $0, $1) }) == 0 else { close(fd); return nil }
        chmod(path, 0o600)
        var size: Int32 = 256 * 1024
        setsockopt(fd, SOL_SOCKET, SO_RCVBUF, &size, socklen_t(MemoryLayout<Int32>.size))
        _ = fcntl(fd, F_SETFL, O_NONBLOCK)
        return fd
    }

    /// Reads every waiting message.
    public static func drain(_ fd: Int32) -> [AgentEvent] {
        var events: [AgentEvent] = []
        var buffer = [UInt8](repeating: 0, count: 4096)
        while true {
            let count = recv(fd, &buffer, buffer.count, 0)
            guard count > 0 else { return events }
            if let event = try? AgentEvent(encoded: Data(buffer[..<count])) { events.append(event) }
        }
    }

    private static func withAddress<T>(_ path: String, _ body: (UnsafePointer<sockaddr>, socklen_t) -> T) -> T? {
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let capacity = MemoryLayout.size(ofValue: address.sun_path)
        guard path.utf8.count < capacity else { return nil }
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: path.utf8) }
        return withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { body($0, socklen_t(MemoryLayout<sockaddr_un>.size)) }
        }
    }
}

public enum ProcessTree {
    /// False once a process has exited, even if its parent hasn't collected it yet.
    public static func isAlive(_ pid: Int32) -> Bool {
        if kill(pid, 0) != 0 { return errno == EPERM }
        guard let info = info(pid) else { return false }
        return info.pbi_status != UInt32(SZOMB)
    }

    /// The process that ran the hook, looking past any shell in between.
    public static func agentPID() -> Int32? {
        var pid = getppid()
        for _ in 0..<4 {
            guard pid > 1, let info = info(pid) else { return nil }
            let name = withUnsafeBytes(of: info.pbi_comm) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            guard ["sh", "bash", "zsh", "dash", "fish"].contains(name) else { return pid }
            pid = Int32(info.pbi_ppid)
        }
        return nil
    }

    private static func info(_ pid: Int32) -> proc_bsdinfo? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        return proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size ? info : nil
    }
}
