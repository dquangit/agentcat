import Foundation

/// Times of year when the cat dresses up.
public enum Season: Equatable, Sendable {
    /// December 20 to 31.
    case christmas
    /// January 1 to 3, with the year that has just begun.
    case newYear(Int)
    /// August 8, International Cat Day.
    case catDay
    /// October 25 to 31.
    case halloween
    /// Lunar New Year or the Mid-Autumn Festival, for the days either lasts.
    case lunar(LunarFestival)

    /// The season on this Mac's local date, first and last days included. Lunar festivals only count
    /// for a tradition the user has chosen.
    public static func current(at date: Date, lunar: LunarFestival.Tradition? = nil, in zone: TimeZone = .current) -> Season? {
        var calendar = Calendar(identifier: .gregorian) // whatever calendar the Mac is set to show
        calendar.timeZone = zone
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        switch (day.month!, day.day!) {
        case (12, 20...31): return .christmas
        case (1, 1...3): return .newYear(day.year!)
        case (8, 8): return .catDay
        case (10, 25...31): return .halloween
        case (1...3, _), (9...10, _): // the months a lunar festival can reach into
            guard let lunar else { return nil }
            let festival = LunarFestival(day.month! < 9 ? .newYear : .midAutumn, lunar, year: day.year!)
            return festival.days(in: zone).contains(date) ? .lunar(festival) : nil
        default: return nil
        }
    }
}
