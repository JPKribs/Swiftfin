//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import SwiftUI

struct IsLoadingPreferenceKey: PreferenceKey {

    static let defaultValue: Bool = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

struct LoadingIndicatorModifier: ViewModifier {

    @State
    private var isLoading = false

    @ContentBuilder
    func body(content: Content) -> some View {
        content
            .onPreferenceChange(IsLoadingPreferenceKey.self) { newValue in
                isLoading = newValue
            }
            .toolbar {
                if isLoading {
                    ToolbarItem(placement: .topBarTrailing) {
                        ProgressView()
                            .tint(.primary)
                    }
                }
            }
    }
}
