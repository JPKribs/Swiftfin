//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import JellyfinAPI
import SwiftUI

struct EditServerUserAccessTagsView: View {

    private struct TagWithAccess: Hashable {

        let tag: String
        let access: Bool
    }

    @Router
    private var router

    @State
    private var isPresentingDeleteConfirmation = false
    @State
    private var selectedTags: Set<TagWithAccess> = []
    @State
    private var editMode: EditMode = .inactive

    let viewModel: ServerUserAdminViewModel

    private var hasTags: Bool {
        viewModel.user.policy?.blockedTags?.isEmpty == true &&
            viewModel.user.policy?.allowedTags?.isEmpty == true
    }

    private var allowedTags: [TagWithAccess] {
        viewModel.user
            .policy?
            .allowedTags?
            .sorted()
            .map { TagWithAccess(tag: $0, access: true) } ?? []
    }

    private var blockedTags: [TagWithAccess] {
        viewModel.user
            .policy?
            .blockedTags?
            .sorted()
            .map { TagWithAccess(tag: $0, access: false) } ?? []
    }

    private var isAllSelected: Bool {
        selectedTags.count == blockedTags.count + allowedTags.count
    }

    private var isEditing: Bool {
        editMode.isEditing
    }

    @ContentBuilder
    var body: some View {
        ZStack {
            switch viewModel.state {
            case .initial, .content:
                contentView
            case .error:
                viewModel.error.map {
                    ErrorView(error: $0)
                }
            }
        }
        .toolbarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isEditing)
        .interactiveDismissDisabled(isEditing)
        .navigationTitle(isEditing ? selectedTags.count.formatted(.itemCount) : L10n.accessTags.localizedCapitalized)
        .refreshable {
            viewModel.refresh()
        }
        .toolbar {
            if isEditing {
                ToolbarItem(placement: .topBarLeading) {
                    Button((isAllSelected ? L10n.deselectAll : L10n.selectAll).localizedCapitalized) {
                        selectedTags = isAllSelected ? [] : Set(blockedTags + allowedTags)
                    }
                    .tint(.primary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.cancel, systemImage: "xmark", role: .cancel) {
                        editMode = .inactive
                        UIDevice.impact(.light)
                        selectedTags.removeAll()
                    }
                    .tint(.primary)
                }

                ToolbarItemGroup(placement: .bottomBar) {
                    Spacer()

                    Button(L10n.delete, systemImage: "trash", role: .destructive) {
                        isPresentingDeleteConfirmation = true
                    }
                    .backport
                    .buttonStyle(.glassProminent)
                    .disabled(selectedTags.isEmpty)
                }
            } else if !hasTags {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu(L10n.options, systemImage: "ellipsis") {
                        Button(L10n.add, systemImage: "plus") {
                            router.route(to: .userAddAccessTag(viewModel: viewModel))
                        }

                        Button(L10n.edit, systemImage: "checkmark.circle") {
                            editMode = .active
                        }
                    }
                    .tint(.primary)
                }
            }
        }
        .environment(\.editMode, $editMode)
        .isLoading(viewModel.background.is(.refreshing) || viewModel.background.is(.updating))
        .confirmationDialog(
            L10n.delete,
            isPresented: $isPresentingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            deleteSelectedConfirmationActions
        } message: {
            Text(L10n.deleteSelectedConfirmation)
        }
        .errorAlert(viewModel.events)
    }

    @ContentBuilder
    private func makeRow(tag: TagWithAccess) -> some View {
        EditAccessTagRow(tag: tag.tag) {
            if isEditing {
                selectedTags.toggle(value: tag)
            }
        } onDelete: {
            selectedTags = [tag]
            isPresentingDeleteConfirmation = true
        }
        .isEditing(isEditing)
        .isSelected(selectedTags.contains(tag))
    }

    @ContentBuilder
    private var contentView: some View {
        List {
            ListTitleSection(
                L10n.accessTags.localizedCapitalized,
                description: L10n.accessTagsDescription
            ) {
                UIApplication.shared.open(.jellyfinDocsManagingUsers)
            }

            if blockedTags.isEmpty, allowedTags.isEmpty {
                Button(L10n.add) {
                    router.route(to: .userAddAccessTag(viewModel: viewModel))
                }
            } else {
                if allowedTags.isNotEmpty {
                    Section {
                        DisclosureGroup(L10n.allowed) {
                            ForEach(
                                allowedTags,
                                id: \.self,
                                content: makeRow
                            )
                        }
                    }
                }

                if blockedTags.isNotEmpty {
                    Section {
                        DisclosureGroup(L10n.blocked) {
                            ForEach(
                                blockedTags,
                                id: \.self,
                                content: makeRow
                            )
                        }
                    }
                }
            }
        }
    }

    @ContentBuilder
    private var deleteSelectedConfirmationActions: some View {
        Button(L10n.cancel, role: .cancel) {}

        Button(L10n.delete, role: .destructive) {
            guard let policy = viewModel.user.policy else {
                preconditionFailure("User policy cannot be empty.")
            }

            var tempPolicy = policy

            for tag in selectedTags {
                if tag.access {
                    tempPolicy.allowedTags?.removeAll(equalTo: tag.tag)
                } else {
                    tempPolicy.blockedTags?.removeAll(equalTo: tag.tag)
                }
            }

            viewModel.updatePolicy(tempPolicy)
            selectedTags.removeAll()
            editMode = .inactive
        }
    }
}
