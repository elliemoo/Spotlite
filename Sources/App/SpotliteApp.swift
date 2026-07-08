import CaptureEngine
import SwiftUI

@main
struct SpotliteApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 360, minHeight: 220)
        }
        .windowResizability(.contentSize)
    }
}

struct ContentView: View {
    @State private var hasPermission = CaptureEngine.hasScreenRecordingPermission()

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.dashed.badge.record")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)

            Text("Spotlite")
                .font(.title.bold())

            Text("Draw a region of your screen and share it as its own window.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            if hasPermission {
                Label("Screen Recording permission granted", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Grant Screen Recording Permission") {
                    CaptureEngine.requestScreenRecordingPermission()
                    hasPermission = CaptureEngine.hasScreenRecordingPermission()
                }
            }

            Button("New Capture Region…") {
                // TODO: SelectionOverlayController.beginSelection → CaptureEngine.start
                //       → MirrorWindowController.display(frame:)
            }
            .disabled(!hasPermission)
        }
        .padding(32)
    }
}
