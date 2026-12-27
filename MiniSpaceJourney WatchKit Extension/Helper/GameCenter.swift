import GameKit

enum GameCenter {

    // this id must match the leaderboard id in App Store Connect
    static let leaderboardID = "si.popov.daniil.MiniSpaceJourney.highscore"

    static var nickname: String {
        GKLocalPlayer.local.isAuthenticated ? GKLocalPlayer.local.displayName : "Pilot"
    }

    static func authenticate() {
        GKLocalPlayer.local.authenticateHandler = { _ in
            submit(UserDefaults.standard.integer(forKey: GameScene.highScoreKey))
        }
    }

    static func submit(_ score: Int) {
        guard score > 0, GKLocalPlayer.local.isAuthenticated else { return }
        GKLeaderboard.submitScore(score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [leaderboardID]) { _ in }
    }

    static func loadTop(_ scope: GKLeaderboard.PlayerScope, completion: @escaping (_ me: GKLeaderboard.Entry?, _ top: [GKLeaderboard.Entry]?) -> Void) {
        GKLeaderboard.loadLeaderboards(IDs: [leaderboardID]) { boards, _ in
            guard let board = boards?.first else {
                DispatchQueue.main.async { completion(nil, nil) }
                return
            }
            board.loadEntries(for: scope, timeScope: .allTime, range: NSRange(location: 1, length: 25)) { me, top, _, _ in
                DispatchQueue.main.async { completion(me, top) }
            }
        }
    }
}
