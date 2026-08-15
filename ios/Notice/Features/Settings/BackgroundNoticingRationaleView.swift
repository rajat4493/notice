import SwiftUI

/// A distinct, explicit upgrade from "location only while actively
/// walking" to "Always," so the tradeoff is stated plainly before the
/// system permission prompts appear rather than silently expanding what
/// the app's other promises cover. Reused in two places: as a primary
/// step in first-launch onboarding (this is the app's actual primary
/// value — being nudged automatically, not just checked on demand — so it
/// belongs in the main flow, not hidden in Settings; see
/// `docs/PRESENTATION_SYSTEM.md`-adjacent product notes) and as a sheet
/// from Settings if turned on later. `onContinue` fires whether the user
/// enables it or taps "Not Now" — the caller decides what "continue"
/// means (advance to the next onboarding step, or dismiss a sheet).
struct BackgroundNoticingRationaleView: View {
    @Environment(AppEnvironment.self) private var environment
    let onContinue: () -> Void
    @State private var isRequesting = false

    var body: some View {
        VStack(spacing: NoticeSpacing.lg) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(Color.divider, lineWidth: 1.5)
                    .frame(width: 72, height: 72)
                CompassStarMark(size: 26, color: .accent)
            }
            .accessibilityHidden(true)

            Text("Notice things, even with the app closed.")
                .font(NoticeFont.editorialTitle())
                .foregroundStyle(Color.inkPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)

            VStack(alignment: .leading, spacing: NoticeSpacing.sm) {
                rationaleLine("This checks only occasionally as you move around — not continuously, and not a precise instant alert.")
                rationaleLine("Notice will ask for \"Always\" location access, a step up from \"While Using,\" plus permission to send notifications.")
                rationaleLine("You can turn this off anytime in Settings.")
            }
            .padding(.horizontal, NoticeSpacing.pageHorizontal)

            Spacer()
            Spacer()

            Button {
                Task { await requestAndDismiss() }
            } label: {
                if isRequesting {
                    ProgressView().tint(Color.onAccent)
                } else {
                    Text("Turn On")
                }
            }
            .buttonStyle(.noticePrimary)
            .disabled(isRequesting)
            .padding(.horizontal, NoticeSpacing.pageHorizontal)
            .accessibilityHint("Requests Always location and notification permission")

            Button("Not Now") { onContinue() }
                .buttonStyle(.noticeQuiet)
                .disabled(isRequesting)
        }
        .padding(.vertical, NoticeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas.ignoresSafeArea())
        .interactiveDismissDisabled(isRequesting)
    }

    private func requestAndDismiss() async {
        isRequesting = true
        await environment.enableBackgroundNoticing()
        isRequesting = false
        onContinue()
    }

    private func rationaleLine(_ text: String) -> some View {
        HStack(alignment: .top, spacing: NoticeSpacing.xs) {
            Image(systemName: "circle.fill")
                .font(.system(size: 4))
                .foregroundStyle(Color.inkSecondary)
                .padding(.top, 6)
            Text(text)
                .font(NoticeFont.bodySecondary())
                .foregroundStyle(Color.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview {
    BackgroundNoticingRationaleView(onContinue: {})
        .environment(AppEnvironment.preview())
}
