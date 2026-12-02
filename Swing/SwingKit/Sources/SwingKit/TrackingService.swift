import Foundation
import Observation
import SwiftData

// Creates and manages sessions. Only one session runs at a time
@Observable
public final class TrackingService {
    // The running session, or `nil` when stopped
    public private(set) var current: Session?
    // `nil` means "General"
    public private(set) var selectedCategory: Category?
    public private(set) var nextNote: String?

    public var isRunning: Bool { current != nil }
    public var isPaused: Bool { openBreak != nil }

    // Kept here rather than read from `current.breaks`, so the panel is told when it changes
    private var openBreak: SessionBreak?

    private let context: ModelContext
    private let deviceName: String
    // Function that returns the current date and time
    private let now: () -> Date

    public init(context: ModelContext, deviceName: String, now: @escaping () -> Date = { .now }) throws {
        self.context = context
        self.deviceName = deviceName
        self.now = now
        // Picks up the latest session still running in the store, if any
        current = try runningSessions().max { $0.start < $1.start }
        selectedCategory = current?.category
        openBreak = current?.breaks?.first { $0.end == nil }
    }

    // Ends every running session, then starts a new one in the selected category
    public func start() throws {
        let time = now()
        try endRunningSessions(at: time)
        let session = Session(start: time, category: selectedCategory, note: nextNote, deviceName: deviceName)
        context.insert(session)
        current = session
        openBreak = nil
        nextNote = nil
        try context.save()
    }

    public func stop() throws {
        try endRunningSessions(at: now())
        current = nil
        openBreak = nil
        nextNote = nil
        try context.save()
    }

    // Starts a break in the running session
    public func pause() throws {
        guard let current: Session, !isPaused else { return }
        let pause = SessionBreak(start: now())
        context.insert(pause)
        pause.session = current
        openBreak = pause
        try context.save()
    }

    public func resume() throws {
        guard let openBreak: SessionBreak else { return }
        openBreak.end = now()
        self.openBreak = nil
        try context.save()
    }

    public func changeCategory(to category: Category?) throws {
        guard category !== selectedCategory else { return }
        selectedCategory = category
        guard let current else { return }
        current.category = category
        try context.save()
    }

    // Sets the running session's note, or the next note while stopped. Text that is empty or only spaces clears it
    public func setNote(_ note: String) throws {
        let note = note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : note
        guard let current else {
            nextNote = note
            return
        }
        current.note = note
        try context.save()
    }

    private func runningSessions() throws -> [Session] {
        try context.fetch(FetchDescriptor<Session>(predicate: #Predicate { $0.end == nil }))
    }

    private func endRunningSessions(at time: Date) throws {
        for session: Session in try runningSessions() {
            for pause: SessionBreak in session.breaks ?? [] where pause.end == nil {
                pause.end = time
            }
            session.end = time
        }
    }
}
