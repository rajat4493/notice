import SwiftUI

/// Ready state, shown on every returning launch. Large greeting based on
/// time of day, discreet area name, primary "Start Noticing" control, and
/// small secondary entry points to Interests/Settings that never compete
/// visually with the primary action.
struct HomeView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showingSettings = false
    @State private var showingInterests = false
    @State private var isWalking = false

    /// Resolved from the user's most recent walk (reverse-geocoded
    /// on-device, never sent to Notice's own backend) so the greeting
    /// reflects where they actually are within Gdańsk. Before any walk has
    /// ever happened, there's nothing to base this on yet — Notice only
    /// requests location during an active walk, never proactively — so it
    /// falls back to just the city.
    private var areaName: String { environment.settings.lastKnownAreaName ?? "Gdańsk" }

    /// Home has no `Discovery` to resolve a style from, so it gets a
    /// simpler two-way check (see `docs/PRESENTATION_SYSTEM.md`): the
    /// accessibility override still wins outright, then it's just "is it
    /// night" — no distinct "calm" Home layout exists because there's
    /// nothing here rich enough to need restraining beyond that override.
    private var isNightCinematic: Bool {
        guard !reduceMotion, !reduceTransparency, !dynamicTypeSize.isAccessibilitySize else { return false }
        return NightHours.isNight()
    }

    var body: some View {
        ZStack {
            AmbientBackground().ignoresSafeArea()

            VStack(spacing: NoticeSpacing.lg) {
                HStack {
                    Spacer()
                    Button {
                        showingSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                            .labelStyle(.iconOnly)
                            .frame(minWidth: NoticeSpacing.minTapTarget, minHeight: NoticeSpacing.minTapTarget)
                    }
                    .buttonStyle(.noticeQuiet)
                    .accessibilityLabel("Settings")
                }
                .padding(.horizontal, NoticeSpacing.sm)

                Spacer()

                VStack(spacing: NoticeSpacing.md) {
                    CompassStarMark(size: 26, color: .highlight)
                        .padding(.bottom, NoticeSpacing.xs)

                    VStack(spacing: NoticeSpacing.xxs) {
                        Text(greetingLine1())
                            .font(NoticeFont.editorialTitle())
                            .foregroundStyle(Color.inkPrimary)
                        Text(greetingLine2)
                            .font(NoticeFont.editorialTitle())
                            .foregroundStyle(Color.inkPrimary)
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                    Text(locationLine)
                        .eyebrowStyle()
                        .foregroundStyle(Color.inkSecondary)

                    Button("My Interests") {
                        showingInterests = true
                    }
                    .buttonStyle(.noticePill)
                    .accessibilityHint("Choose what's worth interrupting your walk for")
                }
                .padding(.horizontal, NoticeSpacing.pageHorizontal)

                Spacer()

                StartNoticingPortal {
                    isWalking = true
                }
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
            }
            .padding(.vertical, NoticeSpacing.lg)
        }
        .sheet(isPresented: $showingInterests) {
            SettingsInterestsSheet()
                .presentationBackground(Color.canvas)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .presentationBackground(Color.canvas)
        }
        .fullScreenCover(isPresented: $isWalking) {
            WalkView(onDismiss: {
                isWalking = false
                environment.refreshSettings()
            })
        }
        // Night-cinematic: this app's own existing dark-mode palette,
        // forced on regardless of system appearance, exactly like
        // `DiscoveryCardView` — same screen, same illustrations, same
        // "Start Noticing" control, just the atmosphere shifts after dark.
        // See `ConditionalDarkColorScheme` for why this isn't
        // `.preferredColorScheme` — that modifier's window/trait side
        // effect reproducibly broke sheet presentation elsewhere in the
        // app (DiscoveryCardView) under UI test automation.
        .conditionalDarkColorScheme(isNightCinematic)
    }

    private var locationLine: String { areaName }

    private func greetingLine1() -> String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return "Good morning."
        case 12..<17: return "Good afternoon."
        default: return "Good evening."
        }
    }

    private var greetingLine2: String { "Shall we notice Gdańsk?" }
}

#Preview {
    HomeView()
        .environment(AppEnvironment.preview())
}
