import Foundation
import SwiftData

public struct CategoryTotal: Identifiable {
    public struct ID: Hashable {
        let day: Date
        let category: PersistentIdentifier?
    }

    public let day: Date
    public let category: Category?
    public let duration: TimeInterval
    public var id: ID { ID(day: day, category: category?.persistentModelID) }
}

public struct DayTotals {
    public let day: Date
    public let categories: [CategoryTotal]
    public var total: TimeInterval { categories.map(\.duration).reduce(0, +) }
}

/// Takes in a list of sessions. Splits each session into day parts, leaving out breaks, 
/// and adds up the worked time per category for each day. A running session counts up to `now`.
/// Returns one `DayTotals` per day that has worked time, newest day first, with categories sorted by most time first.
public func dayTotals(for sessions: [Session], now: Date = .now, calendar: Calendar = .current) -> [DayTotals] {
    var byDay: [Date: [PersistentIdentifier?: CategoryTotal]] = [:] /// {Date -> {Category -> CategoryTotal}}
    for session in sessions {
        let parts = dayParts(
            start: session.start, end: session.end, breaks: session.breaks ?? [], now: now, calendar: calendar
        )
        for part in parts {
            let key = session.category?.persistentModelID
            let previous = byDay[part.day, default: [:]][key]?.duration ?? 0
            byDay[part.day, default: [:]][key] = CategoryTotal(
                day: part.day, category: session.category, duration: previous + part.duration
            )
        }
    }
    return byDay
        .map { day, totals in
            DayTotals(day: day, categories: totals.values.sorted {
                if $0.duration != $1.duration { return $0.duration > $1.duration }
                return categoryName($0.category).localizedStandardCompare(categoryName($1.category)) == .orderedAscending
            })
        }
        .sorted { $0.day > $1.day }
}
