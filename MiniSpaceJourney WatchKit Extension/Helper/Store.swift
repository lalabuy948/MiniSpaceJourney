import StoreKit

struct Skin {
    let name: String
    let image: String
    let productID: String?
}

enum Skins {

    // each product id must match a non-consumable in App Store Connect
    static let all = [
        Skin(name: "Classic", image: "shuttle", productID: nil),
        Skin(name: "Comet", image: "skinComet", productID: "si.popov.daniil.MiniSpaceJourney.skin.comet"),
        Skin(name: "Nebula", image: "skinNebula", productID: "si.popov.daniil.MiniSpaceJourney.skin.nebula"),
        Skin(name: "Solar", image: "skinSolar", productID: "si.popov.daniil.MiniSpaceJourney.skin.solar"),
        Skin(name: "Falcon", image: "skinFalcon", productID: "si.popov.daniil.MiniSpaceJourney.skin.falcon"),
        Skin(name: "Falcon Azure", image: "skinFalconAzure", productID: "si.popov.daniil.MiniSpaceJourney.skin.falconazure"),
        Skin(name: "Falcon Viper", image: "skinFalconViper", productID: "si.popov.daniil.MiniSpaceJourney.skin.falconviper"),
        Skin(name: "Titan", image: "skinTitan", productID: "si.popov.daniil.MiniSpaceJourney.skin.titan"),
        Skin(name: "Titan Crimson", image: "skinTitanCrimson", productID: "si.popov.daniil.MiniSpaceJourney.skin.titancrimson"),
        Skin(name: "Titan Arctic", image: "skinTitanArctic", productID: "si.popov.daniil.MiniSpaceJourney.skin.titanarctic"),
        Skin(name: "Void", image: "skinVoid", productID: "si.popov.daniil.MiniSpaceJourney.skin.void"),
        Skin(name: "Void Ember", image: "skinVoidEmber", productID: "si.popov.daniil.MiniSpaceJourney.skin.voidember"),
        Skin(name: "Void Aurora", image: "skinVoidAurora", productID: "si.popov.daniil.MiniSpaceJourney.skin.voidaurora")
    ]

    private static let selectedKey = "MiniSpaceJourneySkin"

    static func isOwned(_ skin: Skin) -> Bool {
        skin.productID.map(Store.owned.contains) ?? true
    }

    static var selected: Skin {
        get {
            let stored = UserDefaults.standard.string(forKey: selectedKey)
            return all.first { $0.image == stored && isOwned($0) } ?? all[0]
        }
        set { UserDefaults.standard.set(newValue.image, forKey: selectedKey) }
    }
}

enum Store {

    private static let ownedKey = "MiniSpaceJourneyOwnedProducts"

    private(set) static var owned: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: ownedKey) ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: ownedKey) }
    }

    static func start() {
        Task {
            await refresh()
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await refresh()
                }
            }
        }
    }

    static func refresh() async {
        var ids = Set<String>()
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement, transaction.revocationDate == nil {
                ids.insert(transaction.productID)
            }
        }
        owned = ids
    }

    static func products() async -> [String: Product] {
        let ids = Skins.all.compactMap { $0.productID }
        let list = (try? await Product.products(for: ids)) ?? []
        return Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }

    static func buy(_ product: Product) async throws -> Bool {
        guard case .success(.verified(let transaction)) = try await product.purchase() else { return false }
        await transaction.finish()
        await refresh()
        return true
    }

    static func restore() async {
        try? await AppStore.sync()
        await refresh()
    }
}
