import SwiftUI

/// Single choice checklist item with radio buttons matching Figma design specifications.
/// Composes ChecklistHeader + SingleChoiceView.
/// Mirrors Android's `SingleChoiceCheckListItem` composable.
public struct SingleChoiceCheckListItem: View {
    let title: String
    var helperText: String?
    var itemIndex: Int?
    var totalItems: Int?
    var isCompleted: Bool = false
    let options: [String]
    let initialSelectedIndex: Int
    let onSelectionChange: (Int, Bool) -> Void
    let isRequired: Bool
    let readOnly: Bool

    @State private var selectedIndex: Int

    public init(
        title: String,
        helperText: String? = nil,
        itemIndex: Int? = nil,
        totalItems: Int? = nil,
        isCompleted: Bool = false,
        options: [String],
        initialSelectedIndex: Int,
        onSelectionChange: @escaping (Int, Bool) -> Void,
        isRequired: Bool,
        readOnly: Bool = false
    ) {
        self.title = title
        self.helperText = helperText
        self.itemIndex = itemIndex
        self.totalItems = totalItems
        self.isCompleted = isCompleted
        self.options = options
        self.initialSelectedIndex = initialSelectedIndex
        self.onSelectionChange = onSelectionChange
        self.isRequired = isRequired
        self.readOnly = readOnly
        self._selectedIndex = State(initialValue: initialSelectedIndex)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ChecklistHeader(
                title: title,
                isRequired: isRequired,
                helperText: helperText,
                itemIndex: itemIndex,
                totalItems: totalItems,
                isCompleted: isCompleted
            )

            SingleChoiceView(
                options: options,
                selectedIndex: selectedIndex,
                readOnly: readOnly,
                onCheckedChange: { index, checked in
                    // Radio semantics: a selection is final. Tapping the already-
                    // selected option does NOT clear it — select-type fields have
                    // no clear (consistent with rating and the single-select
                    // dropdown). Only switching to a different option changes it.
                    guard checked, index != selectedIndex else { return }
                    let previousIndex = selectedIndex
                    selectedIndex = index
                    if previousIndex != -1 {
                        onSelectionChange(previousIndex, false)
                    }
                    onSelectionChange(index, true)
                }
            )
            .padding(.top, ChecklistItemConstants.innerTopPadding)
        }
        .padding(ChecklistItemConstants.itemPadding)
        .onChange(of: initialSelectedIndex) { _, newValue in
            selectedIndex = newValue
        }
    }
}
