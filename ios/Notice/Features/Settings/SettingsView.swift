import SwiftUI
import UIKit

/// Settings: editable interests, a short privacy summary (full technical
/// disclosure tucked behind a disclosure group), a link to system location
/// settings, and the app version. Uses the app's own warm canvas rather
/// than the system's default grouped-list grey.
struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss
    @State private var selectedInterests: Set<Interest> = []
    @State private var showingBackgroundNoticingRationale = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Interest.allCases) { interest in
                        Toggle(isOn: bindingFor(interest)) {
                            Label(interest.title, systemImage: interest.symbolName)
                        }
                        .tint(Color.accent)
                    }
                } header: {
                    Text("Interests")
                } footer: {
                    Text("Choose what's worth interrupting your walk for.")
                }
                .listRowBackground(GlassListRowBackground())

                Section {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Open Location Settings", systemImage: "location")
                    }
                } header: {
                    Text("Location")
                }
                .listRowBackground(GlassListRowBackground())

                Section {
                    Toggle(isOn: backgroundNoticingBinding) {
                        Label("Background Noticing", systemImage: "bell.badge")
                    }
                    .tint(Color.accent)
                } header: {
                    Text("Background Noticing")
                } footer: {
                    Text("Off by default. When on, Notice checks occasionally as you move around and can notify you about something nearby, even with the app closed — a step up from \"only while actively walking.\"")
                }
                .listRowBackground(GlassListRowBackground())

                Section {
                    VStack(alignment: .leading, spacing: NoticeSpacing.sm) {
                        Text("Location is used only during an active Notice walk.")
                            .font(NoticeFont.bodySecondary())
                            .foregroundStyle(Color.inkPrimary)

                        DisclosureGroup("How your data is handled") {
                            VStack(alignment: .leading, spacing: NoticeSpacing.sm) {
                                privacyLine("Your rounded coordinates, only while you're actively noticing.")
                                privacyLine("The interests you've chosen.")
                                privacyLine("IDs of discoveries you've recently seen, so we don't repeat them.")
                                privacyLine("A random installation ID, unrelated to your identity, used only to prevent abuse.")
                                Text("Notice never sends your name, Apple ID, precise movement history, or any account information.")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.inkSecondary)
                                    .padding(.top, NoticeSpacing.xxs)
                            }
                            .padding(.top, NoticeSpacing.xs)
                        }
                        .tint(Color.accent)
                        .font(NoticeFont.bodySecondary())
                        .foregroundStyle(Color.inkPrimary)
                    }
                    .padding(.vertical, NoticeSpacing.xxs)
                } header: {
                    Text("Privacy")
                }
                .listRowBackground(GlassListRowBackground())

                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(appVersion)
                            .foregroundStyle(Color.inkSecondary)
                    }
                }
                .listRowBackground(GlassListRowBackground())

                #if DEBUG
                Section {
                    Button("Send Test Notification") {
                        environment.sendTestNotification()
                    }
                } header: {
                    Text("Debug")
                } footer: {
                    Text("Bypasses location/search entirely — tests only whether notification delivery itself works. Requests notification permission the first time.")
                }
                .listRowBackground(GlassListRowBackground())
                #endif
            }
            .scrollContentBackground(.hidden)
            .background(AmbientBackground().ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                selectedInterests = environment.selectedInterests
            }
            .sheet(isPresented: $showingBackgroundNoticingRationale) {
                BackgroundNoticingRationaleView(onContinue: { showingBackgroundNoticingRationale = false })
                    .presentationBackground(Color.canvas)
            }
        }
    }

    /// Turning on doesn't flip the persisted setting directly — it opens
    /// the rationale sheet, which is what actually requests permission and
    /// enables it (see `BackgroundNoticingRationaleView`). Turning off is
    /// immediate, no confirmation needed.
    private var backgroundNoticingBinding: Binding<Bool> {
        Binding(
            get: { environment.settings.backgroundNoticingEnabled },
            set: { isOn in
                if isOn {
                    showingBackgroundNoticingRationale = true
                } else {
                    environment.disableBackgroundNoticing()
                }
            }
        )
    }

    private func bindingFor(_ interest: Interest) -> Binding<Bool> {
        Binding(
            get: { selectedInterests.contains(interest) },
            set: { isOn in
                if isOn {
                    selectedInterests.insert(interest)
                } else {
                    selectedInterests.remove(interest)
                }
                environment.updateInterests(selectedInterests)
            }
        )
    }

    private func privacyLine(_ text: String) -> some View {
        HStack(alignment: .top, spacing: NoticeSpacing.xs) {
            Image(systemName: "circle.fill")
                .font(.system(size: 4))
                .foregroundStyle(Color.inkSecondary)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(Color.inkSecondary)
        }
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView()
        .environment(AppEnvironment.preview())
}
