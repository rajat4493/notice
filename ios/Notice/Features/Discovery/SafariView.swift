import SwiftUI
import SafariServices
import UIKit

/// Thin `SFSafariViewController` wrapper so source links open in-app
/// without leaving Notice or requiring a custom web view.
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        // Without an explicit tint, Safari's bar chrome falls back to a
        // stark system default that clashes with the app's warm palette —
        // visible as an odd dark/black flash during the sheet's
        // presentation transition. Matching it to the app's own colors
        // fixes that.
        controller.preferredControlTintColor = UIColor(Color.accent)
        controller.preferredBarTintColor = UIColor(Color.canvas)
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
