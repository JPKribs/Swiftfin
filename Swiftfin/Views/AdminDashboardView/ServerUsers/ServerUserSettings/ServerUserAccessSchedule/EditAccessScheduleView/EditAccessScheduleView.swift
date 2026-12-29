//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import JellyfinAPI
import SwiftUI

struct EditAccessScheduleView: View {

    @Router
    private var router

    @State
    private var selectedSchedules: Set<AccessSchedule> = []
    @State
    private var isPresentingDeleteConfirmation = false
    @State
    private var editMode: EditMode = .inactive

    let viewModel: ServerUserAdminViewModel

    private var isAllSelected: Bool {
        selectedSchedules.count == viewModel.user.policy?.accessSchedules?.count
    }

    private var isEditing: Bool {
        editMode.isEditing
    }

    @ContentBuilder
    var body: some View {
        List {
            ListTitleSection(
                L10n.accessSchedules.localizedCapitalized,
                description: L10n.accessSchedulesDescription
            ) {
                UIApplication.shared.open(.jellyfinDocsManagingUsers)
            }

            if viewModel.user.policy?.accessSchedules == [] {
                Button(L10n.add) {
                    router.route(to: .userAddAccessSchedule(viewModel: viewModel))
                }
            } else {
                ForEach(viewModel.user.policy?.accessSchedules ?? [], id: \.self) { schedule in
                    EditAccessScheduleRow(schedule: schedule) {
                        if isEditing {
                            selectedSchedules.toggle(value: schedule)
                        }
                    } onDelete: {
                        selectedSchedules = [schedule]
                        isPresentingDeleteConfirmation = true
                    }
                    .isEditing(isEditing)
                    .isSelected(selectedSchedules.contains(schedule))
                }
            }
        }
        .toolbarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isEditing)
        .interactiveDismissDisabled(isEditing)
        .navigationTitle(isEditing ? selectedSchedules.count.formatted(.itemCount) : L10n.accessSchedules.localizedCapitalized)
        .toolbar {
            if isEditing {
                ToolbarItem(placement: .topBarLeading) {
                    Button((isAllSelected ? L10n.deselectAll : L10n.selectAll).localizedCapitalized) {
                        selectedSchedules = isAllSelected ? [] : Set(viewModel.user.policy?.accessSchedules ?? [])
                    }
                    .tint(.primary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.cancel, systemImage: "xmark", role: .cancel) {
                        editMode = .inactive
                        selectedSchedules.removeAll()
                        UIDevice.impact(.light)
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
                    .disabled(selectedSchedules.isEmpty)
                }
            } else if viewModel.user.policy?.accessSchedules != [] {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu(L10n.options, systemImage: "ellipsis") {
                        Button(L10n.add, systemImage: "plus") {
                            router.route(to: .userAddAccessSchedule(viewModel: viewModel))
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
        .refreshable {
            viewModel.refresh()
        }
        .onReceive(viewModel.events) { event in
            if case .updated = event {
                UIDevice.feedback(.success)
            }
        }
        .confirmationDialog(
            L10n.delete,
            isPresented: $isPresentingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            deleteConfirmationActions
        } message: {
            Text(L10n.deleteSelectedConfirmation)
        }
        .errorAlert(viewModel.events)
    }

    @ContentBuilder
    private var deleteConfirmationActions: some View {
        Button(L10n.cancel, role: .cancel) {}

        Button(L10n.delete, role: .destructive) {
            var tempPolicy: UserPolicy = viewModel.user.policy!

            tempPolicy.accessSchedules = tempPolicy.accessSchedules?.filter {
                !selectedSchedules.contains($0)
            }

            viewModel.updatePolicy(tempPolicy)
            editMode = .inactive
            selectedSchedules.removeAll()
        }
    }
}
