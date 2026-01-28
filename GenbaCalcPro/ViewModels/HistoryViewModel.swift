import Foundation
import CoreData
import SwiftUI

@MainActor
class HistoryViewModel: ObservableObject {
    @Published var histories: [CalculationHistory] = []
    @Published var searchText = ""
    @Published var selectedFilter: CalculationType?
    @Published var sortOrder: SortOrder = .dateDescending

    private let persistenceController = PersistenceController.shared

    enum SortOrder: String, CaseIterable, Identifiable {
        case dateDescending = "新しい順"
        case dateAscending = "古い順"
        case typeGrouped = "種類別"

        var id: String { rawValue }
    }

    var filteredHistories: [CalculationHistory] {
        var result = histories

        // フィルター適用
        if let filter = selectedFilter {
            result = result.filter { $0.calculationType == filter.rawValue }
        }

        // 検索適用
        if !searchText.isEmpty {
            result = result.filter { history in
                let titleMatch = history.title?.localizedCaseInsensitiveContains(searchText) ?? false
                let memoMatch = history.memo?.localizedCaseInsensitiveContains(searchText) ?? false
                return titleMatch || memoMatch
            }
        }

        // ソート適用
        switch sortOrder {
        case .dateDescending:
            result.sort { ($0.createdAt ?? Date.distantPast) > ($1.createdAt ?? Date.distantPast) }
        case .dateAscending:
            result.sort { ($0.createdAt ?? Date.distantPast) < ($1.createdAt ?? Date.distantPast) }
        case .typeGrouped:
            result.sort { ($0.calculationType ?? "") < ($1.calculationType ?? "") }
        }

        return result
    }

    var groupedHistories: [(String, [CalculationHistory])] {
        let grouped = Dictionary(grouping: filteredHistories) { history -> String in
            guard let date = history.createdAt else { return "不明" }

            let calendar = Calendar.current
            if calendar.isDateInToday(date) {
                return "今日"
            } else if calendar.isDateInYesterday(date) {
                return "昨日"
            } else if calendar.isDate(date, equalTo: Date(), toGranularity: .weekOfYear) {
                return "今週"
            } else if calendar.isDate(date, equalTo: Date(), toGranularity: .month) {
                return "今月"
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy年M月"
                formatter.locale = Locale(identifier: "ja_JP")
                return formatter.string(from: date)
            }
        }

        // グループをソート
        let sortedKeys = ["今日", "昨日", "今週", "今月"]
        var result: [(String, [CalculationHistory])] = []

        for key in sortedKeys {
            if let histories = grouped[key] {
                result.append((key, histories))
            }
        }

        // 残りの月別グループを追加
        let remainingKeys = grouped.keys.filter { !sortedKeys.contains($0) }.sorted().reversed()
        for key in remainingKeys {
            if let histories = grouped[key] {
                result.append((key, histories))
            }
        }

        return result
    }

    func loadHistories(context: NSManagedObjectContext) {
        let request: NSFetchRequest<CalculationHistory> = CalculationHistory.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \CalculationHistory.createdAt, ascending: false)]

        do {
            histories = try context.fetch(request)
        } catch {
            print("Failed to fetch histories: \(error)")
        }
    }

    func deleteHistory(_ history: CalculationHistory, context: NSManagedObjectContext) {
        context.delete(history)

        do {
            try context.save()
            loadHistories(context: context)
        } catch {
            print("Failed to delete history: \(error)")
        }
    }

    func updateMemo(for history: CalculationHistory, memo: String?, context: NSManagedObjectContext) {
        history.memo = memo

        do {
            try context.save()
        } catch {
            print("Failed to update memo: \(error)")
        }
    }

    func deleteAllHistories(context: NSManagedObjectContext) {
        for history in histories {
            context.delete(history)
        }

        do {
            try context.save()
            histories = []
        } catch {
            print("Failed to delete all histories: \(error)")
        }
    }

    func getCalculationType(from rawValue: String?) -> CalculationType? {
        guard let rawValue = rawValue else { return nil }
        return CalculationType(rawValue: rawValue)
    }
}
