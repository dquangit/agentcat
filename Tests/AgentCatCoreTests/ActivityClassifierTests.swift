import Testing
@testable import AgentCatCore

@Suite struct ActivityClassifierTests {
    @Test(arguments: [
        "swift test", "xcrun swift test --filter Foo", "cd app && flutter test",
        "xcodebuild -scheme App -destination 'platform=iOS Simulator' test",
        "xcodebuild test-without-building -scheme App | xcbeautify",
        "npm test", "npm run test:unit", "pnpm --filter web test", "yarn test", "npx jest src/a.test.ts",
        "CI=1 npx vitest run", "pytest -q", "python3 -m pytest tests", "uv run pytest", "go test ./...",
        "cargo nextest run", "./gradlew :app:testDebugUnitTest", "bundle exec rspec", "make test",
        "./scripts/test.sh", "bash scripts/run_tests.sh", "bash -lc 'cd x && swift test'",
        "timeout 60 swift test 2>&1 | tail -5", "fvm flutter test", "npx playwright test",
        "if true; then swift test; fi",
    ])
    func testCommands(_ command: String) {
        #expect(ActivityClassifier.classify(command: command) == .testing)
    }

    @Test(arguments: [
        "git commit -m \"fix swift test\"", "git commit -m 'a && swift test'", "npm install jest", "swift build",
        "xcodebuild -scheme AppTests build", "git push", "mkdir -p tests", "sed -i '' s/a/b/ test.swift",
        "cat > test.sh <<'EOF'\nswift test\nEOF", "npx playwright install", "rm -rf build", "echo hi > a.txt",
    ])
    func codingCommands(_ command: String) {
        #expect(ActivityClassifier.classify(command: command) == .coding)
    }

    @Test(arguments: [
        "ls -la", "cat a.swift", "rg 'swift test' Sources", "grep -rn \"npm test\" . | head", "git status",
        "git -C /tmp log --oneline", "sed -n 1,20p test.swift", "cd x && cat test.sh", "find . -name '*.swift' 2>/dev/null",
        "cat a 2>&1",
    ])
    func readingCommands(_ command: String) {
        #expect(ActivityClassifier.classify(command: command) == .reading)
    }

    @Test(arguments: ["", "sleep 5", "cd foo", "test -f a", "'unterminated"])
    func oddCommandsDoNotCrash(_ command: String) {
        #expect(ActivityClassifier.classify(command: command) != .testing)
    }

    @Test func tools() {
        #expect(ActivityClassifier.classify(tool: "Edit", command: nil) == .activity(.coding))
        #expect(ActivityClassifier.classify(tool: "apply_patch", command: "*** swift test") == .activity(.coding))
        #expect(ActivityClassifier.classify(tool: "Read", command: nil) == .activity(.reading))
        #expect(ActivityClassifier.classify(tool: "Bash", command: "swift test") == .activity(.testing))
        #expect(ActivityClassifier.classify(tool: "Agent", command: nil) == .activity(.thinking))
        #expect(ActivityClassifier.classify(tool: "mcp__XcodeBuildMCP__test_sim", command: nil) == .activity(.testing))
        #expect(ActivityClassifier.classify(tool: "mcp__linear__get_issue", command: nil) == .activity(.reading))
        #expect(ActivityClassifier.classify(tool: "AskUserQuestion", command: nil) == .asksUser)
        #expect(ActivityClassifier.classify(tool: "ExitPlanMode", command: nil) == .asksUser)
    }
}
