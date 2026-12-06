import Foundation
import StoreKit

/// Three free hosted matches (counted when a partner actually joins), then a one-time unlock.
/// Join is always free.
@MainActor
final class PairAccessStore: ObservableObject {
    static let productID = "com.mirleo.Pontico.pairUnlock"
    static let freeHostedMatchLimit = 3

    @Published private(set) var hostedMatchCount = 0
    @Published private(set) var isUnlocked = false
    @Published private(set) var product: Product?
    @Published private(set) var isPurchasing = false
    @Published var purchaseError: String?

    private let defaults: UserDefaults
    private var updatesTask: Task<Void, Never>?

    private enum Keys {
        static let hostedMatchCount = "Pontico.pair.hostedMatchCount"
    }

    var canStartSession: Bool {
        isUnlocked || hostedMatchCount < Self.freeHostedMatchLimit
    }

    var remainingFreeMatches: Int {
        max(0, Self.freeHostedMatchLimit - hostedMatchCount)
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hostedMatchCount = max(0, defaults.integer(forKey: Keys.hostedMatchCount))
        updatesTask = Task { [weak self] in
            await self?.listenForTransactions()
        }
        Task { await refresh() }
    }

    deinit {
        updatesTask?.cancel()
    }

    /// Call once when this watch is the host and the other watch has joined.
    func recordHostedMatchConnected() {
        guard !isUnlocked else { return }
        hostedMatchCount += 1
        defaults.set(hostedMatchCount, forKey: Keys.hostedMatchCount)
    }

    func refresh() async {
        await refreshEntitlements()
        await loadProduct()
    }

    func purchase() async {
        purchaseError = nil
        guard let product else {
            purchaseError = "Couldn't load the price. Check your connection and try again."
            await loadProduct()
            return
        }

        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if let transaction = verified(verification) {
                    isUnlocked = true
                    await transaction.finish()
                } else {
                    purchaseError = "Couldn't verify the purchase. Try Restore."
                }
            case .userCancelled:
                break
            case .pending:
                purchaseError = "Purchase is pending approval."
            @unknown default:
                break
            }
        } catch {
            purchaseError = "Purchase didn't complete. Try again."
        }
    }

    func restore() async {
        purchaseError = nil
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isUnlocked {
                purchaseError = "No previous purchase found."
            }
        } catch {
            purchaseError = "Couldn't restore. Try again."
        }
    }

    private func loadProduct() async {
        do {
            let products = try await Product.products(for: [Self.productID])
            product = products.first
        } catch {
            product = nil
        }
    }

    private func refreshEntitlements() async {
        for await entitlement in Transaction.currentEntitlements {
            if let transaction = verified(entitlement), transaction.productID == Self.productID {
                isUnlocked = true
                return
            }
        }
    }

    private func listenForTransactions() async {
        for await update in Transaction.updates {
            if let transaction = verified(update), transaction.productID == Self.productID {
                isUnlocked = true
                await transaction.finish()
            }
        }
    }

    private func verified(_ result: VerificationResult<Transaction>) -> Transaction? {
        guard case .verified(let transaction) = result else { return nil }
        return transaction
    }
}
