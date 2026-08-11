import SwiftUI

@main
struct WeatherActivitiesApp: App {
    @State private var container = AppDependencyContainer()

    var body: some Scene {
        WindowGroup {
            SearchView(container: container)
        }
    }
}
