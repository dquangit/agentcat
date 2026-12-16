import Foundation

public enum ToolKind: Equatable, Sendable {
    case activity(Activity)
    case asksUser
}

/// Decides which activity a tool call or shell command represents.
public enum ActivityClassifier {
    public static func classify(tool: String, command: String?) -> ToolKind {
        switch tool {
        case "AskUserQuestion", "ExitPlanMode", "request_user_input":
            return .asksUser
        case "Edit", "Write", "MultiEdit", "NotebookEdit", "apply_patch":
            return .activity(.coding)
        case "Read", "Grep", "Glob", "LS", "LSP", "NotebookRead", "WebFetch", "WebSearch", "ToolSearch",
             "web_search", "view_image":
            return .activity(.reading)
        case "Bash", "PowerShell", "shell", "local_shell", "exec_command":
            return .activity(classify(command: command ?? ""))
        case _ where tool.hasPrefix("mcp__"):
            let name = tool.components(separatedBy: "__").last ?? ""
            let words = Set(name.lowercased().split { !$0.isLetter }.map(String.init))
            if !words.isDisjoint(with: ["test", "tests"]) { return .activity(.testing) }
            let reading: Set = ["get", "list", "read", "search", "fetch", "find", "query", "view"]
            return .activity(words.isDisjoint(with: reading) ? .coding : .reading)
        default:
            return .activity(.thinking) // subagents, plans, to-do lists, skills
        }
    }

    public static func classify(command: String) -> Activity { classify(command: command, depth: 0) }

    private static func classify(command: String, depth: Int) -> Activity {
        var result = Activity.thinking
        for segment in ShellParser.segments(of: command) {
            switch classify(segment, depth: depth) {
            case .testing: return .testing
            case .coding: result = .coding
            case .reading where result == .thinking: result = .reading
            default: break
            }
        }
        return result
    }

    // MARK: One simple command

    private static func classify(_ segment: ShellSegment, depth: Int) -> Activity {
        let words = strippingWrappers(segment.words)
        guard let first = words.first else { return segment.writesFile ? .coding : .thinking }
        let name = (first as NSString).lastPathComponent
        let args = Array(words.dropFirst())

        if ["sh", "bash", "zsh"].contains(name), depth < 3 {
            if let flag = args.firstIndex(where: { $0.hasPrefix("-") && $0.hasSuffix("c") }), flag + 1 < args.count {
                return classify(command: args[flag + 1], depth: depth + 1)
            }
            if let script = args.first(where: { !$0.hasPrefix("-") }) {
                return isTestScript(script) ? .testing : .coding
            }
        }
        if isTest(first, name: name, args: args) { return .testing }
        if segment.writesFile { return .coding }
        if neutral.contains(name) { return .thinking }
        return isReading(name, args: args) ? .reading : .coding
    }

    private static let neutral: Set = [
        "cd", "echo", "printf", "true", "false", "export", "set", "source", ".", "sleep", "test", "[", "[[",
        "wait", "fi", "done", "esac", "exit", "pushd", "popd", "for", "case",
    ]
    private static let readers: Set = [
        "cat", "ls", "rg", "grep", "egrep", "fgrep", "find", "fd", "head", "tail", "less", "more", "awk", "wc", "tree",
        "stat", "file", "jq", "bat", "pwd", "which", "diff", "sort", "uniq", "nl", "cut", "du", "df", "ps", "curl", "man",
    ]
    private static let gitReaders: Set = [
        "log", "diff", "show", "status", "blame", "grep", "ls-files", "rev-parse", "describe", "reflog",
    ]

    private static func isReading(_ name: String, args: [String]) -> Bool {
        switch name {
        case "sed": return !args.contains { $0.hasPrefix("-i") || $0 == "--in-place" }
        case "git":
            var rest = args[...]
            while let flag = rest.first, flag.hasPrefix("-") {
                rest = rest.dropFirst(["-C", "-c"].contains(flag) ? 2 : 1)
            }
            return rest.first.map(gitReaders.contains) ?? false
        default: return readers.contains(name)
        }
    }

    // MARK: Tests

    private static let testRunners: Set = [
        "pytest", "py.test", "jest", "vitest", "rspec", "phpunit", "ctest", "tox", "nosetests", "mocha", "ava", "karma", "bats",
    ]

    private static func isTest(_ path: String, name: String, args: [String]) -> Bool {
        if testRunners.contains(name) { return true }
        let plain = args.filter { !$0.hasPrefix("-") }
        switch name {
        case "xcodebuild": return args.contains("test") || args.contains("test-without-building")
        case "swift", "go", "playwright", "maestro", "detox", "patrol", "deno", "dotnet", "bazel", "mix", "zig":
            return plain.first == "test"
        case "flutter", "dart", "very_good": return plain.first == "test" || plain.first == "drive"
        case "cargo": return ["test", "t", "nextest"].contains(plain.first)
        case "cypress": return plain.first == "run"
        case "node": return args.contains("--test")
        case "python", "python3":
            if let m = args.firstIndex(of: "-m"), m + 1 < args.count { return ["pytest", "unittest"].contains(args[m + 1]) }
            return plain.first.map(isTestScript) ?? false || plain.dropFirst().first == "test"
        case "npm", "pnpm", "yarn", "bun":
            let installers: Set = ["install", "i", "add", "remove", "uninstall", "why", "info", "view", "update", "up"]
            if let verb = plain.first, installers.contains(verb) { return false }
            return plain.first == "t" || plain.contains(where: isTestTask)
        case "make", "just", "task", "gradle", "gradlew", "mvn", "mvnw", "rake", "rails", "fastlane", "melos", "tuist",
             "composer", "php", "sbt", "lein", "stack", "cabal":
            return plain.contains { isTestTask($0) || (name == "fastlane" && $0 == "scan") }
        default: return path.contains("/") && isTestScript(path)
        }
    }

    /// `test`, `test:unit`, `unit:test`, `:app:testDebugUnitTest`, `test-ios`
    private static func isTestTask(_ word: String) -> Bool {
        guard !word.contains("/") else { return false }
        return word.split(separator: ":").contains { part in
            let part = part.lowercased()
            return part.hasPrefix("test") || part.hasSuffix("test") || part.hasSuffix("tests")
        }
    }

    /// `scripts/run_tests.sh`, `test_login.py`
    private static func isTestScript(_ path: String) -> Bool {
        let stem = ((path as NSString).lastPathComponent as NSString).deletingPathExtension.lowercased()
        return stem.split { !$0.isLetter }.contains { $0 == "test" || $0 == "tests" }
    }

    // MARK: Wrappers

    private static let keywords: Set = ["if", "then", "else", "elif", "do", "while", "until", "!", "{", "("]
    private static let wrappers: Set = [
        "sudo", "time", "env", "nohup", "command", "exec", "xcrun", "npx", "bunx", "pnpx", "fvm", "caffeinate", "timeout",
        "gtimeout", "arch", "nice",
    ]
    private static let pairedWrappers: [String: Set<String>] = [
        "pnpm": ["exec", "dlx"], "yarn": ["dlx", "exec"], "npm": ["exec"], "bundle": ["exec"], "mise": ["exec", "x"],
        "poetry": ["run"], "uv": ["run"], "pipenv": ["run"], "bun": ["x"],
    ]

    private static func strippingWrappers(_ words: [String]) -> [String] {
        var rest = words[...]
        while let word = rest.first {
            if keywords.contains(word) || isAssignment(word) {
                rest = rest.dropFirst()
            } else if wrappers.contains(word) {
                rest = rest.dropFirst().drop { $0.hasPrefix("-") || $0.first?.isNumber == true }
            } else if let second = rest.dropFirst().first, pairedWrappers[word]?.contains(second) == true {
                rest = rest.dropFirst(2).drop { $0.hasPrefix("-") }
            } else {
                break
            }
        }
        return Array(rest)
    }

    private static func isAssignment(_ word: String) -> Bool {
        guard let equals = word.firstIndex(of: "="), equals != word.startIndex, word.first?.isNumber == false else { return false }
        return word[..<equals].allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
    }
}
