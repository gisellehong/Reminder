import SwiftUI
import SwiftData

/// 新增 / 編輯任務。`task == nil` 代表新增。
struct TaskEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    let task: RecurringTask?

    @State private var title: String
    @State private var notes: String
    @State private var intervalValue: Int
    @State private var unit: RecurrenceUnit
    @State private var nextDue: Date

    init(task: RecurringTask?) {
        self.task = task
        _title = State(initialValue: task?.title ?? "")
        _notes = State(initialValue: task?.notes ?? "")
        _intervalValue = State(initialValue: task?.intervalValue ?? 1)
        _unit = State(initialValue: task?.unit ?? .week)
        _nextDue = State(initialValue: task?.nextDueDate ?? .now)
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("任務名稱，例如：吃藥", text: $title)
                    TextField("備註（選填）", text: $notes, axis: .vertical)
                        .lineLimit(1...4)
                }

                Section("多久一次") {
                    Stepper(value: $intervalValue, in: 1...365) {
                        Text(Scheduler.intervalText(value: intervalValue, unit: unit))
                            .font(.headline)
                    }
                    Picker("單位", selection: $unit) {
                        ForEach(RecurrenceUnit.allCases) { unit in
                            Text(unit.label).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    DatePicker("下次到期日", selection: $nextDue, displayedComponents: .date)
                } footer: {
                    Text("之後每次打勾，下次到期日都會從「實際完成那天」重新起算，不會固定在原本的日期。")
                }
            }
            .onChange(of: intervalValue) { recomputeDueFromLastCompletion() }
            .onChange(of: unit) { recomputeDueFromLastCompletion() }
            .navigationTitle(task == nil ? "新增任務" : "編輯任務")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") { save() }
                        .disabled(trimmedTitle.isEmpty)
                }
            }
        }
    }

    /// 編輯既有任務時改了頻率：如果有完成紀錄，就從最近一次完成日重新算到期日
    private func recomputeDueFromLastCompletion() {
        guard let last = task?.lastCompletion else { return }
        nextDue = Scheduler.nextDueDate(completedAt: last.completedAt, every: intervalValue, unit: unit)
    }

    private func save() {
        let due = Calendar.current.startOfDay(for: nextDue)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let task {
            task.title = trimmedTitle
            task.notes = trimmedNotes
            task.intervalValue = intervalValue
            task.unit = unit
            task.nextDueDate = due
        } else {
            let newTask = RecurringTask(
                title: trimmedTitle,
                notes: trimmedNotes,
                intervalValue: intervalValue,
                unit: unit,
                nextDueDate: due
            )
            context.insert(newTask)
        }
        try? context.save()
        dismiss()
    }
}
