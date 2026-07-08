import CaptureEngine
import SwiftUI

@main
struct SpotliteApp: App {
    @StateObject private var controller = SpotliteController()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(controller)
                .frame(minWidth: 380, minHeight: 280)
        }
        .windowResizability(.contentSize)

        MenuBarExtra("Spotlite", systemImage: "rectangle.dashed.badge.record") {
            Button("New Capture Region") {
                controller.newCaptureRegion()
            }
            .disabled(!controller.hasPermission)

            Toggle("Lock to 16:9", isOn: $controller.lockToWidescreen)

            if controller.isCapturing {
                Button("Stop Sharing") {
                    controller.stopCapture()
                }
            }

            Divider()

            Button("Quit Spotlite") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var controller: SpotliteController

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

            if controller.hasPermission {
                Label("Screen Recording permission granted", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                VStack(spacing: 8) {
                    Button("Grant Screen Recording Permission") {
                        controller.requestPermission()
                    }
                    Text("Enable **Spotlite** in System Settings → Privacy & Security → Screen Recording, then quit and reopen the app.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }

            HStack(spacing: 12) {
                Button("New Capture Region…") {
                    controller.newCaptureRegion()
                }
                .keyboardShortcut("n")
                .disabled(!controller.hasPermission)

                if controller.isCapturing {
                    Button("Stop", role: .destructive) {
                        controller.stopCapture()
                    }
                }
            }

            Toggle("Lock region to 16:9", isOn: $controller.lockToWidescreen)
                .toggleStyle(.switch)
                .disabled(!controller.hasPermission)

            if let error = controller.lastError {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

        }
        .padding(32)
    }
}
