import SwiftUI

/// Four toggleable interest chips. All selected by default except "Dark
/// stories and legends", per the product brief.
struct InterestSelectionView: View {
    @Binding var selectedInterests: Set<Interest>
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: NoticeSpacing.lg) {
            VStack(spacing: NoticeSpacing.xs) {
                Text("What's worth interrupting your walk for?")
                    .font(NoticeFont.editorialTitle(size: 26))
                    .foregroundStyle(Color.inkPrimary)
                    .multilineTextAlignment(.center)
                Text("Pick as many as you like. You can change these anytime in Settings.")
                    .font(NoticeFont.bodySecondary())
                    .foregroundStyle(Color.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, NoticeSpacing.xl)
            .padding(.horizontal, NoticeSpacing.pageHorizontal)

            VStack(spacing: NoticeSpacing.sm) {
                ForEach(Interest.allCases) { interest in
                    InterestChip(
                        interest: interest,
                        isSelected: selectedInterests.contains(interest)
                    ) {
                        toggle(interest)
                    }
                }
            }
            .padding(.horizontal, NoticeSpacing.pageHorizontal)

            Spacer()

            Button("Continue") { onContinue() }
                .buttonStyle(.noticePrimary)
                .disabled(selectedInterests.isEmpty)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
                .accessibilityHint(selectedInterests.isEmpty ? "Select at least one interest to continue" : "")
        }
        .padding(.bottom, NoticeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvas.ignoresSafeArea())
    }

    private func toggle(_ interest: Interest) {
        if selectedInterests.contains(interest) {
            selectedInterests.remove(interest)
        } else {
            selectedInterests.insert(interest)
        }
    }
}

private struct InterestChip: View {
    let interest: Interest
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: NoticeSpacing.sm) {
                Image(systemName: interest.symbolName)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color.accent)
                    .frame(width: 26)

                Text(interest.title)
                    .font(NoticeFont.body())
                    .foregroundStyle(Color.inkPrimary)
                    .multilineTextAlignment(.leading)

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.accent : Color.divider)
            }
            .padding(.horizontal, NoticeSpacing.md)
            .frame(minHeight: NoticeSpacing.minTouchTarget)
            .background(
                RoundedRectangle(cornerRadius: NoticeSpacing.buttonCornerRadius, style: .continuous)
                    .fill(isSelected ? Color.accent.opacity(0.08) : Color.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: NoticeSpacing.buttonCornerRadius, style: .continuous)
                    .strokeBorder(isSelected ? Color.accent.opacity(0.5) : Color.divider, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(interest.title)
        // `Button` already conveys the `.isButton` trait natively; adding it
        // again here caused SwiftUI to synthesize a duplicate nested
        // accessibility node for the selected state (surfaced as "Multiple
        // matching elements found" in XCUITest), so only add `.isSelected`.
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(isSelected ? "Selected. Double tap to deselect." : "Double tap to select.")
    }
}

#Preview {
    InterestSelectionView(selectedInterests: .constant(Interest.defaultSelected), onContinue: {})
}
