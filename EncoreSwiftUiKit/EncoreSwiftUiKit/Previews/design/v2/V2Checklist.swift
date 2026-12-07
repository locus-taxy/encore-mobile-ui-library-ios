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
    /// Options with sub-options under the chosen one (DP-10784 failure reason: action → reason).
    case tree([String], [[String]])

    /// The field's own drawn height, from the `Checklist Item` instance in frame 06.
    var height: CGFloat {
        switch self {
        case .signature: return 80
        case .otp:       return 56
        case .photo:     return 80
        case .choice:    return 170
        case .rating:    return 40
        case .tree:      return 0   // sized by its rows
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
    case tree(Int, Int?)

    var isFilled: Bool {
        switch self {
        case .empty:            return false
        case .otp(let s):       return !s.isEmpty
        case .photo(let n):     return n > 0
        case .rating(let n):    return n > 0
        case .tree(_, let sub): return sub != nil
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
    /// Conditional item: mandatory only while another choice item holds this answer (DP-10784).
    var requiredWhen: (item: String, choice: Int)? = nil
    /// Shown, not editable (open point, Kanj: lock the action once support has said fail).
    var locked: Bool = false

    var isDone: Bool { value.isFilled }
}

struct V2ChecklistModel {
    var title: String
    var cta: String
    /// Prototype callout shown under the nav bar, e.g. when the content is placeholder data.
    var notice: String? = nil
    /// A plain button instead of the swipe: a step that doesn't commit anything yet (DP-9877).
    var buttonCTA: Bool = false
    var items: [V2ChecklistItem]
    /// The title follows this choice item's answer, so it always names the action being recorded.
    var titleFrom: String? = nil

    /// Re-run the conditions after any answer changes: the title and conditional mandatories.
    mutating func applyRules() {
        func choice(_ id: String) -> Int? {
            switch items.first(where: { $0.id == id })?.value {
            case .choice(let i)?, .tree(let i, _)?: return i
            default: return nil
            }
        }
        func options(_ id: String) -> [String] {
            switch items.first(where: { $0.id == id })?.field {
            case .choice(let o)?, .tree(let o, _)?: return o
            default: return []
            }
        }
        if let id = titleFrom, let i = choice(id), options(id).indices.contains(i) {
            title = options(id)[i]
        }
        for k in items.indices {
            guard let rule = items[k].requiredWhen else { continue }
            items[k].mandatory = choice(rule.item) == rule.choice
            // The help names the answer it depends on (Himadri, 2 Dec).
            if let i = choice(rule.item), options(rule.item).indices.contains(i) {
                items[k].help = (items[k].mandatory ? "Required" : "Optional") + " while \(options(rule.item)[i]) is chosen"
            }
        }
    }

    /// The fail action the rider left as the first answer.
    var chosenAction: V2FailAction? {
        guard case .tree(let i, _)? = items.first(where: { $0.id == "action" })?.value,
              V2FailAction.configured.indices.contains(i) else { return nil }
        return V2FailAction.configured[i]
    }

    /// Only the starred items gate the CTA — that is what the footer caption promises.
    var canSubmit: Bool { items.filter(\.mandatory).allSatisfy(\.isDone) }

    /// The checklist a workflow intent opens. Written here so the intent — not the surface —
    /// decides what is being collected.
    /// The stop decides the checklist's name and CTA: a hub pickup is "Hub pickup checklist" /
    /// "Swipe to complete" (35); a hand-back completes its club, "Swipe to complete tasks" (102);
    /// a customer task is proof of delivery, "Swipe to complete task" (53).
    static func forIntent(_ intent: V2WorkflowIntent, stopKind: V2StopKind? = nil,
                          action: V2FailAction? = nil) -> V2ChecklistModel {
        switch intent {
        case .failTask where action != nil:
            // DP-10784 (RCMP flow call, 2 Dec): support already said fail, so this checklist fails the order.
            // One conditional checklist (the backend has one failure action). Its first answer is the
            // action tapped, preselected; the rider can switch it. The signature is required only for
            // an action that asks for it (Service refused). Items after the first are dummy data.
            let actions = V2FailAction.configured
            let picked = actions.firstIndex(of: action!) ?? 0
            // IKEA's ask: filled before the call, so the CTA moves on to the call sheet, nothing fails yet.
            var model = V2ChecklistModel(title: action!.label, cta: V2Rcmp.checklistFirst ? "Next" : "Mark failed",
                                         notice: "Dummy data. The failure checklist is defined by the client.",
                                         buttonCTA: true, items: [
                V2ChecklistItem(id: "action", title: "Why did this task fail",
                                help: V2FailAction.locksAnswer ? "Read only. To change it, go back and tap the other action"
                                    : "Preselected from the action tapped. Switch it if needed",
                                field: .tree(actions.map(\.label), actions.map(\.reasons)),
                                value: .tree(picked, nil),
                                locked: V2FailAction.locksAnswer),
                V2ChecklistItem(id: "signature", title: "Customer signature",
                                help: "",
                                mandatory: false,
                                field: .signature,
                                requiredWhen: actions.firstIndex(where: \.signatureRequired).map { ("action", $0) }),
            ], titleFrom: "action")
            model.applyRules()
            return model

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
                    ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                        section(index: index, item: item)
                        Rectangle().fill(HFColor.divider).frame(height: V2Space.hairline)
                    }
                }
                Color.clear.frame(height: V2Layout.footerClearance)
            }
            .background(HFColor.surface)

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
                        .opacity(item.locked && value.wrappedValue != .choice(i) ? 0.4 : 1)
                    }
                    .buttonStyle(.plain)
                    .disabled(item.locked)
                }
            }
            .frame(height: item.field.height, alignment: .top)

        case .tree(let options, let subs):
            // The chosen option opens its reasons beneath it; the others stay one row each.
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(options.enumerated()), id: \.offset) { i, option in
                    let chosen: Int? = { if case .tree(let c, _) = value.wrappedValue { return c }; return nil }()
                    let sub: Int? = { if case .tree(_, let s) = value.wrappedValue { return s }; return nil }()
                    radioRow(option, on: chosen == i, bold: true, dim: item.locked && chosen != i) {
                        if !item.locked && chosen != i { value.wrappedValue = .tree(i, nil) }
                    }
                    .disabled(item.locked && chosen != i)
                    if chosen == i, subs.indices.contains(i) {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(subs[i].enumerated()), id: \.offset) { j, reason in
                                radioRow(reason, on: sub == j, bold: false, dim: false) {
                                    value.wrappedValue = .tree(i, j)
                                }
                            }
                        }
                        .padding(.leading, V2Icon.field + V2Space.contentToActions)
                    }
                }
            }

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

    private func radioRow(_ label: String, on: Bool, bold: Bool, dim: Bool,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: V2Space.contentToActions) {
                ZStack {
                    Circle().stroke(on ? HFColor.primary : HFColor.divider, lineWidth: 1.5)
                    if on { Circle().fill(HFColor.primary).padding(5) }
                }
                .frame(width: V2Icon.field, height: V2Icon.field)
                Text(label)
                    .v2Label(bold ? V2Font.cardTitle : V2Font.body)
                    .foregroundColor(HFColor.textPrimary)
                Spacer(minLength: 0)
            }
            .frame(height: V2Metrics.touchTarget)
            .contentShape(Rectangle())
            .opacity(dim ? 0.4 : 1)
        }
        .buttonStyle(.plain)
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
