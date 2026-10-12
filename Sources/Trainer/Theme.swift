import SwiftUI
import TrainerCore

enum Theme {
    static let canvas = Color(red: 0.043, green: 0.063, blue: 0.094)
    static let card = Color(red: 0.090, green: 0.129, blue: 0.192)
    static let orange = Color(red: 1, green: 0.42, blue: 0.21)
    static let muted = Color(red: 0.67, green: 0.72, blue: 0.79)
    static func recovery(_ estimate: RecoveryEstimate) -> Color {
        guard estimate.lastTrained != nil else { return Color(red: 0.28, green: 0.34, blue: 0.43) }
        return estimate.exposure < 1.5 ? Color(red: 0.40, green: 0.63, blue: 0.61) : estimate.exposure < 4 ? Color(red: 0.88, green: 0.61, blue: 0.32) : orange
    }
}
struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { VStack(alignment: .leading, spacing: 12) { content }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Theme.card, in: RoundedRectangle(cornerRadius: 18)) }
}
struct PrimaryButton: View {
    var title: String
    var icon = "play.fill"
    var action: () -> Void
    var body: some View { Button(action: action) { Label(title, systemImage: icon).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 15).foregroundStyle(Theme.canvas).background(Theme.orange, in: RoundedRectangle(cornerRadius: 15)) }.buttonStyle(.plain) }
}
struct SectionHeading: View {
    var title: String
    var subtitle: String?
    var body: some View { VStack(alignment: .leading, spacing: 4) { Text(title).font(.title2.bold()); if let subtitle { Text(subtitle).font(.subheadline).foregroundStyle(Theme.muted) } } }
}
