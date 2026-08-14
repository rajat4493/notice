import SwiftUI

/// Distinguishes permission-denied from offline/backend-unavailable states,
/// since the brief calls out they must read differently to the user.
struct WalkErrorView: View {
    let error: WalkError
    let onRetry: () -> Void
    let onOpenSettings: () -> Void
    let onEndWalk: () -> Void

    var body: some View {
        switch error {
        case .permissionDenied, .permissionRestricted:
            PermissionDeniedView(onOpenSettings: onOpenSettings)
        case .offline, .server, .decodingFailed, .unknown:
            OfflineView(onRetry: onRetry, onEndWalk: onEndWalk)
        }
    }
}

/// Explains the value lost when location is denied, with a one-tap deep
/// link to iOS Settings. V1 does not offer a manual-location workaround.
private struct PermissionDeniedView: View {
    let onOpenSettings: () -> Void

    var body: some View {
        VStack(spacing: NoticeSpacing.lg) {
            Spacer()

            Image(systemName: "location.slash")
                .font(.system(size: 40, weight: .medium))
                .foregroundStyle(Color.inkSecondary)
                .accessibilityHidden(true)

            Text("Notice needs your location")
                .font(NoticeFont.directional())
                .foregroundStyle(Color.inkPrimary)
                .multilineTextAlignment(.center)

            Text("Without location access, Notice can't tell what's nearby. Turn on location access in Settings to keep noticing.")
                .font(NoticeFont.bodySecondary())
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)

            Spacer()

            Button("Open Settings") { onOpenSettings() }
                .buttonStyle(.noticePrimary)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
                .accessibilityHint("Opens the iOS Settings app to change location permission")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Calm retry state for connectivity issues, distinct from "no result" and
/// explicitly not implying location itself failed — that's the separate
/// `PermissionDeniedView` branch above.
private struct OfflineView: View {
    let onRetry: () -> Void
    let onEndWalk: () -> Void

    var body: some View {
        VStack(spacing: NoticeSpacing.lg) {
            Spacer()

            BrokenSignalMark(size: 48)

            Text("We lost the thread.")
                .font(NoticeFont.editorialTitle(size: 26))
                .foregroundStyle(Color.inkPrimary)
                .multilineTextAlignment(.center)

            Text("Your walk is still active. We'll try to reconnect.")
                .font(NoticeFont.bodySecondary())
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)

            Spacer()

            VStack(spacing: NoticeSpacing.sm) {
                Button("Try again") { onRetry() }
                    .buttonStyle(.noticePrimary)

                Button("End walk") { onEndWalk() }
                    .buttonStyle(.noticeSecondary)
            }
            .padding(.horizontal, NoticeSpacing.pageHorizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    WalkErrorView(error: .offline, onRetry: {}, onOpenSettings: {}, onEndWalk: {})
        .background(Color.canvas)
}
