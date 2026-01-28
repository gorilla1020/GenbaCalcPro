import SwiftUI
import CoreData

struct HistoryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel = HistoryViewModel()

    @State private var showingDeleteAllAlert = false
    @State private var selectedHistory: CalculationHistory?

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.histories.isEmpty {
                    emptyStateView
                } else {
                    historyListView
                }
            }
            .background(Color.appBackground)
            .navigationTitle("計算履歴")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if !viewModel.histories.isEmpty {
                        Menu {
                            sortMenu
                            filterMenu

                            Divider()

                            Button(role: .destructive) {
                                showingDeleteAllAlert = true
                            } label: {
                                Label("すべて削除", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.system(size: 18))
                        }
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "タイトル・メモで検索")
            .onAppear {
                viewModel.loadHistories(context: viewContext)
            }
            .sheet(item: $selectedHistory) { history in
                HistoryDetailView(history: history)
                    .environment(\.managedObjectContext, viewContext)
            }
            .alert("すべての履歴を削除", isPresented: $showingDeleteAllAlert) {
                Button("削除", role: .destructive) {
                    viewModel.deleteAllHistories(context: viewContext)
                }
                Button("キャンセル", role: .cancel) {}
            } message: {
                Text("すべての計算履歴が削除されます。この操作は取り消せません。")
            }
        }
    }

    // MARK: - Sort Menu

    private var sortMenu: some View {
        Menu("並び替え") {
            ForEach(HistoryViewModel.SortOrder.allCases) { order in
                Button {
                    viewModel.sortOrder = order
                } label: {
                    HStack {
                        Text(order.rawValue)
                        if viewModel.sortOrder == order {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Filter Menu

    private var filterMenu: some View {
        Menu("フィルター") {
            Button {
                viewModel.selectedFilter = nil
            } label: {
                HStack {
                    Text("すべて")
                    if viewModel.selectedFilter == nil {
                        Image(systemName: "checkmark")
                    }
                }
            }

            Divider()

            ForEach(CalculationType.allCases) { type in
                Button {
                    viewModel.selectedFilter = type
                } label: {
                    HStack {
                        Image(systemName: type.iconName)
                        Text(type.displayName)
                        if viewModel.selectedFilter == type {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 60))
                .foregroundColor(.appSecondaryText)

            Text("計算履歴がありません")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.appText)

            Text("計算結果を保存すると\nここに表示されます")
                .font(.system(size: 14))
                .foregroundColor(.appSecondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - History List

    private var historyListView: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                // フィルター表示
                if viewModel.selectedFilter != nil {
                    filterIndicator
                }

                // グループ化された履歴
                ForEach(viewModel.groupedHistories, id: \.0) { group in
                    Section {
                        ForEach(group.1) { history in
                            HistoryRowView(history: history) {
                                selectedHistory = history
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    withAnimation {
                                        viewModel.deleteHistory(history, context: viewContext)
                                    }
                                } label: {
                                    Label("削除", systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text(group.0)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.appSecondaryText)

                            Spacer()

                            Text("\(group.1.count)件")
                                .font(.system(size: 12))
                                .foregroundColor(.appSecondaryText)
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(Color.appBackground)
                    }
                }
            }
        }
    }

    private var filterIndicator: some View {
        HStack {
            if let filter = viewModel.selectedFilter {
                HStack(spacing: 8) {
                    Image(systemName: filter.iconName)
                        .font(.system(size: 12))

                    Text(filter.displayName)
                        .font(.system(size: 13))

                    Button {
                        withAnimation {
                            viewModel.selectedFilter = nil
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                    }
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(categoryColor(for: filter))
                .cornerRadius(20)
            }

            Spacer()
        }
        .padding()
    }

    private func categoryColor(for type: CalculationType) -> Color {
        switch type.category {
        case .slope: return .slopeColor
        case .pitch: return .pitchColor
        case .material: return .materialColor
        case .unit: return .unitColor
        case .measurement: return .cyan
        }
    }
}

// MARK: - History Row View

struct HistoryRowView: View {
    let history: CalculationHistory
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // アイコン
                iconView

                // 内容
                VStack(alignment: .leading, spacing: 4) {
                    Text(history.title ?? "不明な計算")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.appText)
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        if let type = CalculationType(rawValue: history.calculationType ?? "") {
                            Text(type.displayName)
                                .font(.system(size: 12))
                                .foregroundColor(.appSecondaryText)
                        }

                        if let memo = history.memo, !memo.isEmpty {
                            Text("・\(memo)")
                                .font(.system(size: 12))
                                .foregroundColor(.appSecondaryText)
                                .lineLimit(1)
                        }
                    }
                }

                Spacer()

                // 日時
                VStack(alignment: .trailing, spacing: 4) {
                    Text(formattedDate)
                        .font(.system(size: 12))
                        .foregroundColor(.appSecondaryText)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.appSecondaryText)
                }
            }
            .padding()
            .background(Color.appSecondaryBackground)
            .cornerRadius(12)
            .padding(.horizontal)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    private var iconView: some View {
        Group {
            if let type = CalculationType(rawValue: history.calculationType ?? "") {
                Image(systemName: type.iconName)
                    .font(.system(size: 20))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(categoryColor(for: type))
                    .cornerRadius(10)
            } else {
                Image(systemName: "questionmark")
                    .font(.system(size: 20))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.gray)
                    .cornerRadius(10)
            }
        }
    }

    private var formattedDate: String {
        guard let date = history.createdAt else { return "" }

        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let formatter = DateFormatter()
            formatter.dateFormat = "H:mm"
            return formatter.string(from: date)
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "M/d"
            return formatter.string(from: date)
        }
    }

    private func categoryColor(for type: CalculationType) -> Color {
        switch type.category {
        case .slope: return .slopeColor
        case .pitch: return .pitchColor
        case .material: return .materialColor
        case .unit: return .unitColor
        case .measurement: return .cyan
        }
    }
}

#Preview {
    HistoryView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
