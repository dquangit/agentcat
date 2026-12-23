import Foundation

/// One year's Lunar New Year or Mid-Autumn Festival, as one of the traditions that keep them.
public struct LunarFestival: Equatable, Sendable {
    public enum Kind: CaseIterable, Sendable {
        case newYear, midAutumn
    }
    public enum Tradition: String, CaseIterable, Sendable {
        case chinese, vietnamese
    }

    public let kind: Kind
    public let tradition: Tradition
    public let year: Int

    public init(_ kind: Kind, _ tradition: Tradition, year: Int) {
        self.kind = kind
        self.tradition = tradition
        self.year = year
    }

    /// Hanoi's midnight comes an hour after Beijing's, so now and then the new moon, and the month with it,
    /// falls on an earlier day there. These are all the years up to 2100. macOS has a Vietnamese calendar
    /// only from version 26.
    private var isADayEarlier: Bool {
        guard tradition == .vietnamese else { return false }
        switch kind {
        case .newYear: return [2030, 2053].contains(year)
        case .midAutumn: return [2034, 2041, 2065, 2080, 2099].contains(year)
        }
    }

    /// When to celebrate. New Year: from ten days before, when people are getting ready for it, to the tenth
    /// day of the year. Mid-Autumn: the week up to the full moon, on the 15th of the eighth month.
    public func days(in zone: TimeZone = .current) -> ClosedRange<Date> {
        var lunar = Calendar(identifier: .chinese), solar = Calendar(identifier: .gregorian)
        lunar.timeZone = zone
        solar.timeZone = zone
        let (month, day, before, after) = kind == .newYear ? (1, 1, 10, 10) : (8, 15, 6, 1)
        // Chinese years count in cycles of 60. Cycle 78 began in 1984.
        let since = year - 1984
        let feast = lunar.date(from: DateComponents(era: 78 + since / 60, year: since % 60 + 1, month: month, day: day, hour: 12))!
        func start(_ offset: Int) -> Date {
            solar.startOfDay(for: solar.date(byAdding: .day, value: offset - (isADayEarlier ? 1 : 0), to: feast)!)
        }
        return start(-before)...start(after).addingTimeInterval(-1)
    }

    /// The one being celebrated at `date`, or else the next to come.
    public static func next(_ kind: Kind, _ tradition: Tradition, at date: Date, in zone: TimeZone = .current) -> LunarFestival {
        var solar = Calendar(identifier: .gregorian)
        solar.timeZone = zone
        let this = LunarFestival(kind, tradition, year: solar.component(.year, from: date))
        return date > this.days(in: zone).upperBound ? LunarFestival(kind, tradition, year: this.year + 1) : this
    }
}
