import WatchKit
import GameKit

final class ScoreRow: NSObject {
    @IBOutlet var nameLabel: WKInterfaceLabel!
    @IBOutlet var scoreLabel: WKInterfaceLabel!
}

final class LeaderboardController: WKInterfaceController {

    @IBOutlet var scopeButton: WKInterfaceButton!
    @IBOutlet var statusLabel: WKInterfaceLabel!
    @IBOutlet var table: WKInterfaceTable!

    private var scope = GKLeaderboard.PlayerScope.global

    override func awake(withContext context: Any?) {
        super.awake(withContext: context)
        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .GKPlayerAuthenticationDidChangeNotificationName, object: nil)
        reload()
    }

    @IBAction func toggleScope() {
        scope = scope == .global ? .friendsOnly : .global
        reload()
    }

    @objc private func reload() {
        scopeButton.setTitle(scope == .global ? "Everyone" : "Friends")
        table.setNumberOfRows(0, withRowType: "ScoreRow")

        guard GKLocalPlayer.local.isAuthenticated else {
            statusLabel.setText("Sign in to Game Center in Settings to see scores.")
            return
        }
        statusLabel.setText("Loading...")

        let requested = scope
        GameCenter.loadTop(scope) { [weak self] me, top in
            guard let self = self, self.scope == requested else { return }
            guard let top = top else {
                self.statusLabel.setText("Could not load scores.")
                return
            }
            if let me = me {
                self.statusLabel.setText("You: #\(me.rank) with \(me.formattedScore)")
            } else {
                self.statusLabel.setText(top.isEmpty ? "No scores yet." : "Play a game to get on the board.")
            }
            self.table.setNumberOfRows(top.count, withRowType: "ScoreRow")
            for (index, entry) in top.enumerated() {
                guard let row = self.table.rowController(at: index) as? ScoreRow else { continue }
                let isMe = entry.rank == me?.rank
                row.nameLabel.setText("\(entry.rank). \(entry.player.displayName)")
                row.scoreLabel.setText(entry.formattedScore)
                row.nameLabel.setTextColor(isMe ? .yellow : .white)
                row.scoreLabel.setTextColor(isMe ? .yellow : .white)
            }
        }
    }
}
