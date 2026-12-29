//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import Foundation
import JellyfinAPI
import Pulse

@MainActor
@Observable
@StatefulObservable
final class LogsViewModel: ViewModel {

    @CasePathable
    enum Action {

        case upload

        var transition: Transition {
            .to(.uploading, then: .initial)
        }
    }

    enum Event {

        case error
    }

    enum State {

        case initial
        case uploading
    }

    @Function(\Action.Cases.upload)
    private func _upload() async throws {
        let report = try await LoggerStore.shared.exportText()
        let request = Paths.logFile(report)

        _ = try await send(request)
    }
}
