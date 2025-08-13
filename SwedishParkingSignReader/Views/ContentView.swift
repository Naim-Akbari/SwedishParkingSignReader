import SwiftUI

struct ContentView: View {
    
    @StateObject var viewModel: AnalysisViewModel
    @State private var isShowingCamera = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    imageDisplayView
                    resultsView
                }
                .padding()
            }
            .navigationTitle(Text("app_title"))
            .safeAreaInset(edge: .bottom) { bottomBar }
            .background(Color(.systemGroupedBackground))
            .fullScreenCover(isPresented: $isShowingCamera) {
                CameraView { capturedImage in
                    viewModel.didCapture(image: capturedImage)
                }
            }
            .onAppear(perform: viewModel.onAppear)
        }
    }
    
    // MARK: - Subviews
    
    @ViewBuilder
    private var imageDisplayView: some View {
        if let image = viewModel.capturedImage {
            Image(uiImage: image)
                .resizable().scaledToFit().frame(maxHeight: 250)
                .clipShape(RoundedRectangle(cornerRadius: 12)).shadow(radius: 5)
                .accessibilityLabel(Text("captured_image_accessibility_label"))
        } else {
            InitialPlaceholderView()
        }
    }
    
    @ViewBuilder
    private var resultsView: some View {
        switch viewModel.viewState {
        case .idle: EmptyView()
        // **FIXED**: Pass the localization key directly to ProgressView.
        // It does not accept a Text view in this initializer.
        case .processing: ProgressView("analyzing_sign_message").padding(.top, 40)
        case .success(let result):
            ResultCardView(result: result)
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
        case .failure(let error):
            let errorResult = ParkingResult(status: .conditional, message: NSLocalizedString("analysis_failed_message", comment: ""), detailedReasoning: error, parsedRule: .init())
            ResultCardView(result: errorResult)
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
        }
    }
    
    private var bottomBar: some View {
            VStack(spacing: 16) {
                let buttonTitleKey = viewModel.capturedImage == nil ? "scan_new_sign_button_title" : "scan_another_sign_button_title"
                
                Button {
                    if viewModel.capturedImage != nil { viewModel.clearAndRescan() }
                    isShowingCamera = true
                } label: {
                    Label(LocalizedStringKey(buttonTitleKey), systemImage: "camera.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large)
                .tint(viewModel.capturedImage == nil ? .accentColor : .blue)
                .accessibilityIdentifier("scan_new_sign_button")

                // **NEW**: This button is only visible in DEBUG builds.
                // It allows our UI test to simulate a successful image capture
                // without ever launching the real camera.
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-ui_testing") {
                    Button("Mock Capture (UI Test Only)") {
                        // We directly call the ViewModel's method with a dummy image.
                        viewModel.didCapture(image: UIImage())
                    }
                    .accessibilityIdentifier("mock_capture_button")
                }
                #endif

                Text("disclaimer_text")
                    .font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center)
            }
            .padding().background(.bar)
        }
    
}

// MARK: - Reusable View Components

private struct InitialPlaceholderView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(.thinMaterial).frame(height: 250)
            VStack(spacing: 12) {
                Image(systemName: "camera.viewfinder").font(.system(size: 50))
                Text("Scan a Parking Sign").font(.headline)
            }.foregroundColor(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("placeholder_image_accessibility_label"))
    }
}

private struct ResultCardView: View {
    let result: ParkingResult
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: statusIcon.name).font(.title.bold())
                
                // Use the localizedMessage computed property from ParkingResult.
                // This is correct because it returns a Text view.
                result.localizedMessage
                    .font(.title2).fontWeight(.bold)
            }
            .foregroundColor(statusIcon.color)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("result_message_text")
            
            Divider()
            
            Text(result.staticDescription)
                .font(.callout).foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("detailed_reasoning_text")
        }
        .padding().background(.background)
        .cornerRadius(16).shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
    
    private var statusIcon: (name: String, color: Color) {
        switch result.status {
        case .allowed: return ("checkmark.circle.fill", .green)
        case .notAllowed: return ("xmark.octagon.fill", .red)
        case .conditional: return ("exclamationmark.triangle.fill", .orange)
        }
    }
}
