@testable import EncoreSwiftUiKit
import SwiftUI
import XCTest

final class LTextFieldTests: XCTestCase {

    // MARK: - Helpers

    @MainActor private func makeField(variant: LTextFieldVariant, isRequired: Bool = false) -> LTextField {
        var stored = ""
        let binding = Binding<String>(get: { stored }, set: { stored = $0 })
        return LTextField(
            value: binding,
            onValueChange: { _ in },
            variant: variant,
            isRequired: isRequired
        )
    }

    // MARK: - Placeholder contrast

    @MainActor func testPlaceholderIsReadableOnTheFieldInLightAndDark() throws {
        for variant in [LTextFieldVariant.standard, .password] {
            for style in [UIUserInterfaceStyle.light, .dark] {
                let field = LTextField(value: .constant(""), onValueChange: { _ in }, variant: variant, placeholder: "Hint")
                let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 200))
                window.overrideUserInterfaceStyle = style
                window.rootViewController = UIHostingController(rootView: field)
                window.isHidden = false
                window.layoutIfNeeded()

                let input = try XCTUnwrap(textField(in: window))
                let hint = try XCTUnwrap(input.attributedPlaceholder)
                let color = try XCTUnwrap(hint.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? UIColor)
                let ratio = contrast(color, UIColor(Color.encore("Background/Default")), UITraitCollection(userInterfaceStyle: style))
                XCTAssertGreaterThanOrEqual(ratio, 3, "\(variant), \(style == .dark ? "dark" : "light")")
            }
        }
    }

    @MainActor private func textField(in view: UIView) -> UITextField? {
        (view as? UITextField) ?? view.subviews.lazy.compactMap { self.textField(in: $0) }.first
    }

    /// WCAG contrast of `front` drawn on opaque `back`.
    private func contrast(_ front: UIColor, _ back: UIColor, _ traits: UITraitCollection) -> Double {
        func channels(_ color: UIColor) -> [Double] {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            color.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
            return [r, g, b, a].map(Double.init)
        }
        func luminance(_ rgb: [Double]) -> Double {
            let linear = rgb.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        let f = channels(front), b = channels(back)
        let drawn = (0 ..< 3).map { f[$0] * f[3] + b[$0] * (1 - f[3]) }
        let pair = [luminance(drawn), luminance(Array(b[0 ..< 3]))].sorted()
        return (pair[1] + 0.05) / (pair[0] + 0.05)
    }

    // MARK: - Filter behavior

    @MainActor func testStandardFilter_passesAllInputUnchanged() {
        let field = makeField(variant: .standard)
        XCTAssertEqual(field.filter("Hello, World! 123"), "Hello, World! 123")
        XCTAssertEqual(field.filter(""), "")
        XCTAssertEqual(field.filter("emoji ✓"), "emoji ✓")
    }

    @MainActor func testNumberFilter_onlyDigitsPass() {
        let field = makeField(variant: .number)
        XCTAssertEqual(field.filter("abc123def456"), "123456")
        XCTAssertEqual(field.filter("12.34"), "1234")
        XCTAssertEqual(field.filter("no digits"), "")
        XCTAssertEqual(field.filter("0987"), "0987")
    }

    @MainActor func testDecimalFilter_oneSeparatorAllowed() {
        let field = makeField(variant: .decimal)
        XCTAssertEqual(field.filter("12.34"), "12.34")
        XCTAssertEqual(field.filter("12,34"), "12,34")
        // Only the first separator is kept
        XCTAssertEqual(field.filter("12.34.56"), "12.3456")
        XCTAssertEqual(field.filter("12.34,56"), "12.3456")
        XCTAssertEqual(field.filter("abc12.3xy"), "12.3")
    }

    @MainActor func testPINFilter_maxSixDigits() {
        let field = makeField(variant: .pin)
        XCTAssertEqual(field.filter("123456"), "123456")
        XCTAssertEqual(field.filter("1234567890"), "123456")
        XCTAssertEqual(field.filter("12ab34cd56ef78"), "123456")
        XCTAssertEqual(field.filter("12"), "12")
    }

    @MainActor func testPaymentFormat_insertsSpaceEveryFourDigits() {
        let field = makeField(variant: .payment)
        XCTAssertEqual(field.filter("1234"), "1234")
        XCTAssertEqual(field.filter("12345"), "1234 5")
        XCTAssertEqual(field.filter("12345678"), "1234 5678")
        XCTAssertEqual(field.filter("1234567890123456"), "1234 5678 9012 3456")
    }

    @MainActor func testPaymentFormat_maxSixteenDigits() {
        let field = makeField(variant: .payment)
        // 20 digits supplied, only 16 should remain (formatted to 19 chars including 3 spaces)
        let formatted = field.filter("12345678901234567890")
        XCTAssertEqual(formatted, "1234 5678 9012 3456")
        XCTAssertEqual(formatted.count, 19)
        // Non-digits stripped before grouping
        XCTAssertEqual(field.filter("4111-1111-1111-1111"), "4111 1111 1111 1111")
    }

    @MainActor func testPaymentFormat_emptyAndShortInputs() {
        let field = makeField(variant: .payment)
        XCTAssertEqual(field.filter(""), "")
        XCTAssertEqual(field.filter("1"), "1")
        XCTAssertEqual(field.filter("123"), "123")
        XCTAssertEqual(field.filter("abcd"), "")
    }

    @MainActor func testMultilineVariant_returnsInputUnchangedFromFilter() {
        // Multiline doesn't go through filter() in production (uses editorBinding),
        // but the filter switch falls through to default — verify it preserves input.
        let field = makeField(variant: .multiline)
        XCTAssertEqual(field.filter("line1\nline2"), "line1\nline2")
    }

    // MARK: - Required label flag

    @MainActor func testIsRequired_flagIsExposed() {
        let required = makeField(variant: .standard, isRequired: true)
        let optional = makeField(variant: .standard, isRequired: false)
        XCTAssertTrue(required.isRequired)
        XCTAssertFalse(optional.isRequired)
    }
}
