import SwiftData
import SwiftUI
import SwingKit

/// The menu bar panel's content.
struct PanelView: View {
    let state: PanelState
    let openMainWindow: () -> Void
    /// Called when the content changes height, so the panel can resize
    let contentResized: () -> Void
    @FocusState private var noteFocused: Bool
    @State private var addingCategory = false

    var body: some View {
        @Bindable var state = state

        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                StatusText(session: state.tracking.current, paused: state.tracking.isPaused)

                TimerText(session: state.tracking.current, paused: state.tracking.isPaused)
                    .padding(.top, -2)

                if let problem = state.problem {
                    Text(problem)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.top, 8)
                }

                VStack(alignment: .leading, spacing: 11) {
                    if addingCategory {
                        NewCategoryField(done: finishAddingCategory)
                    } else {
                        CategoryMenu(
                            state: state,
                            addCategory: { addingCategory = true },
                            manageCategories: openMainWindow
                        )
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "pencil")
                            .foregroundStyle(PanelColor.icon)
                            .frame(width: 16)
                        TextField("What are you working on?", text: $state.note)
                            .textFieldStyle(.plain)
                            .focused($noteFocused)
                            .onSubmit { noteFocused = false }
                    }
                }
                .padding(.top, 16)

                HStack(spacing: 8) {
                    if state.tracking.isRunning {
                        Button(state.tracking.isPaused ? "Resume" : "Pause") {
                            noteFocused = false
                            if state.tracking.isPaused { state.resume() } else { state.pause() }
                        }
                        .buttonStyle(PanelButtonStyle(prominent: false))
                    }

                    Button(state.tracking.isRunning ? "Stop" : "Start") {
                        noteFocused = false
                        if state.tracking.isRunning { state.stop() } else { state.start() }
                    }
                    .buttonStyle(PanelButtonStyle())
                    .keyboardShortcut(.defaultAction)
                }
                .padding(.top, 16)
            }
            .padding(EdgeInsets(top: 16, leading: 16, bottom: 14, trailing: 16))

            PanelDivider()
            MomoScene(working: state.tracking.isRunning)
            PanelDivider()

            HStack {
                Button(action: openMainWindow) {
                    HStack(spacing: 6) {
                        Text("Open Swing")
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(PanelColor.icon)
                    }
                }
                .buttonStyle(OutlinedButtonStyle())
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
        }
        .font(.system(size: 14))
        .foregroundStyle(PanelColor.text)
        .frame(width: 296)
        .background {
            PanelColor.background
                .contentShape(Rectangle())
                .onTapGesture { noteFocused = false }
        }
        .onChange(of: state.problem) { contentResized() }
        .onChange(of: addingCategory) { contentResized() }
    }

    /// Handler for when user finishes typing new category. `nil` means the user cancelled
    private func finishAddingCategory(_ name: String?) {
        addingCategory = false
        if let name { state.addCategory(named: name) }
    }
}

private struct PanelDivider: View {
    var body: some View {
        PanelColor.border.frame(height: 1)
    }
}

/// "Paused" while paused, "Since 9:57" while running, otherwise "Not tracking"
private struct StatusText: View {
    let session: Session?
    let paused: Bool

    var body: some View {
        if paused {
            Text("Paused")
        } else if let session {
            Text("Since \(session.start.formatted(date: .omitted, time: .shortened))")
        } else {
            Text("Not tracking")
        }
    }
}

/// Momo working at the laptop, or napping when `working` is false, fading between the two over a second
private struct MomoScene: View {
    let working: Bool

    var body: some View {
        ZStack {
            if working {
                MomoLoop(frames: (1...4).map { "momo-laptop-\($0)" }, frameDuration: 0.75)
                    .transition(.opacity)
            } else {
                MomoLoop(frames: (1...4).map { "momo-nap-2-\($0)" }, frameDuration: 0.75)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 1), value: working)
        .frame(maxWidth: .infinity)
        .frame(height: 182)
        .clipped()
        .accessibilityElement()
        .accessibilityLabel(working ? "Momo working" : "Momo napping")
    }
}

/// Shows `frames` (image names) in a loop, each for `frameDuration` seconds
private struct MomoLoop: View {
    let frames: [String]
    let frameDuration: TimeInterval

    var body: some View {
        TimelineView(.periodic(from: .now, by: frameDuration)) { context in
            let index = Int(context.date.timeIntervalSinceReferenceDate / frameDuration) % frames.count
            Image(frames[index])
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 204, height: 204)
        }
    }
}

private struct CategoryMenu: View {
    let state: PanelState
    let addCategory: () -> Void
    let manageCategories: () -> Void

    var body: some View {
        let selected = state.tracking.selectedCategory

        Menu {
            Picker("Category", selection: Binding(
                get: { state.tracking.selectedCategory },
                set: { state.changeCategory(to: $0) }
            )) {
                item(nil)
                ForEach(state.categories) { item($0) }
            }
            .pickerStyle(.inline)
            .labelsHidden()

            Divider()
            Button("Add new…", action: addCategory)
            Button("Manage categories…", action: manageCategories)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(PanelColor.icon)
                    .frame(width: 16)
                HStack(spacing: 8) {
                    Text(categoryName(selected))
                    Rectangle()
                        .fill(Color(hex: categoryColorHex(selected)))
                        .frame(width: 9, height: 9)
                }
            }
            .foregroundStyle(PanelColor.text)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel("Category: \(categoryName(selected))")
    }

    private func item(_ category: SwingKit.Category?) -> some View {
        Label {
            Text(categoryName(category))
        } icon: {
            Image(nsImage: colorSquareImage(hex: categoryColorHex(category)))
        }
        .tag(category)
    }
}

private struct NewCategoryField: View {
    let done: (String?) -> Void
    @State private var name = ""
    @State private var finished = false
    @FocusState private var focused: Bool

    var body: some View {
        TextField("New category name", text: $name)
            .textFieldStyle(.roundedBorder)
            .focused($focused)
            .onAppear { focused = true }
            .onSubmit { finish(name) }
            .onExitCommand { finish(nil) }
            .onChange(of: focused) { if !focused { finish(name) } }
    }

    /// Send the result once
    private func finish(_ result: String?) {
        guard !finished else { return }
        finished = true
        done(result)
    }
}

/// The elapsed time without breaks, re-determined each second from the session while running.
private struct TimerText: View {
    let session: Session?
    let paused: Bool

    var body: some View {
        if let session {
            TimelineView(.periodic(from: session.start, by: 1)) { context in
                label(elapsedTime(start: session.start, end: nil, breaks: session.breaks ?? [], now: context.date))
                    .foregroundStyle(paused ? PanelColor.mutedTimer : PanelColor.text)
            }
        } else {
            label(0)
                .foregroundStyle(PanelColor.mutedTimer)
        }
    }

    private func label(_ seconds: TimeInterval) -> some View {
        Text(formattedElapsedTime(seconds))
            .font(.system(size: 48, weight: .semibold, design: .serif).monospacedDigit())
            .tracking(-1.2)
            .padding(.leading, -3)
    }
}

#Preview {
    let container = try! SwingStore.makeContainer(inMemory: true)
    let tracking = try! TrackingService(context: container.mainContext, deviceName: "Preview Mac")
    PanelView(state: PanelState(tracking: tracking, context: container.mainContext), openMainWindow: {}, contentResized: {})
}
