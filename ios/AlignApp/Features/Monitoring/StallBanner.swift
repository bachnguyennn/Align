import SwiftUI
import UIKit

/// Shown at the top of Home and Live view while the sensor stream has stalled.
/// Icon plus text, and VoiceOver hears it once when it appears. It is removed by the
/// caller when data returns.
@MainActor
struct StallBanner: View {
    var body: some View {
        Card {
            StatusLabel(
                title: "No data from your AirPods",
                systemImage: "exclamationmark.triangle.fill",
                tint: Theme.caution
            )
            .font(.headline)
            Text("Monitoring is on hold. Check that both AirPods are in your ears and connected to this iPhone.")
                .font(.subheadline)
        }
        .accessibilityElement(children: .combine)
        .onAppear {
            UIAccessibility.post(
                notification: .announcement,
                argument: "No data from your AirPods. Monitoring is on hold."
            )
        }
    }
}

#Preview("Stall banner") {
    StallBanner()
        .padding()
}
