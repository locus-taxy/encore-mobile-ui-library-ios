import Foundation
import SwiftUI

/// Manages state for all checklist items and builds the submission map.
/// Handles different value types internally and converts to ChecklistItemValue on submit.
/// Mirrors Android's `ChecklistStateManager` class.
public class ChecklistStateManager: ObservableObject {

    /// Internal state storage - key -> value (Any type)
    @Published private var stateMap: [String: Any] = [:]

    /// Validation state - key -> isValid
    @Published private var validationMap: [String: Bool] = [:]

    /// The current list of items
    private var items: [ChecklistItem]

    /// Optional callback fired whenever a value is written via `updateValue`.
    /// Emits the full current state dictionary (key -> value) so the consumer
    /// can drive visibility / persistence from a single source of truth without
    /// maintaining a parallel answer store.
    private let onValueChange: (([String: Any]) -> Void)?

    /// Optional per-key change hook fired with the changed item key on every `updateValue`.
    /// The `ChecklistTemplateView` driver sets this to run its visibility / dynamic-options
    /// orchestration for the changed controller. Nil for plain `ChecklistView` usage.
    public var onKeyChange: ((String) -> Void)?

    private var syncedKeys: Set<String> = []

    public init(
        items: [ChecklistItem],
        initialValues: [String: Any] = [:],
        onValueChange: (([String: Any]) -> Void)? = nil,
        optionsResolved: Bool = true
    ) {
        self.items = items
        self.onValueChange = onValueChange
        for item in items {
            let seeded = initialValues[item.key]
            if let seeded {
                stateMap[item.key] = seeded
            }
            validationMap[item.key] = validateItem(key: item.key, value: seeded)
            let pending = !optionsResolved && item.format == .singleChoiceDynamic
            if !Self.optionKeys(item).isEmpty, !pending {
                syncedKeys.insert(item.key)
            }
        }
    }

    // MARK: - Public API

    /// Updates the items list while preserving existing state values.
    public func updateItems(_ newItems: [ChecklistItem]) {
        let oldItemsByKey = Dictionary(items.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        let oldKeys = Set(oldItemsByKey.keys)
        let newKeys = Set(newItems.map(\.key))

        items = newItems

        // Re-validate existing items in case their properties changed
        let existingKeys = oldKeys.intersection(newKeys)
        var remapped = false
        for key in existingKeys {
            if let old = oldItemsByKey[key], let new = newItems.first(where: { $0.key == key }) {
                remapped = remapSingleChoice(old: old, new: new) || remapped
            }
            let currentValue = stateMap[key]
            validationMap[key] = validateItem(key: key, value: currentValue)
        }

        // Initialize validation for truly new items
        let addedKeys = newKeys.subtracting(oldKeys)
        for key in addedKeys {
            validationMap[key] = validateItem(key: key, value: nil)
        }
        syncedKeys.formUnion(newKeys)
        if remapped {
            onValueChange?(stateMap)
        }
    }

    private func remapSingleChoice(old: ChecklistItem, new: ChecklistItem) -> Bool {
        guard new.format == .singleChoice || new.format == .singleChoiceDynamic,
              let index = stateMap[new.key] as? Int else { return false }
        let oldKeys = Self.optionKeys(old)
        let newKeys = Self.optionKeys(new)
        let unresolvedBaseline = oldKeys.isEmpty || (new.format == .singleChoiceDynamic && !syncedKeys.contains(new.key))
        let next: Int?
        if unresolvedBaseline {
            next = newKeys.indices.contains(index) ? index : nil
        } else if oldKeys == newKeys {
            return false
        } else {
            let optionKey = oldKeys.indices.contains(index) ? oldKeys[index] : nil
            next = optionKey.flatMap { newKeys.firstIndex(of: $0) }
        }
        guard next != index else { return false }
        if let next {
            stateMap[new.key] = next
        } else {
            stateMap.removeValue(forKey: new.key)
        }
        return true
    }

    private static func optionKeys(_ item: ChecklistItem) -> [String] {
        if let allowed = item.allowedValues, !allowed.isEmpty {
            return allowed.map(\.key)
        }
        return item.possibleValues ?? []
    }

    /// Updates the value for a specific item and validates it.
    public func updateValue(key: String, value: Any?) {
        if let value = value {
            stateMap[key] = value
        } else {
            stateMap.removeValue(forKey: key)
        }
        validationMap[key] = validateItem(key: key, value: value)
        onValueChange?(stateMap)
        onKeyChange?(key)
    }

    /// Gets the current value for a specific item.
    public func getValue(key: String) -> Any? {
        stateMap[key]
    }

    /// Snapshot of every current answer, keyed by item key — the shape draft persistence consumes.
    public func currentValues() -> [String: Any] {
        stateMap
    }

    /// Whether the item's current value passes validation — drives the per-item completion tick.
    public func isValid(key: String) -> Bool {
        validationMap[key] == true
    }

    /// Whether the item has been answered (has a non-empty/meaningful value).
    /// Used by the per-item completion tick so the tick reflects user interaction,
    /// not validity. For example, an optional text field is always valid but
    /// `isAnswered` is false until the user types something.
    public func isAnswered(key: String) -> Bool {
        guard let item = items.first(where: { $0.key == key }) else { return false }
        let value = stateMap[key]

        switch item.format {
        case .boolean:
            // Checked = answered; unchecked (or unset) = not answered.
            return (value as? Bool) == true

        case .singleChoice, .singleChoiceDynamic:
            // A real selection is index >= 0; -1 or nil means no selection.
            return (value as? Int).map { $0 >= 0 } ?? false

        case .multiChoice:
            // At least one option must be selected.
            return !((value as? Set<Int>) ?? []).isEmpty

        case .rating:
            // A rating > 0 means the user has rated.
            return (value as? Int).map { $0 > 0 } ?? false

        case .pin, .textField, .date, .time, .dateTime:
            // A non-empty string means the user has entered something.
            return !((value as? String) ?? "").isEmpty

        case .url:
            // .url is a read-only link — the URL lives in possibleValues, nothing
            // is written to stateMap by user interaction, so it cannot be "answered".
            return false

        case .urlWithFeedback:
            // The default onUrlClick closure writes `true` to stateMap on tap.
            return (value as? Bool) == true

        case .photo, .photoGallery, .multiPhoto:
            // At least one image URL must be present.
            return !((value as? [URL]) ?? []).isEmpty

        case .signature:
            // A non-nil URL means a signature has been drawn.
            return (value as? URL) != nil
        }
    }

    /// Checks if all required items are valid.
    public func areAllRequiredItemsValid() -> Bool {
        items
            .filter { !$0.optional }
            .allSatisfy { validationMap[$0.key] == true }
    }

    /// The `id` of the first required item, in list order, that isn't yet valid —
    /// the target the "finish mandatory items" hint scrolls to. Returns nil when
    /// every required item is valid.
    public func firstInvalidRequiredItemID() -> ChecklistItem.ID? {
        items.first { !$0.optional && validationMap[$0.key] != true }?.id
    }

    /// Builds the final submission map matching LOTR structure.
    public func buildSubmissionMap() -> [String: ChecklistItemValue] {
        var result: [String: ChecklistItemValue] = [:]

        for item in items {
            let value = stateMap[item.key]

            switch item.format {
            case .boolean:
                let boolValue = (value as? Bool) ?? false
                result[item.key] = .text(String(boolValue))

            case .singleChoice, .singleChoiceDynamic:
                let selectedIndex = (value as? Int) ?? -1
                if selectedIndex >= 0 {
                    let allowedValues = item.allowedValues ?? []
                    if !allowedValues.isEmpty, selectedIndex < allowedValues.count {
                        result[item.key] = .text(allowedValues[selectedIndex].key)
                    } else {
                        let displayOptions = allowedValues.map(\.displayText)
                        if selectedIndex < displayOptions.count {
                            result[item.key] = .text(displayOptions[selectedIndex])
                        }
                    }
                }

            case .multiChoice:
                let selectedIndices = (value as? Set<Int>) ?? []
                if !selectedIndices.isEmpty {
                    let allowedValues = item.allowedValues ?? []
                    let selectedKeys = selectedIndices
                        .filter { $0 < allowedValues.count }
                        .map { allowedValues[$0].key }
                    if let jsonData = try? JSONSerialization.data(withJSONObject: selectedKeys),
                       let jsonString = String(data: jsonData, encoding: .utf8)
                    {
                        result[item.key] = .text(jsonString)
                    }
                }

            case .pin:
                let pinValue = (value as? String) ?? ""
                if !pinValue.isEmpty {
                    result[item.key] = .text(pinValue)
                }

            case .rating:
                let rating = (value as? Int) ?? 0
                if rating > 0 {
                    result[item.key] = .text(String(rating))
                }

            case .date:
                let dateValue = (value as? String) ?? ""
                if !dateValue.isEmpty {
                    result[item.key] = .text(dateValue)
                }

            case .time:
                let timeValue = (value as? String) ?? ""
                if !timeValue.isEmpty {
                    result[item.key] = .text(timeValue)
                }

            case .dateTime:
                let dateTimeValue = (value as? String) ?? ""
                if !dateTimeValue.isEmpty {
                    result[item.key] = .text(dateTimeValue)
                }

            case .photo, .photoGallery:
                let imageURLs = (value as? [URL]) ?? []
                if !imageURLs.isEmpty {
                    let path = imageURLs.first?.path ?? ""
                    result[item.key] = .filePath(path)
                }

            case .multiPhoto:
                let imageURLs = (value as? [URL]) ?? []
                if !imageURLs.isEmpty {
                    let filePaths = imageURLs.map(\.path)
                    result[item.key] = .multipleFilePaths(filePaths)
                }

            case .signature:
                let signatureURL = value as? URL
                if let signatureURL = signatureURL {
                    result[item.key] = .filePath(signatureURL.path)
                }

            case .textField:
                let textValue = (value as? String) ?? ""
                if !textValue.isEmpty {
                    result[item.key] = .text(textValue)
                }

            case .url, .urlWithFeedback:
                let url = item.additionalOptions?["url"] ?? item.possibleValues?.first ?? ""
                if !url.isEmpty {
                    if item.format == .urlWithFeedback {
                        let urlClicked = (value as? Bool) ?? false
                        result[item.key] = .text(String(urlClicked))
                    } else {
                        result[item.key] = .text(url)
                    }
                }
            }
        }

        return result
    }

    // MARK: - Private

    private func validateItem(key: String, value: Any?) -> Bool {
        guard let item = items.first(where: { $0.key == key }) else { return false }

        switch item.format {
        case .boolean:
            let boolValue = (value as? Bool) ?? false
            return ChecklistValidator.validateBoolean(boolValue, item: item)

        case .singleChoice, .singleChoiceDynamic:
            let index = (value as? Int) ?? -1
            return ChecklistValidator.validateSingleChoice(index, item: item)

        case .multiChoice:
            let indices = (value as? Set<Int>) ?? []
            return ChecklistValidator.validateMultiChoice(indices, item: item)

        case .pin:
            let pinValue = (value as? String) ?? ""
            return ChecklistValidator.validatePin(pinValue, item: item)

        case .rating:
            let rating = (value as? Int) ?? 0
            return ChecklistValidator.validateRating(rating, item: item)

        case .date:
            let dateValue = (value as? String) ?? ""
            return ChecklistValidator.validateDate(dateValue, item: item)

        case .time:
            let timeValue = (value as? String) ?? ""
            return ChecklistValidator.validateTime(timeValue, item: item)

        case .dateTime:
            let dateTimeValue = (value as? String) ?? ""
            return ChecklistValidator.validateDateTime(dateTimeValue, item: item)

        case .photo, .photoGallery, .multiPhoto:
            let imageURLs = (value as? [URL]) ?? []
            return ChecklistValidator.validateImage(imageURLs, item: item)

        case .signature:
            let signatureURL = value as? URL
            return ChecklistValidator.validateSignature(signatureURL, item: item)

        case .textField:
            let textValue = (value as? String) ?? ""
            return ChecklistValidator.validateTextField(textValue, item: item)

        case .url, .urlWithFeedback:
            let url = (value as? String) ?? ""
            return ChecklistValidator.validateUrl(url, item: item)
        }
    }
}
