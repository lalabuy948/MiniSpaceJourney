import SwiftUI

struct GameResult {
    var score = 0
    var wave = 1
    var pilot = "Pilot"
    var shipImage = "shuttle"
}

struct ShareCard: View {

    let result: GameResult

    var body: some View {
        ZStack {
            Image("space").resizable().scaledToFill()
            Color.black.opacity(0.5)
            VStack(spacing: 4) {
                Text("MINI SPACE JOURNEY")
                    .font(.system(size: 17, weight: .heavy, design: .monospaced))
                    .foregroundColor(Color(red: 0.3, green: 0.9, blue: 1))
                Spacer()
                Image(result.shipImage).resizable().scaledToFit().frame(height: 120)
                Spacer()
                Text(result.pilot)
                    .font(.system(size: 22, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(String(result.score))
                    .font(.system(size: 60, weight: .black, design: .rounded))
                    .foregroundColor(Color(red: 1, green: 0.9, blue: 0.3))
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                Text("WAVE \(result.wave)")
                    .font(.system(size: 17, weight: .bold, design: .monospaced))
            }
            .foregroundColor(.white)
            .padding(22)
        }
        .frame(width: 300, height: 375)
        .clipped()
    }
}
