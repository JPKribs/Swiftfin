//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import Mantis
import SwiftUI
@_spi(Advanced) import SwiftUIIntrospect

extension View {

    /// - Important: This does nothing on iOS.
    @ContentBuilder
    func focusSection() -> some View {
        self
    }

    @ContentBuilder
    func navigationBarFilterDrawer(
        viewModel: FilterViewModel,
        types: [ItemFilterType]
    ) -> some View {
        modifier(
            NavigationBarFilterDrawerModifier(
                types: types,
                viewModel: viewModel
            )
        )
    }

    @ContentBuilder
    func navigationBarCloseButton(
        disabled: Bool = false,
        _ action: @escaping () -> Void
    ) -> some View {
        navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.close, systemImage: "xmark", role: Backport.close, action: action)
                        .tint(.primary)
                        .disabled(disabled)
                }
            }
    }

    @ContentBuilder
    func listRowCornerRadius(_ radius: CGFloat) -> some View {
        introspect(.listCell, on: .iOS(.v18...)) { cell in
            if #available(iOS 26, *) {
                cell.cornerConfiguration = .uniformCorners(radius: .fixed(radius))
            } else {
                cell.layer.cornerRadius = radius
            }
        }
    }

    /// Photo Picker with cropping after selection
    @ContentBuilder
    func photoPicker(
        isPresented: Binding<Bool>,
        isSaving: Bool,
        cropShape: Mantis.CropShapeType = .rect,
        presetRatio: Mantis.PresetFixedRatioType = .canUseMultiplePresetFixedRatio(defaultRatio: 0),
        onSave: @escaping (UIImage) -> Void
    ) -> some View {
        modifier(
            PhotoPickerModifier(
                isPresented: isPresented,
                isSaving: isSaving,
                cropShape: cropShape,
                presetRatio: presetRatio,
                onSave: onSave
            )
        )
    }
}
