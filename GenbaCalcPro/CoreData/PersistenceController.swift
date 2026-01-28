import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext

        // サンプルデータを作成
        for i in 0..<5 {
            let newItem = CalculationHistory(context: viewContext)
            newItem.id = UUID()
            newItem.calculationType = "slope"
            newItem.title = "屋根勾配計算 #\(i + 1)"
            newItem.inputData = "{\"rise\": 3, \"run\": 10}"
            newItem.resultData = "{\"angle\": 16.7, \"ratio\": \"3寸勾配\"}"
            newItem.memo = i % 2 == 0 ? "現場Aの屋根" : nil
            newItem.createdAt = Date().addingTimeInterval(Double(-i * 86400))
        }

        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "GenbaCalcPro")

        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }

        container.loadPersistentStores { (storeDescription, error) in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    // MARK: - CRUD Operations

    func saveContext() {
        let context = container.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                print("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }

    func saveCalculation(
        type: CalculationType,
        title: String,
        inputData: String,
        resultData: String,
        memo: String? = nil
    ) {
        let context = container.viewContext
        let history = CalculationHistory(context: context)
        history.id = UUID()
        history.calculationType = type.rawValue
        history.title = title
        history.inputData = inputData
        history.resultData = resultData
        history.memo = memo
        history.createdAt = Date()

        saveContext()
    }

    func deleteCalculation(_ history: CalculationHistory) {
        let context = container.viewContext
        context.delete(history)
        saveContext()
    }

    func updateMemo(for history: CalculationHistory, memo: String?) {
        history.memo = memo
        saveContext()
    }

    func deleteAllHistory() {
        let context = container.viewContext
        let fetchRequest: NSFetchRequest<NSFetchRequestResult> = CalculationHistory.fetchRequest()
        let batchDeleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)

        do {
            try context.execute(batchDeleteRequest)
            saveContext()
        } catch {
            print("Failed to delete all history: \(error)")
        }
    }
}
