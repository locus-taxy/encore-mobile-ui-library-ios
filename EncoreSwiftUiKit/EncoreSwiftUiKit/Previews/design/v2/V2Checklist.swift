import SwiftUI

// MARK: - P2 The checklist workflow
//
// Canonical source: the `Checklist ✅` page, section `Linear` (2751:168775). The V2 board only draws
// a `Checklist` placeholder, so every measurement below comes from that page.
//
// Geometry, uniform across all five item types (frame 06, 2751:169241):
//   section      full width, 1pt seam between sections, 16 inset
//   header       328 × 92 — counter row 20, gap 4, title 24, gap 4, help 40 (two 20pt lines)
//   header→field 16
//   field        signature 80 × 80 · OTP 328 × 56 · photo 272 × 80 · choice 328 × 170 · rating 200 × 40
//   footer       <DialogActions> 360 × 110 — taller than the usual 84 because it carries the caption
//
// The submit CTA is gated on the MANDATORY items only, and says so in the caption. That gate lives
// in the model (`V2ChecklistModel.canSubmit`), not in the page, so every checklist inherits it.

enum V2ChecklistField {
    case signature
    case otp(digits: Int)
    case photo
    case choice([String])
    case rating(max: Int)
    /// Free text (failure checklist Remarks). The prototype fills a dummy answer on tap.
    case text

    /// The field's own drawn height, from the `Checklist Item` instance in frame 06.
    var height: CGFloat {
        switch self {
        case .signature: return 80
        case .otp:       return 56
        case .photo:     return 80
        case .choice:    return 170
        case .rating:    return 40
        case .text:      return 80
        }
    }
}

enum V2ChecklistValue: Equatable {
    case empty
    case signed
    case otp(String)
    case photo(Int)
    case choice(Int)
    case rating(Int)
    case text(String)

    var isFilled: Bool {
        switch self {
        case .empty:            return false
        case .otp(let s):       return !s.isEmpty
        case .photo(let n):     return n > 0
        case .rating(let n):    return n > 0
        case .text(let s):      return !s.isEmpty
        case .signed, .choice:  return true
        }
    }
}

struct V2ChecklistItem: Identifiable {
    let id: String
    var title: String
    var help: String
    var mandatory: Bool = true
    var field: V2ChecklistField
    var value: V2ChecklistValue = .empty
    /// Small link under the field (e.g. "Didn't receive OTP? Resend").
    var footnote: String? = nil
    /// Shown, not editable: Reason of Failure, preselected from the action tapped (IKEA, 7 Dec).
    var locked: Bool = false
    /// A conditional question under the one before it, drawn as a follow-up card (1A, 1B…).
    var followUp: Bool = false
    /// Shown only while another choice item holds this answer (IKEA's conditional failure checklist).
    var visibleWhen: (item: String, choice: Int)? = nil

    var isDone: Bool { value.isFilled }

    /// The answer as the collapsed card shows it, in a read-only box.
    var answerText: String? {
        switch (field, value) {
        case (.choice(let o), .choice(let i)) where o.indices.contains(i): return o[i]
        case (_, .signed):         return "Signed"
        case (_, .photo(let n)) where n > 0: return n == 1 ? "1 photo" : "\(n) photos"
        case (_, .text(let t)) where !t.isEmpty: return t
        case (_, .otp(let t)) where !t.isEmpty: return t
        case (_, .rating(let n)) where n > 0: return "\(n) of 5"
        default: return nil
        }
    }
}

struct V2ChecklistModel {
    var title: String
    var cta: String
    /// Prototype callout shown under the nav bar, e.g. when the content is placeholder data.
    var notice: String? = nil
    /// A plain button instead of the swipe: a step that doesn't commit anything yet (DP-9877).
    var buttonCTA: Bool = false
    var items: [V2ChecklistItem]
    /// Figma checklist style (DP-12080, Himadri): one card per question, follow-ups as 1A/1B cards,
    /// answered cards collapsed with the answer in a read-only box.
    var cards: Bool = false

    private func choice(_ id: String) -> Int? {
        if case .choice(let i)? = items.first(where: { $0.id == id })?.value { return i }
        return nil
    }

    /// The questions on screen: a conditional one only while its condition holds.
    var visibleItems: [V2ChecklistItem] {
        items.filter { item in item.visibleWhen.map { choice($0.item) == $0.choice } ?? true }
    }

    /// "1/3", or "1A/3" for a follow-up. The total counts the main questions only.
    func number(of id: String) -> String {
        let shown = visibleItems
        let total = shown.filter { !$0.followUp }.count
        var n = 0, letter = 0
        for item in shown {
            if item.followUp { letter += 1 } else { n += 1; letter = 0 }
            if item.id == id {
                let suffix = letter > 0 ? String(UnicodeScalar(UInt8(64 + letter))) : ""
                return "\(n)\(suffix)/\(total)"
            }
        }
        return ""
    }

    /// Re-run the conditions after any answer changes: a hidden question keeps no answer.
    mutating func applyRules() {
        let shown = Set(visibleItems.map(\.id))
        for k in items.indices where !shown.contains(items[k].id) { items[k].value = .empty }
    }

    /// The fail action the rider left as the first answer.
    var chosenAction: V2FailAction? {
        guard let i = choice("action"), V2FailAction.configured.indices.contains(i) else { return nil }
        return V2FailAction.configured[i]
    }

    /// Only the starred items gate the CTA — that is what the footer caption promises.
    var canSubmit: Bool { visibleItems.filter(\.mandatory).allSatisfy(\.isDone) }

    /// The checklist a workflow intent opens. Written here so the intent — not the surface —
    /// decides what is being collected.
    /// The stop decides the checklist's name and CTA: a hub pickup is "Hub pickup checklist" /
    /// "Swipe to complete" (35); a hand-back completes its club, "Swipe to complete tasks" (102);
    /// a customer task is proof of delivery, "Swipe to complete task" (53).
    static func forIntent(_ intent: V2WorkflowIntent, stopKind: V2StopKind? = nil,
                          action: V2FailAction? = nil) -> V2ChecklistModel {
        switch intent {
        case .failTask where action != nil:
            // DP-12080 (Himadri's flows, IKEA's configured failure checklist): opens before the call.
            // Reason of Failure is preselected from the action tapped and read only; both answers show.
            // To switch, the rider goes back and taps the other action. Follow-ups hang off the answer.
            let a = action!
            let actions = V2FailAction.configured
            var items = [
                V2ChecklistItem(id: "action", title: "Reason of Failure",
                                help: "Preselected from the action you tapped",
                                field: .choice(actions.map(\.checklistLabel)),
                                value: .choice(actions.firstIndex(of: a) ?? 0),
                                locked: true),
                V2ChecklistItem(id: "reason", title: a.reasonTitle,
                                help: "Pick the one that matches what happened",
                                field: .choice(a.reasons), followUp: true),
            ]
            for (k, second) in a.secondReasons.sorted(by: { $0.key < $1.key }) {
                items.append(V2ChecklistItem(id: "reason2-\(k)", title: second.title,
                                             help: "Pick the one that matches what happened",
                                             field: .choice(second.options), followUp: true,
                                             visibleWhen: ("reason", k)))
            }
            items += [
                V2ChecklistItem(id: "signature", title: "Customer signature", help: "Ask the customer to sign",
                                mandatory: a.signatureRequired, field: .signature, followUp: true),
                V2ChecklistItem(id: "photo", title: "Photo evidence", help: "Add a clear photo of the issue",
                                mandatory: false, field: .photo),
                V2ChecklistItem(id: "remarks", title: "Remarks", help: "Add anything support should know",
                                mandatory: false, field: .text),
            ]
            return V2ChecklistModel(title: "Report task failure", cta: "Confirm before failing",
                                    buttonCTA: true, items: items, cards: true)

        case .completeTask:
            let title: String, cta: String
            switch stopKind {
            case .hub:      title = "Hub pickup checklist"; cta = "Swipe to complete"
            case .handback: title = "Hand-back checklist";  cta = "Swipe to complete tasks"
            default:        title = "Proof of delivery";    cta = "Swipe to complete task"
            }
            return V2ChecklistModel(title: title, cta: cta,
                                    items: [
                V2ChecklistItem(id: "sign", title: "Collect signature",
                                help: "Ask your customer to provide with their signature as a part of approval",
                                field: .signature),
                V2ChecklistItem(id: "otp", title: "Enter a valid OTP",
                                help: "Ask your customer to provide with their signature as a part of approval",
                                field: .otp(digits: 4),
                                footnote: "Didn't receive OTP? Resend"),
                V2ChecklistItem(id: "photo", title: "Upload picture",
                                help: "Make sure the picture you click of the product is clear",
                                field: .photo),
                V2ChecklistItem(id: "condition", title: "Condition of the product delivered",
                                help: "Make sure the picture you click of the product is clear",
                                field: .choice(["Delivered product is good",
                                                "Delivered product is damaged",
                                                "Customer not at delivery location"])),
                V2ChecklistItem(id: "rating", title: "Rate your experience",
                                help: "Rate the following delivery as per your on ground experience",
                                mandatory: false,
                                field: .rating(max: 5)),
            ])

        case .failTask:
            // DP-9877: today's fail path (no support number, or the option 1–4 variants). The failure
            // checklist is client-defined and can't be changed; these items are placeholders.
            return V2ChecklistModel(title: "Report task failure", cta: "Swipe to mark failed",
                                    notice: "Dummy data. The failure checklist is defined by the client.",
                                    items: [
                V2ChecklistItem(id: "reason", title: "Why did this task fail",
                                help: "Pick the reason that matches what happened on ground",
                                field: .choice(["Customer not available",
                                                "Address could not be located",
                                                "Site not accessible"])),
                V2ChecklistItem(id: "photo", title: "Upload picture",
                                help: "Make sure the picture you click of the product is clear",
                                mandatory: false,
                                field: .photo),
            ])

        case .huException:
            // Existing HU exception flow (Scan page, frame 03): the photo from 02 is already on it.
            return V2ChecklistModel(title: "Raise an exception", cta: "Swipe to mark exception",
                                    notice: "Marking exception for HU fails the order", items: [
                V2ChecklistItem(id: "photo", title: "HU photo",
                                help: "Taken on the previous step",
                                field: .photo, value: .photo(1)),
                V2ChecklistItem(id: "reason", title: "What is wrong with this HU",
                                help: "Pick the one that matches the HU in hand",
                                field: .choice(["Damaged", "Missing", "Wrong item"])),
            ])

        case .failStop:
            return V2ChecklistModel(title: "Mark stop as failed", cta: "Swipe to mark failed", items: [
                V2ChecklistItem(id: "reason", title: "Why did this stop fail",
                                help: "Every planned task at this stop will be cancelled",
                                field: .choice(["Location could not be reached",
                                                "Site closed",
                                                "Access denied"])),
                V2ChecklistItem(id: "photo", title: "Upload picture",
                                help: "Make sure the picture you click of the location is clear",
                                mandatory: false,
                                field: .photo),
            ])

        case .endTrip:
            // Frame 108 is a placeholder in the board; this stands in with the usual end-of-trip asks.
            return V2ChecklistModel(title: "Trip completion checklist", cta: "Swipe to end trip 1", items: [
                V2ChecklistItem(id: "odometer", title: "Upload odometer picture",
                                help: "Make sure the reading on the odometer is clearly visible",
                                field: .photo),
                V2ChecklistItem(id: "vehicle", title: "Any issues with the vehicle?",
                                help: "Report anything the next rider should know about",
                                mandatory: false,
                                field: .choice(["No issues", "Needs servicing", "Damaged"])),
            ])

        case .scanTask:
            // Scanning has its own surface; it never opens a checklist.
            return V2ChecklistModel(title: "Scan HUs", cta: "Next", items: [])
        }
    }
}

// MARK: Page

struct V2ChecklistPage: View {
    @State var model: V2ChecklistModel
    var onClose: () -> Void = {}
    var onSubmit: (V2ChecklistModel) -> Void = { _ in }
    /// DP-9877 options 1 / 2 — set only on the task-failure checklist.
    var onCallRcmp: (() -> Void)? = nil
    /// Card style: the one question open for answering (the read-only first question stays open too).
    @State private var active: String? = nil

    private var navActions: [V2NavAction] {
        var a: [V2NavAction] = []
        if let onCallRcmp, V2Variant.isOn(.rcmpNav) {
            a.append(V2NavAction(id: "rcmp", icon: "LCall", action: onCallRcmp))
        }
        a.append(V2NavAction(id: "close", icon: "LCross", action: onClose))
        return a
    }

    var body: some View {
        VStack(spacing: 0) {
            V2Navbar(title: model.title, actions: navActions)
            if let notice = model.notice {
                Text(notice)
                    .v2Text(V2Font.body2)
                    .foregroundColor(HFColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Spacing.spacing16)
                    .padding(.vertical, Spacing.spacing8)
                    .background(Color.encore("Warning/Main").opacity(0.12))
            }
            if let onCallRcmp, V2Variant.isOn(.rcmpBanner) {
                V2RcmpBanner(onCall: onCallRcmp)
            }

            ScrollView {
                VStack(spacing: 0) {   // not lazy: rows must ride the cover's rise
                    if model.cards {
                        ForEach(model.visibleItems) { item in
                            card(item)
                            Rectangle().fill(HFColor.divider).frame(height: V2Space.hairline)
                        }
                    } else {
                        ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                            section(index: index, item: item)
                            Rectangle().fill(HFColor.divider).frame(height: V2Space.hairline)
                        }
                    }
                }
                Color.clear.frame(height: V2Layout.footerClearance)
            }
            .background(HFColor.surface)
            .onAppear { if model.cards && active == nil { active = nextOpen(after: nil) } }

            V2Footer(isTerminal: false,
                     caption: model.canSubmit ? nil
                        : "Finish mandatory (*) items to complete checklist") {
                if model.buttonCTA {
                    V2Button(label: model.cta, enabled: model.canSubmit, action: { onSubmit(model) })
                } else {
                    V2SwipeCTA(label: model.cta, enabled: model.canSubmit, action: { onSubmit(model) })
                }
            }
        }
    }

    private func section(index: Int, item: V2ChecklistItem) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Counter row — the tick is the item's own completion, so it appears next to its number
            // rather than on the field.
            HStack(spacing: V2Space.tagGap) {
                Text("\(index + 1)/\(model.items.count)")
                    .v2Label(V2Font.eyebrow)
                    .foregroundColor(HFColor.textSecondary)
                if item.isDone {
                    EncoreIcon(iconName: "LCheckCircle", size: V2Metrics.progressIcon)
                        .foregroundColor(HFColor.success)
                }
            }
            .frame(height: V2Metrics.eyebrowRow)

            // A mandatory item is starred, and the star is what the footer caption refers to.
            (Text(item.title).foregroundColor(HFColor.textPrimary)
                + Text(item.mandatory ? " *" : "").foregroundColor(Color.encore("Error/Main")))
                .v2Label(V2Font.cardTitle)
                .frame(height: V2Metrics.headlineLine, alignment: .leading)
                .padding(.top, V2Space.headlineToSub)

            Text(item.help)
                .v2Text(V2Font.helper)
                .foregroundColor(HFColor.textSecondary)
                .frame(height: V2Metrics.checklistHelp, alignment: .topLeading)
                .padding(.top, V2Space.headlineToSub)

            field(for: item)
                .padding(.top, V2Space.contentToTags)

            if let footnote = item.footnote {
                Text(footnote)
                    .v2Label(V2Font.body)
                    .foregroundColor(HFColor.primary)
                    .padding(.top, V2Space.contentToActions)
            }
        }
        .padding(V2Space.headerInset)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Cards (Figma checklist style, DP-12080)

    /// The first unanswered, editable question after `id` (from the top when nil).
    private func nextOpen(after id: String?) -> String? {
        let shown = model.visibleItems
        let start = id.flatMap { i in shown.firstIndex { $0.id == i }.map { $0 + 1 } } ?? 0
        return shown.dropFirst(start).first { !$0.isDone && !$0.locked }?.id
    }

    private func card(_ item: V2ChecklistItem) -> some View {
        let open = item.locked || active == item.id
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: Spacing.spacing8) {
                VStack(alignment: .leading, spacing: V2Space.headlineToSub) {
                    HStack(spacing: V2Space.tagGap) {
                        Text(model.number(of: item.id))
                            .foregroundColor(HFColor.textSecondary)
                        if item.followUp {
                            Text("•").foregroundColor(HFColor.textSecondary)
                            Text("FOLLOW-UP QUESTION").foregroundColor(HFColor.primary)
                        }
                        if item.isDone {
                            EncoreIcon(iconName: "LCheckCircle", size: V2Metrics.progressIcon)
                                .foregroundColor(HFColor.success)
                        }
                    }
                    .v2Label(V2Font.eyebrow)
                    .frame(height: V2Metrics.eyebrowRow)
                    (Text(item.title).foregroundColor(HFColor.textPrimary)
                        + Text(item.mandatory ? " *" : "").foregroundColor(Color.encore("Error/Main")))
                        .v2Label(V2Font.cardTitle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(spacing: -8) {
                    EncoreIcon(iconName: "LArrowChevronUp", size: 20)
                    EncoreIcon(iconName: "LArrowChevronDown", size: 20)
                }
                .foregroundColor(open ? HFColor.primary : HFColor.textSecondary)
                .frame(maxHeight: .infinity)
            }
            .fixedSize(horizontal: false, vertical: true)
            .contentShape(Rectangle())
            .onTapGesture {
                guard !item.locked else { return }
                V2Motion.tx { active = active == item.id ? nil : item.id }
            }

            if open {
                Text(item.help)
                    .v2Text(V2Font.helper)
                    .foregroundColor(HFColor.textSecondary)
                    .padding(.top, V2Space.headlineToSub)
                field(for: item)
                    .padding(.top, V2Space.contentToActions)
            } else if let answer = item.answerText {
                // Answered: collapsed, the answer in a read-only box.
                Text(answer)
                    .v2Text(V2Font.body1)
                    .foregroundColor(HFColor.textSecondary)
                    .lineLimit(1)
                    .padding(.horizontal, Spacing.spacing12)
                    .frame(width: 232, height: 40, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(HFColor.surface))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(HFColor.divider, lineWidth: 1))
                    .padding(.top, Spacing.spacing12)
            }
        }
        .padding(V2Space.headerInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(open ? HFColor.primary.opacity(0.06) : HFColor.surface)
    }

    // MARK: Fields
    //
    // Each one writes back through the same binding, so "is this item done" is never tracked
    // separately from its value.

    private func binding(_ id: String) -> Binding<V2ChecklistValue> {
        Binding(
            get: { model.items.first { $0.id == id }?.value ?? .empty },
            set: { v in
                guard let i = model.items.firstIndex(where: { $0.id == id }) else { return }
                model.items[i].value = v
                model.applyRules()
                // Card style: an answer closes its card and opens the next unanswered question.
                if model.cards, v.isFilled {
                    switch v {
                    case .choice, .signed, .text: V2Motion.tx { active = nextOpen(after: id) }
                    default: break
                    }
                }
            })
    }

    @ViewBuilder private func field(for item: V2ChecklistItem) -> some View {
        let value = binding(item.id)
        switch item.field {
        case .signature:
            tile(icon: "LSignature", label: "Add", filled: value.wrappedValue.isFilled,
                 size: item.field.height) { value.wrappedValue = .signed }

        case .otp(let digits):
            HStack(spacing: V2Space.chipGap) {
                ForEach(0..<digits, id: \.self) { i in
                    let filled = value.wrappedValue.isFilled
                    Text(filled ? "\(i + 1)" : "")
                        .v2Label(V2Font.buttonLarge)
                        .foregroundColor(HFColor.textPrimary)
                        .frame(width: V2Metrics.otpBox, height: item.field.height)
                        .background(RoundedRectangle(cornerRadius: 8).fill(HFColor.screen))
                        .overlay(RoundedRectangle(cornerRadius: 8)
                            .stroke(filled ? HFColor.success : HFColor.divider,
                                    lineWidth: V2Space.hairline))
                }
            }
            .frame(height: item.field.height)
            .contentShape(Rectangle())
            .onTapGesture { value.wrappedValue = .otp("1234") }

        case .photo:
            HStack(spacing: V2Space.chipGap) {
                tile(icon: "LCameraAlt", label: "Add", filled: false, size: item.field.height) {
                    if case .photo(let n) = value.wrappedValue {
                        value.wrappedValue = .photo(n + 1)
                    } else {
                        value.wrappedValue = .photo(1)
                    }
                }
                if case .photo(let n) = value.wrappedValue {
                    ForEach(0..<n, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 8)
                            .fill(HFColor.screen)
                            .frame(width: item.field.height, height: item.field.height)
                            .overlay {
                                EncoreIcon(iconName: "LPackage", size: V2Icon.field)
                                    .foregroundColor(HFColor.textSecondary)
                            }
                    }
                }
            }
            .frame(height: item.field.height, alignment: .leading)

        case .choice(let options):
            VStack(alignment: .leading, spacing: V2Space.contentToActions) {
                ForEach(Array(options.enumerated()), id: \.offset) { i, option in
                    Button { if !item.locked { value.wrappedValue = .choice(i) } } label: {
                        HStack(spacing: V2Space.contentToActions) {
                            ZStack {
                                Circle().stroke(
                                    value.wrappedValue == .choice(i) ? HFColor.primary : HFColor.divider,
                                    lineWidth: 1.5)
                                if value.wrappedValue == .choice(i) {
                                    Circle().fill(HFColor.primary).padding(5)
                                }
                            }
                            .frame(width: V2Icon.field, height: V2Icon.field)
                            Text(option)
                                .v2Label(V2Font.body)
                                .foregroundColor(HFColor.textPrimary)
                            Spacer(minLength: 0)
                        }
                        .frame(height: V2Metrics.touchTarget)
                        // Card style shows both answers of the read-only question undimmed (Himadri).
                        .opacity(item.locked && !model.cards && value.wrappedValue != .choice(i) ? 0.4 : 1)
                    }
                    .buttonStyle(.plain)
                    .disabled(item.locked)
                }
            }
            // Sized by its options: the failure reasons run to five (DP-10784).
            .fixedSize(horizontal: false, vertical: true)

        case .text:
            Button { value.wrappedValue = .text(V2RcmpNudge.checklistRemark) } label: {
                Text(item.answerText ?? "Type here")
                    .v2Text(V2Font.body1)
                    .foregroundColor(item.isDone ? HFColor.textPrimary : HFColor.textSecondary)
                    .padding(Spacing.spacing12)
                    .frame(maxWidth: .infinity, minHeight: item.field.height, alignment: .topLeading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(HFColor.surface))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(HFColor.divider, lineWidth: 1))
            }
            .buttonStyle(.plain)

        case .rating(let max):
            HStack(spacing: 0) {
                ForEach(1...max, id: \.self) { star in
                    Button { value.wrappedValue = .rating(star) } label: {
                        let on: Bool = {
                            if case .rating(let n) = value.wrappedValue { return star <= n }
                            return false
                        }()
                        EncoreIcon(iconName: on ? "LStarFilled" : "LStarOutline",
                                   size: V2Icon.bar)
                            .foregroundColor(on ? HFColor.primary : HFColor.divider)
                            .frame(width: V2Metrics.ratingStar, height: item.field.height)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(height: item.field.height)
        }
    }

    private func tile(icon: String, label: String, filled: Bool, size: CGFloat,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: V2Space.tagGap) {
                EncoreIcon(iconName: filled ? "LCheckCircle" : icon, size: V2Icon.field)
                    .foregroundColor(filled ? HFColor.success : HFColor.primary)
                Text(filled ? "Done" : label)
                    .v2Label(V2Font.body)
                    .foregroundColor(filled ? HFColor.success : HFColor.primary)
            }
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: 8).fill(HFColor.primary.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 8)
                .stroke(HFColor.pillBorder, lineWidth: V2Space.hairline))
        }
        .buttonStyle(.plain)
    }
}
