import WatchKit
import SwiftUI

struct ShareCardScreen: View {

    let result: GameResult

    var body: some View {
        let card = Image(uiImage: render())
        ScrollView {
            card.resizable().scaledToFit().cornerRadius(10)
            ShareLink(item: card, preview: SharePreview("I scored \(result.score) in Mini Space Journey", image: card))
        }
    }

    @MainActor private func render() -> UIImage {
        let renderer = ImageRenderer(content: ShareCard(result: result))
        renderer.scale = 2
        return renderer.uiImage ?? UIImage()
    }
}

final class ShareCardController: WKHostingController<ShareCardScreen> {

    private var result = GameResult()

    override func awake(withContext context: Any?) {
        super.awake(withContext: context)
        if let result = context as? GameResult {
            self.result = result
            setNeedsBodyUpdate()
        }
    }

    override var body: ShareCardScreen {
        ShareCardScreen(result: result)
    }
}
