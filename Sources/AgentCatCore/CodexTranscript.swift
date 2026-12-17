import Foundation

/// Reads settings that Codex records in a session's transcript, a JSON Lines file.
public enum CodexTranscript {
    private static let marker = Data(#""type":"turn_context""#.utf8)
    private static let newline = UInt8(ascii: "\n")

    /// Who approves requests in the latest turn: "user", or "auto_review" when a reviewer agent does.
    /// Searches backwards from the end, at most `limit` bytes, since transcripts grow to many megabytes.
    public static func approvalsReviewer(atPath path: String, chunk: Int = 1 << 16, limit: Int = 32 << 20) -> String? {
        guard let file = FileHandle(forReadingAtPath: path), let size = try? file.seekToEnd() else { return nil }
        defer { try? file.close() }
        func read(_ offset: UInt64, _ count: UInt64) -> Data? {
            guard (try? file.seek(toOffset: offset)) != nil else { return nil }
            return try? file.read(upToCount: Int(count))
        }
        let floor = size > UInt64(limit) ? size - UInt64(limit) : 0

        // The last record of the turn's settings. Pieces overlap so the marker can't fall between two.
        var found: UInt64?
        var end = size
        while found == nil, end > floor {
            let start = max(floor, end > UInt64(chunk) ? end - UInt64(chunk) : 0)
            guard let piece = read(start, min(size, end + UInt64(marker.count - 1)) - start) else { return nil }
            found = piece.range(of: marker, options: .backwards).map { start + UInt64($0.lowerBound - piece.startIndex) }
            end = start
        }
        guard let at = found else { return nil }

        // Its line: back to the newline before it, then forward to the one after. These lines are small.
        let longest: UInt64 = 1 << 20
        var lineStart = at
        while lineStart > 0, at - lineStart < longest {
            let start = lineStart > UInt64(chunk) ? lineStart - UInt64(chunk) : 0
            guard let piece = read(start, lineStart - start) else { return nil }
            if let i = piece.lastIndex(of: newline) {
                lineStart = start + UInt64(i - piece.startIndex) + 1
                break
            }
            lineStart = start
        }
        guard let rest = read(lineStart, longest) else { return nil }
        let line = rest.prefix { $0 != newline }
        let record = try? JSONSerialization.jsonObject(with: line) as? [String: Any]
        return (record?["payload"] as? [String: Any])?["approvals_reviewer"] as? String
    }
}
