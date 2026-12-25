@testable import EncoreSwiftUiKit
import CryptoKit
import UIKit
import XCTest

/// Fails when the generated disco-ui colours are stale or were edited by hand.
/// Fix: run `python3 -I tools/disco-tokens/gen_disco_tokens.py` from the repo root.
@MainActor
final class DiscoTokensFreshnessTests: XCTestCase {

    /// EncoreSwiftUiKit/EncoreSwiftUiKitTests/<this file> -> repo root.
    private let repoRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    func testGeneratedSwiftMatchesItsInputs() throws {
        let tools = repoRoot.appendingPathComponent("tools/disco-tokens")
        var inputs = Data()
        for name in ["tokens.css", "tailwind-colors.css", "mapping.json", "gen_disco_tokens.py"] {
            inputs.append(try Data(contentsOf: tools.appendingPathComponent(name)))
            inputs.append(0)
        }
        let path = "EncoreSwiftUiKit/EncoreSwiftUiKit/Common/DiscoTokens.swift"
        let text = try String(contentsOf: repoRoot.appendingPathComponent(path), encoding: .utf8)
        let header = try XCTUnwrap(text.split(separator: "\n", maxSplits: 1).first.map(String.init))
        let body = String(text.dropFirst(header.count + 1))

        func hash(after label: String) -> String? {
            guard let range = header.range(of: "\(label): ") else { return nil }
            return String(header[range.upperBound...].prefix(64))
        }
        XCTAssertEqual(hash(after: "inputs-sha256"), sha256(inputs),
                       "\(path) is stale: tokens.css, tailwind-colors.css, mapping.json or the generator changed. Rerun the generator.")
        XCTAssertEqual(hash(after: "body-sha256"), sha256(Data(body.utf8)),
                       "\(path) was edited by hand. Change mapping.json or tokens.css and rerun the generator.")
    }

    func testMappedColourSetsHoldTheirDiscoValues() throws {
        try assertColourSets(DiscoTokens.semanticAliases, in: .light)
    }

    func testMappedColourSetsHoldTheirDarkValues() throws {
        try assertColourSets(DiscoTokens.darkAliases, in: .dark)
        XCTAssertEqual(DiscoTokens.darkAliases["Primary/Main"], 0xFF7C86FF)
        XCTAssertEqual(DiscoTokens.darkAliases["Primary/ContrastText"], 0xFF09090B)
        // A labelled fill matches the web; links and icons keep the lighter indigo above.
        XCTAssertEqual(DiscoTokens.darkAliases["Primary/Fill"], 0xFF372AAC)
        XCTAssertEqual(DiscoTokens.darkAliases["Primary/OnFill"], 0xFFEEF2FF)
        // disco-ui's dark status chip: color-mix() of the bold blue and the page.
        XCTAssertEqual(DiscoTokens.darkAliases["Status/Blue"], 0xFF121F3A)
    }

    private func assertColourSets(_ expected: [String: UInt32], in style: UIUserInterfaceStyle) throws {
        XCTAssertFalse(expected.isEmpty)
        let traits = UITraitCollection(userInterfaceStyle: style)
        for (name, argb) in expected.sorted(by: { $0.key < $1.key }) {
            let colour = try XCTUnwrap(UIColor(named: name, in: BundleToken.bundle, compatibleWith: traits),
                                       "no colour set named \(name)").resolvedColor(with: traits)
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            XCTAssertTrue(colour.getRed(&r, green: &g, blue: &b, alpha: &a))
            let got = (UInt32((a * 255).rounded()) << 24) | (UInt32((r * 255).rounded()) << 16)
                | (UInt32((g * 255).rounded()) << 8) | UInt32((b * 255).rounded())
            XCTAssertEqual(got, argb, String(format: "%@ holds %08X, mapping.json says %08X", name, got, argb))
        }
    }
}
