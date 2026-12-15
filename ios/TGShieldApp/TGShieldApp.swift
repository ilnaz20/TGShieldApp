import SwiftUI

@main
struct TGShieldApp: App {
    @StateObject private var service = TGService()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(service)
                .preferredColorScheme(.dark)
        }
    }
}
