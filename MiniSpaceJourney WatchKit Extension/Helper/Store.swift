import StoreKit

struct Skin {
    let name: String
    let image: String
    let flame: (red: Double, green: Double, blue: Double)
    let productID: String?
}

enum Skins {

    // each product id must match a non-consumable in App Store Connect
    static let all = [
        Skin(name: "Classic", image: "shuttle", flame: (1, 0.55, 0.15), productID: nil),
        Skin(name: "Comet", image: "skinComet", flame: (0.2, 0.7, 1), productID: "si.popov.daniil.MiniSpaceJourney.skin.comet"),
        Skin(name: "Nebula", image: "skinNebula", flame: (1, 0.2, 0.8), productID: "si.popov.daniil.MiniSpaceJourney.skin.nebula"),
        Skin(name: "Solar", image: "skinSolar", flame: (1, 0.8, 0.1), productID: "si.popov.daniil.MiniSpaceJourney.skin.solar"),
        Skin(name: "Falcon", image: "skinFalcon", flame: (1, 0.55, 0.15), productID: "si.popov.daniil.MiniSpaceJourney.skin.falcon"),
        Skin(name: "Falcon Azure", image: "skinFalconAzure", flame: (0.2, 0.6, 1), productID: "si.popov.daniil.MiniSpaceJourney.skin.falconazure"),
        Skin(name: "Falcon Viper", image: "skinFalconViper", flame: (0.3, 1, 0.2), productID: "si.popov.daniil.MiniSpaceJourney.skin.falconviper"),
        Skin(name: "Titan", image: "skinTitan", flame: (1, 0.55, 0.15), productID: "si.popov.daniil.MiniSpaceJourney.skin.titan"),
        Skin(name: "Titan Crimson", image: "skinTitanCrimson", flame: (1, 0.15, 0.1), productID: "si.popov.daniil.MiniSpaceJourney.skin.titancrimson"),
        Skin(name: "Titan Arctic", image: "skinTitanArctic", flame: (0.2, 0.95, 1), productID: "si.popov.daniil.MiniSpaceJourney.skin.titanarctic"),
        Skin(name: "Void", image: "skinVoid", flame: (0.7, 0.3, 1), productID: "si.popov.daniil.MiniSpaceJourney.skin.void"),
        Skin(name: "Void Ember", image: "skinVoidEmber", flame: (1, 0.2, 0.1), productID: "si.popov.daniil.MiniSpaceJourney.skin.voidember"),
        Skin(name: "Void Aurora", image: "skinVoidAurora", flame: (0.2, 1, 0.7), productID: "si.popov.daniil.MiniSpaceJourney.skin.voidaurora")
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
