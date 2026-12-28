import WatchKit
import StoreKit

final class SkinRow: NSObject {
    @IBOutlet var image: WKInterfaceImage!
    @IBOutlet var nameLabel: WKInterfaceLabel!
    @IBOutlet var statusLabel: WKInterfaceLabel!
}

final class ShopController: WKInterfaceController {

    @IBOutlet var table: WKInterfaceTable!
    @IBOutlet var messageLabel: WKInterfaceLabel!

    private var products: [String: Product] = [:]

    override func awake(withContext context: Any?) {
        super.awake(withContext: context)
        render()
        Task {
            await Store.refresh()
            products = await Store.products()
            render()
        }
    }

    override func table(_ table: WKInterfaceTable, didSelectRowAt rowIndex: Int) {
        let skin = Skins.all[rowIndex]
        if Skins.isOwned(skin) {
            Skins.selected = skin
            messageLabel.setText("")
            render()
        } else if let id = skin.productID, let product = products[id] {
            Task {
                do {
                    if try await Store.buy(product) { Skins.selected = skin }
                    messageLabel.setText("")
                } catch {
                    messageLabel.setText("The purchase did not complete.")
                }
                render()
            }
        } else {
            messageLabel.setText("The store is not available now.")
        }
    }

    @IBAction func restore() {
        messageLabel.setText("Restoring...")
        Task {
            await Store.restore()
            messageLabel.setText("")
            render()
        }
    }

    private func render() {
        if table.numberOfRows != Skins.all.count {
            table.setNumberOfRows(Skins.all.count, withRowType: "SkinRow")
        }
        let selected = Skins.selected
        for (index, skin) in Skins.all.enumerated() {
            guard let row = table.rowController(at: index) as? SkinRow else { continue }
            row.image.setImageNamed(skin.image)
            row.nameLabel.setText(skin.name)
            if skin.image == selected.image {
                row.statusLabel.setText("Equipped")
                row.statusLabel.setTextColor(.green)
            } else if Skins.isOwned(skin) {
                row.statusLabel.setText("Tap to equip")
                row.statusLabel.setTextColor(.white)
            } else {
                row.statusLabel.setText(skin.productID.flatMap { products[$0]?.displayPrice } ?? "...")
                row.statusLabel.setTextColor(.yellow)
            }
        }
    }
}
