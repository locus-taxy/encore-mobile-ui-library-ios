import SwiftUI

#Preview("EncoreProgressButton-States") {
    EncoreProgressButtonStatesPreview()
}

#Preview("EncoreProgressButton-SheetFooter") {
    EncoreProgressButtonSheetFooterPreview()
}

#Preview("EncoreProgressButton-Live") {
    VStack(spacing: Spacing.spacing16) {
        EncoreProgressButton(label: "Go to next stop", action: {})
        EncoreProgressButton(label: "View break", duration: 5, action: {})
    }
    .padding(Spacing.spacing16)
    .preferredColorScheme(.light)
}

struct EncoreProgressButtonStatesPreview: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.spacing16) {
                row("Idle · 0%") {
                    EncoreProgressButton(label: "Go to next stop", previewProgress: 0, previewState: .idle)
                }
                row("Running · 50%") {
                    EncoreProgressButton(label: "Go to next stop", previewProgress: 0.5, previewState: .running)
                }
                row("Paused · 40%") {
                    EncoreProgressButton(label: "View break", previewProgress: 0.4, previewState: .paused)
                }
                row("Completed · 100%") {
                    EncoreProgressButton(label: "Go to stop list", previewProgress: 1, previewState: .completed)
                }
                row("Loading") {
                    EncoreProgressButton(label: "Go to next stop", previewProgress: 0, previewState: .loading)
                }
                row("Disabled") {
                    EncoreProgressButton(label: "Go to next stop", previewProgress: 0.5, previewState: .paused)
                        .disabled(true)
                }
                row("Edge case, not product copy · label too long") {
                    EncoreProgressButton(
                        label: "Truncation check: a label far longer than any real one",
                        previewProgress: 0.6,
                        previewState: .running
                    )
                }
            }
            .padding(Spacing.spacing16)
        }
        .background(Color.encore("Background/Default"))
        .preferredColorScheme(.light)
    }

    private func row(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.spacing8) {
            Text(title)
                .typography(Typography.body2)
                .foregroundColor(Color.encore("Text/Secondary"))
            content()
        }
    }
}

struct EncoreProgressButtonSheetFooterPreview: View {
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Rectangle()
                .fill(Color.encore("Divider"))
                .frame(height: 1)
            VStack(spacing: Spacing.spacing8) {
                EncoreProgressButton(label: "Go to next stop", previewProgress: 0.5, previewState: .running)
                EncoreButton(
                    label: "Go to stop list",
                    endIconName: nil,
                    variant: .text,
                    size: .large,
                    action: {}
                )
            }
            .padding(Spacing.spacing16)
        }
        .background(Color.encore("Background/Default"))
        .preferredColorScheme(.light)
    }
}
