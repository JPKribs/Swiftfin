//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import Combine
import JellyfinAPI
import SwiftUI

// TODO: Only have people have .plain style, grouped for normal text

struct EditItemElementView<Editor: ItemComponentEditor>: View {

    @Router
    private var router

    @State
    private var elements: [Editor.Element]
    @State
    private var selectedElements: Set<Editor.Element> = []
    @State
    private var isEditing: Bool = false
    @State
    private var isReordering: Bool = false
    @State
    private var isPresentingDeletionConfirmation = false

    private let viewModel: ItemComponentEditorViewModel<Editor>

    private var isAllSelected: Bool {
        selectedElements.count == elements.count
    }

    init(viewModel: ItemComponentEditorViewModel<Editor>) {
        self.viewModel = viewModel
        self.elements = viewModel.editor.elements(in: viewModel.item)
    }

    @ContentBuilder
    private var contentView: some View {
        List {
            InsetGroupedListHeader(viewModel.editor, description: viewModel.editor.description)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .padding(.vertical, 24)

            if elements.isNotEmpty {
                ForEach(elements, id: \.self) { element in
                    element.makeBody(
                        libraryStyle: .init(displayType: .list, posterDisplayType: .portrait, listColumnCount: 1),
                        action: {
                            if isEditing {
                                selectedElements.toggle(value: element)
                            }
                        }
                    )
                    .isEditing(isEditing)
                    .isSelected(selectedElements.contains(element))
                    .listRowInsets(.zero)
                    .swipeActions {
                        Button(
                            L10n.delete,
                            systemImage: "trash"
                        ) {
                            selectedElements.toggle(value: element)
                            isPresentingDeletionConfirmation = true
                        }
                        .tint(.red)
                    }
                }
                .onMove { source, destination in
                    guard isReordering else { return }

                    elements.move(fromOffsets: source, toOffset: destination)
                }
            } else {
                Text(L10n.none)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .listRowSeparator(.hidden)
                    .listRowInsets(.zero)
            }
        }
        .listStyle(.plain)
        .environment(\.editMode, isReordering ? .constant(.active) : .constant(.inactive))
    }

    @ContentBuilder
    var body: some View {
        contentView
            .navigationTitle(isEditing ? Text(selectedElements.count, format: .itemCount) : viewModel.editor.displayText)
            .toolbarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(isEditing || isReordering)
            .interactiveDismissDisabled(isEditing || isReordering)
            .toolbar {
                if isEditing {
                    ToolbarItem(placement: .topBarLeading) {
                        Button((isAllSelected ? L10n.deselectAll : L10n.selectAll).localizedCapitalized) {
                            selectedElements = isAllSelected ? [] : Set(elements)
                        }
                        .tint(.primary)
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        Button(L10n.cancel, systemImage: "xmark", role: .cancel) {
                            isEditing = false
                            UIDevice.impact(.light)
                            selectedElements.removeAll()
                        }
                        .tint(.primary)
                    }

                    ToolbarItemGroup(placement: .bottomBar) {
                        Spacer()

                        Button(L10n.delete, systemImage: "trash", role: .destructive) {
                            isPresentingDeletionConfirmation = true
                        }
                        .backport
                        .buttonStyle(.glassProminent)
                        .disabled(selectedElements.isEmpty)
                    }
                } else if isReordering {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L10n.cancel, systemImage: "xmark", role: .cancel) {
                            elements = viewModel.editor.elements(in: viewModel.item)
                            isReordering = false
                            UIDevice.impact(.light)
                        }
                        .tint(.primary)
                    }

                    ToolbarItem(placement: .confirmationAction) {
                        Button(L10n.save, systemImage: "checkmark", role: Backport.confirm) {
                            viewModel.reorder(elements)
                            isReordering = false
                        }
                        .backport
                        .buttonStyle(.glassProminent)
                        .disabled(viewModel.editor.elements(in: viewModel.item) == elements)
                    }
                } else {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu(L10n.options, systemImage: "ellipsis") {
                            Button(L10n.add, systemImage: "plus") {
                                router.route(to: .addItemElement(viewModel: viewModel))
                            }

                            if elements.isNotEmpty == true {
                                Button(L10n.edit, systemImage: "checkmark.circle") {
                                    isEditing = true
                                }

                                Button(L10n.reorder, systemImage: "arrow.up.arrow.down") {
                                    isReordering = true
                                }
                            }
                        }
                        .tint(.primary)
                    }
                }
            }
            .environment(\.editMode, .constant(isEditing || isReordering ? .active : .inactive))
            .isLoading(viewModel.background.states.contains(where: { $0 == .searching || $0 == .updating }))
            .onChange(of: viewModel.editor.elements(in: viewModel.item)) { _, updatedElements in
                elements = updatedElements
            }
            .onReceive(viewModel.events) { event in
                if case .updated = event {
                    elements = viewModel.editor.elements(in: viewModel.item)
                    UIDevice.feedback(.success)
                }
            }
            .confirmationDialog(
                L10n.delete,
                isPresented: $isPresentingDeletionConfirmation,
                titleVisibility: .visible
            ) {
                Button(L10n.cancel, role: .cancel) {}

                Button(L10n.confirm, role: .destructive) {
                    let elementsToRemove = elements.filter { selectedElements.contains($0) }
                    viewModel.remove(elementsToRemove)
                    selectedElements.removeAll()
                    isEditing = false
                }
            } message: {
                Text(L10n.deleteSelectedConfirmation)
            }
            .errorAlert(viewModel.events)
    }
}
