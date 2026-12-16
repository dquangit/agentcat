import Testing
@testable import AgentCatCore

@Test func activitiesExist() { #expect(Activity.allCases.count == 4) }
