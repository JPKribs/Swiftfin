//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import PulseUI
import SwiftUI

struct LogsView: View {

    #if os(tvOS)
    @State
    private var viewModel = LogsViewModel()
    @State
    private var isPresentingConfirmation = false
    #endif

    @ContentBuilder
    var body: some View {
        ConsoleView()
            #if os(tvOS)
                .toolbar {
                    if viewModel.userSession != nil {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(L10n.export) {
                                isPresentingConfirmation = true
                            }
                            .disabled(viewModel.state == .uploading)
                        }
                    }
                }
                .confirmationDialog(
                    L10n.exportToJellyfin,
                    isPresented: $isPresentingConfirmation,
                    titleVisibility: .visible
                ) {
                    Button(L10n.send) {
                        viewModel.upload()
                    }

                    Button(L10n.cancel, role: .cancel) {}
                } message: {
                    Text(L10n.exportToJellyfinMessage)
                }
                .errorAlert(viewModel.events)
            #endif
    }
}
