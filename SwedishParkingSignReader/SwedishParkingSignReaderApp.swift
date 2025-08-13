import SwiftUI

@main
struct SwedishParkingSignReaderApp: App {
    var body: some Scene {
        WindowGroup {
            // This is the correct, professional way to handle dependency injection
            // for different build configurations (Debug vs. Release).
            #if DEBUG
            // This code will only be compiled for Debug builds.
            
            // Check if the app was launched with our special UI testing argument.
            let isUITesting = ProcessInfo.processInfo.arguments.contains("-ui_testing")
            
            // If it was, inject the special testing ViewModel.
            // This works because in a DEBUG build, the compiler can see the
            // test-only initializers.
            ContentView(viewModel: AnalysisViewModel(forUITesting: isUITesting))
            
            #else
            // This code will only be compiled for Release (App Store) builds.
            // It uses the standard production initializer.
            ContentView(viewModel: AnalysisViewModel())
            #endif
        }
    }
}
