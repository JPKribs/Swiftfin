//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import JellyfinAPI
import SwiftUI

struct EditMetadataView: View {

    @Router
    private var router

    @State
    private var tempItem: BaseItemDto

    private let itemType: BaseItemKind
    private let viewModel: ItemEditorViewModel

    init(viewModel: ItemEditorViewModel) {
        self.viewModel = viewModel
        self.tempItem = viewModel.item
        self.itemType = viewModel.item.type!
    }

    // MARK: - Body

    @ContentBuilder
    var body: some View {
        contentView
            .navigationTitle(L10n.metadata)
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.save, systemImage: "checkmark", role: Backport.confirm) {
                        viewModel.item = tempItem
                        viewModel.update(tempItem)
                    }
                    .backport
                    .buttonStyle(.glassProminent)
                    .disabled(viewModel.item == tempItem || viewModel.background.is(.updating))
                }
            }
            .isLoading(viewModel.background.states.contains(.updating))
            .navigationBarCloseButton {
                router.dismiss()
            }
            .onReceive(viewModel.events) { event in
                if case .updated = event {
                    UIDevice.feedback(.success)
                    router.dismiss()
                }
            }
            .errorAlert(viewModel.events)
    }

    // MARK: - Content View

    @ContentBuilder
    private var contentView: some View {
        Form {
            TitleSection(item: $tempItem)

            DateSection(
                item: $tempItem,
                itemType: itemType
            )

            if itemType == .series {
                SeriesSection(item: $tempItem)
            } else if itemType == .episode {
                EpisodeSection(item: $tempItem)
            }

            OverviewSection(
                item: $tempItem,
                itemType: itemType
            )

            ReviewsSection(item: $tempItem)

            ParentalRatingSection(item: $tempItem)

            if [.movie, .episode].contains(itemType) {
                MediaFormatSection(item: $tempItem)
            }

            LocalizationSection(item: $tempItem)

            LockMetadataSection(item: $tempItem)
        }
    }
}
