import ActivityKit
import SwiftUI
import UIKit

@main
struct TokenProbe: App {
    @UIApplicationDelegateAdaptor(Registration.self) private var registration

    var body: some Scene {
        WindowGroup {
            ProbeView(registration: registration)
        }
    }
}

final class Registration: NSObject, UIApplicationDelegate, ObservableObject {
    @Published var status = "pending"

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken token: Data) {
        status = token.isEmpty ? "empty" : "received"
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        status = "error(\((error as NSError).code))"
    }
}

private struct ProbeView: View {
    typealias Session = Activity<TimerAttributes>
    @ObservedObject var registration: Registration
    @State private var config = "pending"
    @State private var tokenReceived = false
    @State private var finished = false

    var body: some View {
        VStack {
            Text("ActivityKit · APNs")
            Text("enabled=\(ActivityAuthorizationInfo().areActivitiesEnabled.description) config=\(config) registration=\(registration.status) pushToStart=\(tokenReceived ? "received" : "missing")")
                .accessibilityIdentifier("report")
            if finished {
                Text("Complete").accessibilityIdentifier("complete")
            }
        }
        .task {
            for await token in Session.pushToStartTokenUpdates where !token.isEmpty {
                tokenReceived = true
                break
            }
        }
        .task {
            UIApplication.shared.registerForRemoteNotifications()
            config = await checkNetwork()
        }
        .task {
            // The token may already be cached when we subscribe to the sequence.
            let deadline = ContinuousClock.now + .seconds(60)
            repeat {
                if let token = Session.pushToStartToken, !token.isEmpty {
                    tokenReceived = true
                }
                if tokenReceived && config != "pending" && registration.status != "pending" { break }
                try? await Task.sleep(for: .seconds(1))
            } while !Task.isCancelled && ContinuousClock.now < deadline
            finished = true
        }
    }

    private func checkNetwork() async -> String {
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        do {
            let url = URL(string: "https://init.sandbox.push.apple.com/bag?v=1")!
            let request = URLRequest(url: url, timeoutInterval: 12)
            let (_, response) = try await session.data(for: request)
            return "HTTP\((response as? HTTPURLResponse)?.statusCode ?? 0)"
        } catch {
            return "error(\((error as NSError).code))"
        }
    }
}
