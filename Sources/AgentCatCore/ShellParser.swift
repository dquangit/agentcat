struct ShellSegment: Equatable {
    var words: [String] = []
    /// True when output is redirected to a real file (not /dev/null or another stream).
    var writesFile = false
}

/// A small, forgiving shell splitter. It understands quotes, separators, redirects and
/// heredocs well enough to tell which programs a command line runs.
enum ShellParser {
    static func segments(of command: String) -> [ShellSegment] {
        let chars = Array(command.prefix(20_000))
        var segments: [ShellSegment] = []
        var current = ShellSegment()
        var word = ""
        var hasWord = false
        var quote: Character?
        var pendingRedirect = false
        var heredocs: [String] = []
        var i = 0

        func endWord() {
            guard hasWord else { return }
            if pendingRedirect {
                if word != "/dev/null" { current.writesFile = true }
                pendingRedirect = false
            } else {
                current.words.append(word)
            }
            word = ""
            hasWord = false
        }
        func endSegment() {
            endWord()
            pendingRedirect = false
            if !current.words.isEmpty || current.writesFile { segments.append(current) }
            current = ShellSegment()
        }

        while i < chars.count {
            let c = chars[i]
            let next = i + 1 < chars.count ? chars[i + 1] : nil

            if let q = quote {
                if c == q { quote = nil }
                else if c == "\\", q == "\"", let next { word.append(next); i += 1 }
                else { word.append(c) }
                i += 1
                continue
            }

            switch c {
            case "'", "\"":
                quote = c
                hasWord = true
            case "\\":
                if let next, next != "\n" { word.append(next); hasWord = true }
                i += 1
            case " ", "\t", "\r":
                endWord()
            case "#" where !hasWord:
                while i + 1 < chars.count, chars[i + 1] != "\n" { i += 1 }
            case "\n":
                endSegment()
                if !heredocs.isEmpty {
                    i = skipHeredocs(heredocs, in: chars, from: i + 1)
                    heredocs = []
                    continue
                }
            case ";", "|", "(", ")":
                endSegment()
            case "&":
                if next == ">" { endWord() } else { endSegment() }
            case ">":
                if hasWord, word.allSatisfy(\.isNumber) { word = ""; hasWord = false } // "2>"
                endWord()
                if next == ">" || next == "|" { i += 1 }
                if i + 1 < chars.count, chars[i + 1] == "&" { // "2>&1"
                    i += 1
                    while i + 1 < chars.count, chars[i + 1].isNumber || chars[i + 1] == "-" { i += 1 }
                } else {
                    pendingRedirect = true
                }
            case "<":
                endWord()
                if next == "<" {
                    if i + 2 < chars.count, chars[i + 2] == "<" { i += 2; break } // here-string
                    i += 2
                    if i < chars.count, chars[i] == "-" { i += 1 }
                    while i < chars.count, chars[i] == " " { i += 1 }
                    var delimiter = ""
                    while i < chars.count, !" \t\n;|&<>()".contains(chars[i]) {
                        if !"'\"\\".contains(chars[i]) { delimiter.append(chars[i]) }
                        i += 1
                    }
                    if !delimiter.isEmpty { heredocs.append(delimiter) }
                    continue
                }
            default:
                word.append(c)
                hasWord = true
            }
            i += 1
        }
        endSegment()
        return segments
    }

    private static func skipHeredocs(_ delimiters: [String], in chars: [Character], from start: Int) -> Int {
        var i = start
        for delimiter in delimiters {
            while i < chars.count {
                var line = ""
                while i < chars.count, chars[i] != "\n" { line.append(chars[i]); i += 1 }
                i += 1
                if line.drop(while: { $0 == "\t" }) == delimiter { break }
            }
        }
        return i
    }
}
