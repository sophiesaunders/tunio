//
//  ToggleSwitch.swift
//  Tunio
//
//  Created by Sophie Saunders on 6/12/24.
//

import SwiftUI

/// Two-segment ♭ | ♯ picker for how accidentals are spelled.
struct ToggleSwitch: View {
    @Binding var toggleOn: Bool   // true = sharps

    var body: some View {
        HStack(spacing: 0) {
            segment("♭", label: "Show flats", selected: !toggleOn) { toggleOn = false }
            segment("♯", label: "Show sharps", selected: toggleOn) { toggleOn = true }
        }
        .padding(4)
        .background(Palette.card, in: Capsule())
        .overlay(Capsule().stroke(Palette.border))
        .animation(.spring(duration: 0.25), value: toggleOn)
    }

    private func segment(_ symbol: String, label: String, selected: Bool,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol)
                .font(.custom("GentiumPlus", size: 22))
                .foregroundStyle(selected ? Color.white : Palette.ink)
                .frame(width: 48, height: 40)
                .background(selected ? Palette.orangeDeep : Color.clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
