//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import JellyfinAPI
import SwiftUI

struct ServerUserLiveTVAccessView: View {

    @CurrentDate
    private var currentDate: Date

    @Router
    private var router

    @State
    private var tempPolicy: UserPolicy

    private let viewModel: ServerUserAdminViewModel

    init(viewModel: ServerUserAdminViewModel) {
        self.viewModel = viewModel

        guard let policy = viewModel.user.policy else {
            preconditionFailure("User policy cannot be empty.")
        }

        self.tempPolicy = policy
    }

    @ContentBuilder
    var body: some View {
        List {
            Section(L10n.access) {
                Toggle(
                    L10n.liveTVAccess,
                    isOn: $tempPolicy.enableLiveTvAccess.coalesce(false)
                )
                Toggle(
                    L10n.liveTVRecordingManagement,
                    isOn: $tempPolicy.enableLiveTvManagement.coalesce(false)
                )
            }
        }
        .toolbarTitleDisplayMode(.inline)
        .navigationTitle(L10n.liveTVAccessCapitalized)
        .navigationBarCloseButton {
            router.dismiss()
        }
        .refreshable {
            viewModel.refresh()
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(L10n.save, systemImage: "checkmark", role: Backport.confirm) {
                    if tempPolicy != viewModel.user.policy {
                        viewModel.updatePolicy(tempPolicy)
                    }
                }
                .backport
                .buttonStyle(.glassProminent)
                .disabled(viewModel.user.policy == tempPolicy || viewModel.background.is(.updating))
            }
        }
        .isLoading(viewModel.background.is(.updating))
        .onReceive(viewModel.events) { event in
            if case .updated = event {
                UIDevice.feedback(.success)
                router.dismiss()
            }
        }
        .errorAlert(viewModel.events)
    }
}
