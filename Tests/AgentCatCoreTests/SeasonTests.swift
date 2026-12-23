import Foundation
import Testing
@testable import AgentCatCore

@Suite struct SeasonTests {
    private func season(_ time: String, zone: String = "GMT") throws -> Season? {
        Season.current(at: try Date(time, strategy: .iso8601), in: try #require(TimeZone(identifier: zone)))
    }

    @Test(arguments: [2026, 2027, 2028]) func comesAndGoesEveryYear(year: Int) throws {
        #expect(try season("\(year)-07-25T12:00:00Z") == nil)
        #expect(try season("\(year)-08-07T23:59:59Z") == nil)
        #expect(try season("\(year)-08-08T00:00:00Z") == .catDay)
        #expect(try season("\(year)-08-09T00:00:00Z") == nil)
        #expect(try season("\(year)-10-24T23:59:59Z") == nil)
        #expect(try season("\(year)-10-25T00:00:00Z") == .halloween)
        #expect(try season("\(year)-10-31T23:59:59Z") == .halloween)
        #expect(try season("\(year)-11-01T00:00:00Z") == nil)
        #expect(try season("\(year)-12-19T23:59:59Z") == nil)
        #expect(try season("\(year)-12-20T00:00:00Z") == .christmas)
        #expect(try season("\(year)-12-31T23:59:59Z") == .christmas)
        #expect(try season("\(year + 1)-01-01T00:00:00Z") == .newYear(year + 1))
        #expect(try season("\(year + 1)-01-03T23:59:59Z") == .newYear(year + 1))
        #expect(try season("\(year + 1)-01-04T00:00:00Z") == nil)
    }

    @Test func followsTheLocalDate() throws {
        #expect(try season("2026-12-19T18:00:00Z", zone: "Asia/Ho_Chi_Minh") == .christmas) // already the 20th there
        #expect(try season("2026-12-31T18:00:00Z", zone: "Asia/Ho_Chi_Minh") == .newYear(2027)) // already January
    }
}
