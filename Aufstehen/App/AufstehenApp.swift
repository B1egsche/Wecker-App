import SwiftUI

@main
struct AufstehenApp: App {
    @StateObject private var engine = WeckerEngine.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(engine)
                .tint(.orange)
        }
    }
}
