import Foundation

public enum Agent: String, Codable, Sendable {
    case claude, codex
}

/// What an agent is busy with, as far as the cat is concerned.
public enum Activity: String, Codable, Sendable, CaseIterable {
    case thinking, reading, coding, testing
}
