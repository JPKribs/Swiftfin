//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import JellyfinAPI
import SwiftUI

struct ItemSubtitlesView: View {

    @Router
    private var router

    @State
    private var editMode: EditMode = .inactive
    @State
    private var isPresentingDeleteConfirmation = false
    @State
    private var selectedSubtitles: Set<MediaStream> = []
    @State
    private var viewModel: ItemSubtitlesViewModel

    private var hasSubtitles: Bool {
        viewModel.externalSubtitles.isNotEmpty || viewModel.internalSubtitles.isNotEmpty
    }

    private var isAllSelected: Bool {
        selectedSubtitles.count == viewModel.externalSubtitles.count
    }

    private func toggleAllSelection() {
        selectedSubtitles = isAllSelected ? [] : Set(viewModel.externalSubtitles)
    }

    init(item: BaseItemDto) {
        self.viewModel = .init(item: item)
    }

    private var isEditing: Bool {
        editMode.isEditing
    }

    @ContentBuilder
    var body: some View {
        ZStack {
            switch viewModel.state {
            case .initial:
                ProgressView()
            case .content:
                contentView
            case .error:
                viewModel.error.map {
                    ErrorView(error: $0)
                }
            }
        }
        .onFirstAppear {
            viewModel.refresh()
        }
        .navigationTitle(isEditing ? selectedSubtitles.count.formatted(.itemCount) : L10n.subtitles)
        .toolbarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isEditing)
        .interactiveDismissDisabled(isEditing)
        .errorAlert(viewModel.events)
        .if(!isEditing) { view in
            view
                .navigationBarCloseButton {
                    router.dismiss()
                }
        }
        .toolbar {
            if isEditing {
                ToolbarItem(placement: .topBarLeading) {
                    Button((isAllSelected ? L10n.deselectAll : L10n.selectAll).localizedCapitalized, action: toggleAllSelection)
                        .tint(.primary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.cancel, systemImage: "xmark", role: .cancel) {
                        editMode = .inactive
                        selectedSubtitles.removeAll()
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
                    .disabled(selectedSubtitles.isEmpty)
                }
            } else if hasSubtitles {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu(L10n.options, systemImage: "ellipsis") {
                        Button(L10n.uploadFile, systemImage: "plus") {
                            router.route(to: .uploadSubtitle(viewModel: viewModel))
                        }

                        Button(L10n.search, systemImage: "magnifyingglass") {
                            router.route(to: .searchSubtitle(viewModel: viewModel))
                        }

                        if viewModel.externalSubtitles.isNotEmpty {
                            Button(L10n.edit, systemImage: "checkmark.circle") {
                                editMode = .active
                            }
                        }
                    }
                    .tint(.primary)
                }
            }
        }
        .environment(\.editMode, $editMode)
        .isLoading(viewModel.background.is(.updating))
        .confirmationDialog(
            L10n.delete,
            isPresented: $isPresentingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(L10n.cancel, role: .cancel) {}

            Button(L10n.delete, role: .destructive) {
                viewModel.delete(selectedSubtitles)
                selectedSubtitles.removeAll()
                editMode = .inactive
            }
        } message: {
            Text(L10n.deleteSelectedConfirmation)
        }
    }

    @ContentBuilder
    private var contentView: some View {
        List {
            ListTitleSection(
                L10n.subtitles,
                description: L10n.manageSubtitlesDescription
            )

            if !hasSubtitles {
                Button(L10n.uploadFile, systemImage: "plus") {
                    router.route(to: .uploadSubtitle(viewModel: viewModel))
                }
                .foregroundStyle(.primary, .secondary)

                Button(L10n.search, systemImage: "magnifyingglass") {
                    router.route(to: .searchSubtitle(viewModel: viewModel))
                }
                .foregroundStyle(.primary, .secondary)
            } else {
                if viewModel.internalSubtitles.isNotEmpty {
                    Section {
                        ForEach(viewModel.internalSubtitles, id: \.index) { subtitle in
                            ItemSubtitleButton(subtitle: subtitle) {
                                router.route(to: .mediaStreamInfo(mediaStream: subtitle))
                            }
                            .disabled(isEditing)
                        }
                    } header: {
                        Text(L10n.embedded)
                    } footer: {
                        Text(L10n.embeddedSubtitleFooter)
                    }
                }

                if viewModel.externalSubtitles.isNotEmpty {
                    Section(L10n.external) {
                        ForEach(viewModel.externalSubtitles, id: \.index) { subtitle in
                            ItemSubtitleButton(subtitle: subtitle) {
                                if isEditing {
                                    selectedSubtitles.toggle(value: subtitle)
                                } else {
                                    router.route(to: .mediaStreamInfo(mediaStream: subtitle))
                                }
                            }
                            .swipeActions {
                                Button(L10n.delete, systemImage: "trash", role: .destructive) {
                                    selectedSubtitles = [subtitle]
                                    isPresentingDeleteConfirmation = true
                                }
                                .tint(.red)
                            }
                            .isEditing(isEditing)
                            .isSelected(selectedSubtitles.contains(subtitle))
                        }
                    }
                }
            }
        }
    }
}
