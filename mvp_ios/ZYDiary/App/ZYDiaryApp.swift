import SwiftUI
import SwiftData

@main
struct ZYDiaryApp: App {
    var body: some Scene {
        WindowGroup { RootTabView() }
            .modelContainer(for: [Pet.self, Record.self])
    }
}
