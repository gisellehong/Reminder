import SwiftUI

struct TaskRowView: View {
    let task: RecurringTask
    let now: Date
    let onComplete: () -> Void

    private var status: DueStatus { task.status(now: now) }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onComplete) {
                Image(systemName: "circle")
                    .font(.title2)
                    .foregroundStyle(status.color)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("完成 \(task.title)")

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(.body)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 3) {
                Text(status.text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(status.color)
                Text(task.nextDueDate.formatted(.dateTime.month().day()))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private var subtitle: String {
        if let last = task.lastCompletion {
            return "\(task.intervalText) · 上次 \(last.completedAt.formatted(.dateTime.month().day()))"
        }
        return "\(task.intervalText) · 尚未完成過"
    }
}

extension DueStatus {
    var color: Color {
        switch self {
        case .overdue: return .red
        case .today: return .orange
        case .upcoming: return .secondary
        }
    }
}
