import Foundation
import RealWorld
import Omnishell
import SwiftUI

@available(iOS 16.0, *)
@MainActor
final class RealWorldDivViewModel: ObservableObject {
    @Published var renderRevision: Int = 0
    let app: RealWorldNativeApp

    init() {
        let app = RealWorldNativeApp()
        self.app = app
        app.divKitHost.delegate.onHostUpdated = { [weak self] in
            Task { @MainActor [weak self] in
                self?.renderRevision &+= 1
            }
        }
        app.start()
    }
}

@available(iOS 16.0, *)
@main
struct RealWorldIosApp: App {
    @StateObject private var viewModel = RealWorldDivViewModel()

    var body: some Scene {
        WindowGroup("Conduit · DivKit") {
            OmnishellDivView(host: viewModel.app.divKitHost.delegate, revision: viewModel.renderRevision)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
