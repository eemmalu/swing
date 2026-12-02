import Foundation
import SwiftData
import Testing
import SwingKit

struct DayTotalsTests {
    let context: ModelContext
    let calendar = DayPartsTests.calendar(timeZone: "Europe/London")
    let hour: TimeInterval = 3600

    init() throws {
        context = ModelContext(try SwingStore.makeContainer(inMemory: true))
    }

    func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    @discardableResult
    func session(_ start: Date, _ end: Date?, _ category: SwingKit.Category? = nil, breaks: [SessionBreak] = []) -> Session {
        let session = Session(start: start, end: end, category: category, deviceName: "Test Mac")
        context.insert(session)
        session.breaks = breaks
        return session
    }

    func category(_ name: String) -> SwingKit.Category {
        let category = Category(name: name)
        context.insert(category)
        return category
    }

    func allSessions() throws -> [Session] {
        try context.save()
        return try context.fetch(FetchDescriptor<Session>())
    }

    func totals(now: Date? = nil) throws -> [DayTotals] {
        dayTotals(for: try allSessions(), now: now ?? date(2026, 6, 1), calendar: calendar)
    }

    @Test func noSessionsGivesNoDays() throws {
        #expect(try totals().isEmpty)
    }

    @Test func sessionsInTheSameCategoryAndDayAreAddedUp() throws {
        let writing = category("Writing")
        session(date(2026, 5, 4, 9), date(2026, 5, 4, 10), writing)
        session(date(2026, 5, 4, 14), date(2026, 5, 4, 14, 30), writing)

        let days = try totals()
        #expect(days.map(\.day) == [date(2026, 5, 4)])
        #expect(days[0].categories.map(\.category) == [writing])
        #expect(days[0].categories.map(\.duration) == [1.5 * hour])
        #expect(days[0].total == 1.5 * hour)
    }

    @Test func sameCategoryOnDifferentDaysHasDifferentIDs() throws {
        session(date(2026, 5, 4, 9), date(2026, 5, 4, 10))
        session(date(2026, 5, 5, 9), date(2026, 5, 5, 10))

        let days = try totals()
        #expect(days.map { $0.categories[0].day } == [date(2026, 5, 5), date(2026, 5, 4)])
        #expect(days[0].categories[0].id != days[1].categories[0].id)
    }

    @Test func categoriesAreSortedByMostTimeFirst() throws {
        let writing = category("Writing")
        let email = category("Email")
        session(date(2026, 5, 4, 9), date(2026, 5, 4, 9, 30), email)
        session(date(2026, 5, 4, 10), date(2026, 5, 4, 12), writing)
        session(date(2026, 5, 4, 13), date(2026, 5, 4, 14))

        let day = try #require(try totals().first)
        #expect(day.categories.map { categoryName($0.category) } == ["Writing", "General", "Email"])
        #expect(day.categories.map(\.duration) == [2 * hour, hour, 0.5 * hour])
        #expect(day.total == 3.5 * hour)
    }

    @Test func equalTimesAreSortedByName() throws {
        session(date(2026, 5, 4, 9), date(2026, 5, 4, 10), category("Writing"))
        session(date(2026, 5, 4, 10), date(2026, 5, 4, 11), category("Email"))
        session(date(2026, 5, 4, 11), date(2026, 5, 4, 12))

        let day = try #require(try totals().first)
        #expect(day.categories.map { categoryName($0.category) } == ["Email", "General", "Writing"])
    }

    @Test func daysAreNewestFirst() throws {
        session(date(2026, 5, 2, 9), date(2026, 5, 2, 10))
        session(date(2026, 5, 4, 9), date(2026, 5, 4, 10))
        session(date(2026, 5, 3, 9), date(2026, 5, 3, 10))

        #expect(try totals().map(\.day) == [date(2026, 5, 4), date(2026, 5, 3), date(2026, 5, 2)])
    }

    @Test func sessionCrossingMidnightCountsOnBothDays() throws {
        session(date(2026, 5, 4, 23), date(2026, 5, 5, 1, 30))

        let days = try totals()
        #expect(days.map(\.day) == [date(2026, 5, 5), date(2026, 5, 4)])
        #expect(days.map(\.total) == [1.5 * hour, hour])
    }

    @Test func breaksAreLeftOut() throws {
        session(date(2026, 5, 4, 9), date(2026, 5, 4, 12), breaks: [
            SessionBreak(start: date(2026, 5, 4, 10), end: date(2026, 5, 4, 11)),
        ])

        #expect(try totals().first?.total == 2 * hour)
    }

    @Test func runningSessionCountsUpToNow() throws {
        session(date(2026, 5, 4, 9), nil as Date?)

        #expect(try totals(now: date(2026, 5, 4, 9, 45)).first?.total == 0.75 * hour)
    }

    @Test func emptySessionsAreLeftOut() throws {
        session(date(2026, 5, 4, 9), date(2026, 5, 4, 9))

        #expect(try totals().isEmpty)
    }
}
