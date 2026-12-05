import SwiftUI
import SwiftData

/// 主畫面：依「已逾期 / 今天 / 即將到來」分組的任務清單。
struct TaskListView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    @Query(sort: \RecurringTask.nextDueDate) private var tasks: [RecurringTask]

    @AppStorage(SettingsKey.reminderHour) private var reminderHour = 9
    @AppStorage(SettingsKey.reminderMinute) private var reminderMinute = 0

    @State private var showingAdd = false
    @State private var showingSettings = false
    @State private var undo: UndoInfo?
    @State private var now = Date.now
    @State private var completedCount = 0

    struct UndoInfo: Equatable {
        let taskTitle: String
        let nextDue: Date
        let taskID: PersistentIdentifier
        let completionID: PersistentIdentifier
    }

    private var overdue: [RecurringTask] {
        tasks.filter { if case .overdue = $0.status(now: now) { return true } else { return false } }
    }
    private var dueToday: [RecurringTask] {
        tasks.filter { $0.status(now: now) == .today }
    }
    private var upcoming: [RecurringTask] {
        tasks.filter { if case .upcoming = $0.status(now: now) { return true } else { return false } }
    }

    /// 任一任務的標題或到期日改變，就重新排程通知
    private var syncKey: [String] {
        tasks.map { "\($0.notificationID)|\($0.title)|\($0.intervalText)|\($0.nextDueDate.timeIntervalSince1970)" }
            + ["\(reminderHour):\(reminderMinute)"]
    }

    var body: some View {
        NavigationStack {
            Group {
                if tasks.isEmpty {
                    ContentUnavailableView {
                        Label("還沒有任務", systemImage: "arrow.triangle.2.circlepath")
                    } description: {
                        Text("點右上角 ＋ 新增一個週期任務，\n例如「吃藥」或「換床單」。")
                    } actions: {
                        Button("新增任務") { showingAdd = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        section("已逾期", overdue)
                        section("今天", dueToday)
                        section("即將到來", upcoming)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("週期提醒")
            .navigationDestination(for: RecurringTask.self) { task in
                TaskDetailView(task: task)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("設定")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("新增任務")
                }
            }
            .sheet(isPresented: $showingAdd) { TaskEditView(task: nil) }
            .sheet(isPresented: $showingSettings) { SettingsView() }
            .overlay(alignment: .bottom) { undoBanner }
            .sensoryFeedback(.success, trigger: completedCount)
        }
        .task {
            await NotificationManager.shared.requestAuthorization()
            await syncNotifications()
        }
        .onChange(of: syncKey) {
            Task { await syncNotifications() }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                now = .now
                Task { await syncNotifications() }
            }
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [RecurringTask]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { task in
                    NavigationLink(value: task) {
                        TaskRowView(task: task, now: now) { complete(task) }
                    }
                    .swipeActions(edge: .leading) {
                        Button { complete(task) } label: { Label("完成", systemImage: "checkmark") }
                            .tint(.green)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) { delete(task) } label: { Label("刪除", systemImage: "trash") }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var undoBanner: some View {
        if let undo {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("已完成「\(undo.taskTitle)」").font(.subheadline.weight(.semibold))
                    Text("下次：\(undo.nextDue.formatted(.dateTime.month().day().weekday()))")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("復原") { performUndo(undo) }
                    .font(.subheadline.weight(.semibold))
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)
            .padding(.bottom, 8)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .task(id: undo) {
                try? await Task.sleep(for: .seconds(5))
                if !Task.isCancelled {
                    withAnimation { self.undo = nil }
                }
            }
        }
    }

    // MARK: - Actions

    private func complete(_ task: RecurringTask) {
        let completion = task.markComplete(in: context)
        try? context.save()
        completedCount += 1
        withAnimation {
            undo = UndoInfo(
                taskTitle: task.title,
                nextDue: task.nextDueDate,
                taskID: task.persistentModelID,
                completionID: completion.persistentModelID
            )
        }
    }

    private func performUndo(_ info: UndoInfo) {
        if let task = context.model(for: info.taskID) as? RecurringTask,
           let completion = context.model(for: info.completionID) as? Completion {
            task.removeCompletion(completion, in: context)
            try? context.save()
        }
        withAnimation { undo = nil }
    }

    private func delete(_ task: RecurringTask) {
        if undo?.taskID == task.persistentModelID { undo = nil }
        context.delete(task)
        try? context.save()
    }

    private func syncNotifications() async {
        let items = tasks.map {
            NotificationManager.Item(id: $0.notificationID, title: $0.title, interval: $0.intervalText, dueDate: $0.nextDueDate)
        }
        await NotificationManager.shared.reschedule(items, hour: reminderHour, minute: reminderMinute)
    }
}

#Preview {
    TaskListView()
        .modelContainer(for: [RecurringTask.self, Completion.self], inMemory: true)
}
