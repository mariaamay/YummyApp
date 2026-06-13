import SwiftUI

/// Экран со списком in-app уведомлений. Открывается шитом с Home и профиля.
struct NotificationsView: View {

    @EnvironmentObject private var manager: NotificationsManager
    @Environment(\.dismiss) private var dismiss

    let analytics: AnalyticsService

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .full
        return f
    }()

    var body: some View {
        NavigationStack {
            Group {
                if manager.items.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(manager.items) { item in
                            row(item)
                                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        manager.delete(item)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    if !manager.items.isEmpty {
                        Button("Mark all read") { manager.markAllRead() }
                            .tint(.pink)
                    }
                }
            }
        }
        .onAppear { analytics.log(.notificationsOpened) }
        // Открыли экран — считаем уведомления прочитанными (гасим бейдж).
        .onDisappear { manager.markAllRead() }
    }

    private func row(_ item: AppNotification) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: item.icon)
                .font(.system(size: 18))
                .foregroundStyle(Color.pink)
                .frame(width: 44, height: 44)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.pink.opacity(0.15)))

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title).font(.subheadline.bold())
                Text(item.body).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(Self.relativeFormatter.localizedString(for: item.date, relativeTo: Date()))
                    .font(.caption2).foregroundStyle(.secondary).padding(.top, 2)
            }
            Spacer(minLength: 4)
            if !item.isRead {
                Circle().fill(Color.pink).frame(width: 9, height: 9).padding(.top, 6)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(item.isRead ? Color(.secondarySystemGroupedBackground) : Color.pink.opacity(0.08))
        )
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Image(systemName: "bell.slash")
                .font(.system(size: 80, weight: .regular))
                .foregroundStyle(Color.pink.opacity(0.6))
            Text("No notifications yet.\nWe'll let you know when something tasty comes up!")
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    NotificationsView(analytics: FirebaseAnalyticsService())
        .environmentObject(NotificationsManager())
}
