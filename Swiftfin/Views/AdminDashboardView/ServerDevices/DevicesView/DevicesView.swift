//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import JellyfinAPI
import OrderedCollections
import SwiftUI

struct DevicesView: View {

    @AdaptiveLayout
    private var viewLayout

    @Router
    private var router

    @State
    private var isPresentingDeleteSelectionConfirmation = false
    @State
    private var isPresentingDeleteConfirmation = false
    @State
    private var isPresentingSelfDeleteError = false
    @State
    private var selectedDevices: Set<String> = []
    @State
    private var editMode: EditMode = .inactive
    @State
    private var viewModel = DevicesViewModel()

    private var isAllSelected: Bool {
        selectedDevices.count == viewModel.devices.count
    }

    private var isEditing: Bool {
        editMode.isEditing
    }

    @ContentBuilder
    var body: some View {
        ZStack {
            switch viewModel.state {
            case .error:
                viewModel.error.map {
                    ErrorView(error: $0)
                }

            case .initial:
                contentView

            case .refreshing:
                ProgressView()
            }
        }
        .animation(.linear(duration: 0.2), value: viewModel.state)
        .navigationTitle(isEditing ? selectedDevices.count.formatted(.itemCount) : L10n.devices)
        .toolbarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isEditing)
        .interactiveDismissDisabled(isEditing)
        .environment(\.editMode, $editMode)
        .refreshable {
            viewModel.refresh()
        }
        .toolbar {
            if isEditing {
                ToolbarItem(placement: .topBarLeading) {
                    Button((isAllSelected ? L10n.deselectAll : L10n.selectAll).localizedCapitalized) {
                        selectedDevices = isAllSelected ? [] : Set(viewModel.devices.compactMap(\.id))
                    }
                    .tint(.primary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.cancel, systemImage: "xmark", role: .cancel) {
                        editMode = .inactive
                        UIDevice.impact(.light)
                        selectedDevices.removeAll()
                    }
                    .tint(.primary)
                }

                ToolbarItemGroup(placement: .bottomBar) {
                    Spacer()

                    Button(L10n.delete, systemImage: "trash", role: .destructive) {
                        isPresentingDeleteSelectionConfirmation = true
                    }
                    .backport
                    .buttonStyle(.glassProminent)
                    .disabled(selectedDevices.isEmpty)
                }
            } else if viewModel.devices.isNotEmpty, !viewModel.background.is(.refreshing) {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.edit) {
                        editMode = .active
                        UIDevice.impact(.light)
                    }
                    .tint(.primary)
                }
            }
        }
        .isLoading(viewModel.background.is(.refreshing))
        .onFirstAppear {
            viewModel.refresh()
        }
        .confirmationDialog(
            L10n.delete,
            isPresented: $isPresentingDeleteSelectionConfirmation,
            titleVisibility: .visible
        ) {
            deleteSelectedDevicesConfirmationActions
        } message: {
            Text(L10n.deleteSelectionDevicesWarning)
        }
        .confirmationDialog(
            L10n.delete,
            isPresented: $isPresentingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            deleteDeviceConfirmationActions
        } message: {
            Text(L10n.deleteDeviceWarning)
        }
        .alert(L10n.deleteDeviceFailed, isPresented: $isPresentingSelfDeleteError) {
            Button(L10n.ok, role: .cancel) {}
        } message: {
            Text(L10n.deleteDeviceSelfDeletion(viewModel.userSession?.client.configuration.deviceName ?? ""))
        }
        .errorAlert(viewModel.events)
    }

    // MARK: - Device List View

    @ContentBuilder
    private var contentView: some View {
        List {
            InsetGroupedListHeader(
                L10n.devices,
                description: L10n.allDevicesDescription
            ) {
                UIApplication.shared.open(.jellyfinDocsDevices)
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .padding(.vertical, 24)

            if viewModel.devices.isEmpty {
                Text(L10n.none)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .listRowSeparator(.hidden)
                    .listRowInsets(.zero)
            } else {
                ForEach(viewModel.devices, id: \.self) { device in
                    DeviceRow(device: device) {
                        guard let id = device.id else { return }

                        if isEditing {
                            if selectedDevices.contains(id) {
                                selectedDevices.remove(id)
                            } else {
                                selectedDevices.insert(id)
                            }
                        } else {
                            router.route(to: .deviceDetails(device: device, viewModel: viewModel))
                        }
                    } onDelete: {
                        guard let id = device.id else { return }

                        selectedDevices.removeAll()
                        selectedDevices.insert(id)
                        isPresentingDeleteConfirmation = true
                    }
                    .isEditing(isEditing)
                    .isSelected(selectedDevices.contains(device.id ?? ""))
                    .listRowInsets(viewLayout.edgeInsets)
                }
            }
        }
        .listStyle(.plain)
    }

    // MARK: - Delete Selected Devices Confirmation Actions

    @ContentBuilder
    private var deleteSelectedDevicesConfirmationActions: some View {
        Button(L10n.cancel, role: .cancel) {}

        Button(L10n.confirm, role: .destructive) {
            viewModel.delete(ids: selectedDevices)
            editMode = .inactive
            selectedDevices.removeAll()
        }
    }

    // MARK: - Delete Device Confirmation Actions

    @ContentBuilder
    private var deleteDeviceConfirmationActions: some View {
        Button(L10n.cancel, role: .cancel) {}

        Button(L10n.delete, role: .destructive) {
            if let deviceToDelete = selectedDevices.first, selectedDevices.count == 1 {
                if deviceToDelete == viewModel.userSession?.client.configuration.deviceID {
                    isPresentingSelfDeleteError = true
                } else {
                    viewModel.delete(ids: [deviceToDelete])
                    selectedDevices.removeAll()
                }
            }
        }
    }
}
