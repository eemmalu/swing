import Foundation
import Observation
import os
import SwiftData
import SwingKit

@Observable
final class PanelState {
    let tracking: TrackingService
    private let context: ModelContext
    private(set) var categories: [SwingKit.Category] = []
    /// The note field's text. Saved a second after typing stops, on Start or Stop, and when the panel closes
    var note: String {
        didSet { if note != oldValue { scheduleNoteSave() } }
    }
    private var pendingNoteSave: Task<Void, Never>?
    private(set) var isAddingCategory: Bool = false
    var newCategoryName = ""
    let storeUnavailable: Bool
    private(set) var saveFailed = false
    private let log = Logger(subsystem: "com.emmalu.Swing", category: "tracking")

    init(tracking: TrackingService, context: ModelContext, storeUnavailable: Bool = false) {
        self.tracking = tracking
        self.context = context
        self.storeUnavailable = storeUnavailable
        note = tracking.current?.note ?? ""
        refreshCategories()
    }

    var problem: String? {
        if storeUnavailable { return "Can't save your session. Try restarting Swing." }
        if saveFailed { return "Couldn't save. Your time may not be kept." }
        return nil
    }

    func start() {
        finishAddingCategory()
        saveNote()
        attemptSave { try tracking.start() }
        showCurrentNote()
    }

    func stop() {
        finishAddingCategory()
        saveNote()
        let session = tracking.current
        if attemptSave({ try tracking.stop() }), let session {
            logStopped(session)
        }
        showCurrentNote()
    }

    func pause() {
        finishAddingCategory()
        attemptSave { try tracking.pause() }
    }

    func resume() {
        finishAddingCategory()
        attemptSave { try tracking.resume() }
    }

    private func logStopped(_ session: Session) {
        let end = session.end ?? .now
        let worked = elapsedTime(start: session.start, end: end, breaks: session.breaks ?? [])
        let length = Duration.seconds(worked).formatted(.time(pattern: .hourMinuteSecond))
        log.notice("""
            Stopped session \(session.id.uuidString, privacy: .public)
              category: \(categoryName(session.category), privacy: .public)
              start: \(session.start.formatted(date: .abbreviated, time: .standard), privacy: .public)
              end: \(end.formatted(date: .abbreviated, time: .standard), privacy: .public)
              length: \(length, privacy: .public)
              breaks: \(session.breaks?.count ?? 0, privacy: .public)
              note: \(session.note ?? "(none)", privacy: .public)
              device: \(session.deviceName, privacy: .public)
            """)
    }

    func changeCategory(to category: SwingKit.Category?) {
        attemptSave { try tracking.changeCategory(to: category) }
    }

    func beginAddingCategory() {
        newCategoryName = ""
        isAddingCategory = true
    }

    /// Adds the typed category and selects it, if the field is open and not blank
    func finishAddingCategory() {
        guard isAddingCategory else { return }
        isAddingCategory = false
        addCategory(named: newCategoryName)
    }

    func cancelAddingCategory() {
        isAddingCategory = false
    }

    /// Saves the note and any category being added
    func finishEditing() {
        finishAddingCategory()
        saveNote()
    }

    private func addCategory(named name: String) {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        var category: SwingKit.Category?
        guard attemptSave({ category = try SwingKit.addCategory(named: name, in: context) }) else { return }
        refreshCategories()
        changeCategory(to: category)
    }

    func refreshCategories() {
        do {
            categories = try unarchivedCategories(in: context)
        } catch {
            log.error("Couldn't load categories: \(error, privacy: .public)")
        }
    }

    func saveNote() {
        pendingNoteSave?.cancel()
        attemptSave { try tracking.setNote(note) }
    }

    /// Shows the running session's note in the field, without saving it again
    private func showCurrentNote() {
        note = tracking.current?.note ?? ""
        pendingNoteSave?.cancel()
    }

    private func scheduleNoteSave() {
        pendingNoteSave?.cancel()
        pendingNoteSave = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.saveNote()
        }
    }

    @discardableResult
    private func attemptSave(_ action: () throws -> Void) -> Bool {
        do {
            try action()
            saveFailed = false
            return true
        } catch {
            log.error("Save failed: \(error, privacy: .public)")
            saveFailed = true
            return false
        }
    }
}
