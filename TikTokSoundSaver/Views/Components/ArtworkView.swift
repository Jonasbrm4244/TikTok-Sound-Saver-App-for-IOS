import SwiftUI

enum SoundifyTheme {
    static let background = Color(red: 18 / 255, green: 18 / 255, blue: 18 / 255)
    static let surface = Color(red: 28 / 255, green: 28 / 255, blue: 30 / 255)
    static let card = Color(red: 38 / 255, green: 38 / 255, blue: 40 / 255)
    static let accent = Color(red: 29 / 255, green: 185 / 255, blue: 84 / 255)
    static let secondaryText = Color(white: 0.68)

    static let gradients: [[Color]] = [
        [Color(red: 0.99, green: 0.17, blue: 0.33), Color(red: 0.15, green: 0.96, blue: 0.93)],
        [Color(red: 0.11, green: 0.73, blue: 0.33), Color(red: 0.05, green: 0.25, blue: 0.18)],
        [Color(red: 0.56, green: 0.20, blue: 0.92), Color(red: 0.93, green: 0.28, blue: 0.60)],
        [Color(red: 0.98, green: 0.45, blue: 0.09), Color(red: 0.86, green: 0.15, blue: 0.15)],
        [Color(red: 0.15, green: 0.45, blue: 0.96), Color(red: 0.06, green: 0.72, blue: 0.83)],
        [Color(red: 0.92, green: 0.70, blue: 0.03), Color(red: 0.85, green: 0.47, blue: 0.02)]
    ]

    static func gradient(for index: Int) -> LinearGradient {
        let colors = gradients[abs(index) % gradients.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

struct ArtworkView: View {
    let artworkURL: URL?
    let gradientIndex: Int
    var cornerRadius: CGFloat = 8
    var iconName: String = "music.note"

    var body: some View {
        Group {
            if let artworkURL,
               let uiImage = UIImage(contentsOfFile: artworkURL.path) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    SoundifyTheme.gradient(for: gradientIndex)
                    Image(systemName: iconName)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white.opacity(0.9))
                }
            }
        }
        .clipped()
        .cornerRadius(cornerRadius)
    }
}
