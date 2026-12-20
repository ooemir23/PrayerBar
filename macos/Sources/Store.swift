import AppKit
import StoreKit

/// What costs money on the Mac: one Pro purchase, and tips that unlock nothing.
enum Pro {
    static let id = "com.ooemir.prayerbar.pro"
    static let tips = ["small", "medium", "large"].map { "com.ooemir.prayerbar.tip.\($0)" }

    /// The same split as Windows: from "icon and countdown" (4) on, a menu bar style is Pro.
    static func isProStyle(_ style: Int) -> Bool { style >= 4 }
    static func style(_ style: Int, pro: Bool) -> Int { pro || !isProStyle(style) ? style : plainStyle }
}

extension AppModel {
    var proProduct: Product? { products.first { $0.id == Pro.id } }
    var tipProducts: [Product] { products.filter { Pro.tips.contains($0.id) }.sorted { $0.price < $1.price } }

    func startShop() {
        // Purchases approved later, made on another Mac or refunded arrive here.
        Task { @MainActor [weak self] in
            for await result in Transaction.updates { await self?.handle(result) }
        }
        Task { @MainActor in await loadShop() }
    }

    @MainActor func loadShop() async {
        products = (try? await Product.products(for: [Pro.id] + Pro.tips)) ?? []
        await refreshEntitlements()
    }

    @MainActor func refreshEntitlements() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Pro.id, t.revocationDate == nil { owned = true }
        }
        isPro = owned
    }

    @MainActor private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        await transaction.finish()
        if Pro.tips.contains(transaction.productID) { shopMessage = L("Desteğiniz için teşekkürler!") }
        await refreshEntitlements()
    }

    @MainActor func buy(_ product: Product) async {
        shopMessage = ""
        NSApp.activate(ignoringOtherApps: true)
        do {
            switch try await product.purchase() {
            case .success(let result): await handle(result)
            case .pending: shopMessage = L("Satın alma onay bekliyor.")
            default: break
            }
        } catch {
            shopMessage = String(format: L("Satın alma tamamlanamadı: %@"), error.localizedDescription)
        }
    }

    @MainActor func restorePurchases() async {
        shopMessage = ""
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isPro { shopMessage = L("Geri yüklenecek satın alma bulunamadı.") }
        } catch {
            shopMessage = String(format: L("Satın alma tamamlanamadı: %@"), error.localizedDescription)
        }
    }
}
