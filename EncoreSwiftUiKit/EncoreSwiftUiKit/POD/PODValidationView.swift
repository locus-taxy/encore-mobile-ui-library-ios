import SwiftUI

public struct PODValidationView: View {
    let errorMessage: String
    let action: any PODValidationAction

    public init(errorMessage: String, action: any PODValidationAction) {
        self.errorMessage = errorMessage
        self.action = action
    }

    public var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 44))
                .foregroundColor(.orange)

            Text(errorMessage)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            HStack(spacing: 16) {
                EncoreButton(
                    label: String(localized: "Retry", bundle: BundleToken.bundle),
                    endIconName: nil,
                    variant: .outlined
                ) {
                    action.retry()
                }

                EncoreButton(
                    label: String(localized: "Continue Anyway", bundle: BundleToken.bundle),
                    endIconName: nil
                ) {
                    action.continueAnyway()
                }
            }
        }
        .padding()
    }
}
