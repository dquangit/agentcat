import Foundation
import Testing
@testable import AgentCatCore

@Suite struct LunarFestivalTests {
    private func date(_ time: String) throws -> Date { try Date(time, strategy: .iso8601) }
    private let gmt = TimeZone(identifier: "GMT")!

    @Test func runsFromTenDaysBeforeToTheTenthDay() throws {
        for tradition in LunarFestival.Tradition.allCases {
            func season(_ time: String) throws -> Season? { Season.current(at: try date(time), lunar: tradition, in: gmt) }
            #expect(try season("2027-01-26T23:59:59Z") == nil)
            #expect(try season("2027-01-27T00:00:00Z") == .lunar(LunarFestival(.newYear, tradition, year: 2027)))
            #expect(try season("2027-02-15T23:59:58Z") == .lunar(LunarFestival(.newYear, tradition, year: 2027)))
            #expect(try season("2027-02-16T00:00:00Z") == nil)
        }
    }

    @Test func midAutumnRunsForTheWeekUpToTheFullMoon() throws {
        for tradition in LunarFestival.Tradition.allCases {
            func season(_ time: String) throws -> Season? { Season.current(at: try date(time), lunar: tradition, in: gmt) }
            #expect(try season("2027-09-08T23:59:59Z") == nil)
            #expect(try season("2027-09-09T00:00:00Z") == .lunar(LunarFestival(.midAutumn, tradition, year: 2027)))
            #expect(try season("2027-09-15T23:59:58Z") == .lunar(LunarFestival(.midAutumn, tradition, year: 2027)))
            #expect(try season("2027-09-16T00:00:00Z") == nil)
        }
    }

    @Test(arguments: LunarFestival.Kind.allCases, LunarFestival.Tradition.allCases)
    func showsOnAllItsDaysAndNeverMeetsTheOtherSeasons(kind: LunarFestival.Kind, tradition: LunarFestival.Tradition) {
        for year in 2026...2100 {
            let festival = LunarFestival(kind, tradition, year: year), days = festival.days(in: gmt)
            for day in 0..<(kind == .newYear ? 20 : 7) {
                let noon = days.lowerBound + (Double(day) + 0.5) * 86400
                #expect(Season.current(at: noon, lunar: tradition, in: gmt) == .lunar(festival), "\(year) day \(day)")
            }
            #expect(Season.current(at: days.upperBound + 2, lunar: tradition, in: gmt) == nil, "\(year)")
        }
    }

    @Test func staysAwayUnlessChosen() throws {
        #expect(Season.current(at: try date("2027-02-06T12:00:00Z"), in: gmt) == nil)
    }

    @Test func tetCanComeADayEarlier() throws {
        #expect(LunarFestival(.newYear, .chinese, year: 2030).days(in: gmt).lowerBound == (try date("2030-01-24T00:00:00Z")))
        #expect(LunarFestival(.newYear, .vietnamese, year: 2030).days(in: gmt).lowerBound == (try date("2030-01-23T00:00:00Z")))
    }

    @Test func agreesWithTheVietnameseCalendar() throws {
        guard #available(macOS 26, *) else { return }
        var lunar = Calendar(identifier: .vietnamese)
        lunar.timeZone = gmt
        for year in 2026...2100 {
            let first = lunar.dateComponents([.month, .day], from: LunarFestival(.newYear, .vietnamese, year: year).days(in: gmt).lowerBound + 10.5 * 86400)
            #expect(first.month == 1 && first.day == 1, "\(year)")
            let moon = lunar.dateComponents([.month, .day], from: LunarFestival(.midAutumn, .vietnamese, year: year).days(in: gmt).upperBound)
            #expect(moon.month == 8 && moon.day == 15, "\(year)")
        }
    }

    @Test func nextIsThisYearsUntilItEnds() throws {
        #expect(LunarFestival.next(.newYear, .chinese, at: try date("2026-12-23T00:00:00Z"), in: gmt).year == 2027)
        #expect(LunarFestival.next(.newYear, .chinese, at: try date("2027-02-15T12:00:00Z"), in: gmt).year == 2027)
        #expect(LunarFestival.next(.newYear, .chinese, at: try date("2027-02-16T00:00:00Z"), in: gmt).year == 2028)
    }
}
