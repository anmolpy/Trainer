import SwiftUI
@main struct TrainerApp: App {
    @StateObject private var model = AppModel()
    var body: some Scene { WindowGroup { ContentView().environmentObject(model).preferredColorScheme(.dark).tint(Theme.orange) } }
}
