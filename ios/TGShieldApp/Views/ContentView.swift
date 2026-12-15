import SwiftUI

struct ContentView: View {
    @EnvironmentObject var service: TGService
    
    var body: some View {
        MainTabsContainerView()
            .preferredColorScheme(.dark)
    }
}
