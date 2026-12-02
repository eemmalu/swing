import SwiftData
import SwiftUI
import SwingKit

/// The history list, with the Quit button
struct MainWindowView: View {
    @Query private var sessions: [Session]

    var body: some View {
        VStack(spacing: 0) {
            // Re run the code every minute to update the history list
            TimelineView(.everyMinute) { timeline in
                HistoryList(days: dayTotals(for: sessions, now: timeline.date))
            }

            Divider()
            HStack {
                Spacer()
                Button("Quit Swing") { NSApplication.shared.terminate(nil) }
            }
            .padding()
        }
        .frame(minWidth: 400, minHeight: 300)
    }
}

struct HistoryList: View {
    let days: [DayTotals]

    var body: some View {
        if days.isEmpty {
            ContentUnavailableView(
                "No sessions yet",
                systemImage: "calendar",
                description: Text("Start a timer from the menu bar and your days will show up here.")
            )
        } else {
            List(days, id: \.day) { day in
                Section {
                    ForEach(day.categories) { total in
                        CategoryTotalRow(total: total)
                    }
                } header: {
                    HStack {
                        Text(dayTitle(day.day))
                        Spacer()
                        Text(formattedTotal(day.total))
                            .monospacedDigit()
                    }
                    .font(.headline)
                }
            }
        }
    }

    /// "Today", "Yesterday", or the weekday and date, with the year only if it isn't this year
    private func dayTitle(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        if calendar.isDate(day, equalTo: .now, toGranularity: .year) {
            return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide).year())
    }
}

struct CategoryTotalRow: View {
    let total: CategoryTotal

    var body: some View {
        HStack {
            Rectangle()
                .fill(Color(hex: categoryColorHex(total.category)))
                .frame(width: 9, height: 9)
            Text(categoryName(total.category))
            Spacer()
            Text(formattedTotal(total.duration))
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    let container = try! SwingStore.makeContainer(inMemory: true)
    let writing = SwingKit.Category(name: "Writing", colorHex: categoryColors[0])
    container.mainContext.insert(writing)
    let now = Date.now
    container.mainContext.insert(Session(start: now - 3 * 3600, end: now - 3600, category: writing, deviceName: "Mac"))
    container.mainContext.insert(Session(start: now - 26 * 3600, end: now - 25 * 3600, deviceName: "Mac"))
    return MainWindowView()
        .modelContainer(container)
}
