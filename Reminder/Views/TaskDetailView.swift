import SwiftUI
import SwiftData

/// 任務詳細頁：資訊、完成按鈕、補登、完成歷史紀錄。
struct TaskDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let task: RecurringTask

    @State private var showingEdit = false
    @State private var showingBackdate = false
    @State private var showingDeleteConfirm = false
    @State private var backdate = Date.now
    @State private var completedCount = 0

    var body: some View {
        let status = task.status()
        let history = task.sortedCompletions

        List {
            Section {
                LabeledContent("頻率", value: task.intervalText)
                LabeledContent("下次到期", value: task.nextDueDate.formatted(.dateTime.year().month().day().weekday()))
                LabeledContent("狀態") {
                    Text(status.text).foregroundStyle(status.color).fontWeight(.semibold)
                }
                if !task.notes.isEmpty {
                    Text(task.notes).foregroundStyle(.secondary)
                }
            }

            Section {
                Button {
                    task.markComplete(in: context)
                    try? context.save()
                    completedCount += 1
                } label: {
                    Label("今天完成", systemImage: "checkmark.circle.fill")
                }
                Button {
                    backdate = .now
                    showingBackdate = true
                } label: {
                    Label("補登其他日期…", systemImage: "calendar.badge.clock")
                }
            } footer: {
                Text("打勾後，下次到期日會從完成那天重新起算（\(task.intervalText)）。")
            }

            Section("完成紀錄（\(history.count) 次）") {
                if history.isEmpty {
                    Text("還沒有紀錄").foregroundStyle(.secondary)
                } else {
                    ForEach(history) { completion in
                        HStack {
                            Text(completion.completedAt.formatted(.dateTime.year().month().day().weekday()))
                            Spacer()
                            Text(Scheduler.punctualityText(completedAt: completion.completedAt, dueDate: completion.previousDueDate))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in
                        for index in offsets {
                            task.removeCompletion(history[index], in: context)
                        }
                        try? context.save()
                    }
                }
            }

            Section {
                Button("刪除任務", role: .destructive) { showingDeleteConfirm = true }
            }
        }
        .navigationTitle(task.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            Button("編輯") { showingEdit = true }
        }
        .sensoryFeedback(.success, trigger: completedCount)
        .sheet(isPresented: $showingEdit) {
            TaskEditView(task: task)
        }
        .sheet(isPresented: $showingBackdate) {
            backdateSheet
        }
        .confirmationDialog("確定要刪除「\(task.title)」？", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("刪除任務與所有紀錄", role: .destructive) {
                // 先離開這頁，等返回動畫結束再刪除，避免畫面讀到已刪除的資料
                dismiss()
                let task = task
                let context = context
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(400))
                    context.delete(task)
                    try? context.save()
                }
            }
        }
    }

    private var backdateSheet: some View {
        NavigationStack {
            Form {
                DatePicker("完成日期", selection: $backdate, in: ...Date.now, displayedComponents: .date)
                    .datePickerStyle(.graphical)
            }
            .navigationTitle("補登完成日期")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showingBackdate = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        task.markComplete(at: backdate, in: context)
                        try? context.save()
                        completedCount += 1
                        showingBackdate = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
