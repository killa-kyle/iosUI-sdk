import SwiftUI
import UIBehaviorCore
import UIBehaviorSwiftUI

struct KitchenTimerExample: View {
  @State private var minutes = 3
  private let presets = [("Tea", 3), ("Eggs", 7), ("Pasta", 11), ("Rice", 18)]

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("\(minutes) min").font(.title.monospacedDigit())
        .accessibilityIdentifier("timer-minutes")
      Picker("Minutes", selection: $minutes) {
        ForEach(1...60, id: \.self) { minute in Text("\(minute)").tag(minute) }
      }.pickerStyle(.wheel)
        .frame(height: 132)
      HStack {
        ForEach(presets, id: \.0) { name, duration in
          Button(name) { minutes = duration }
            .buttonStyle(.bordered)
            .accessibilityAddTraits(minutes == duration ? .isSelected : [])
        }
      }
    }
  }
}

struct BrightnessSliderExample: View {
  @State private var brightness = BoundedValue(0, in: 0...100, step: 1)

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      RoundedRectangle(cornerRadius: 18)
        .fill(Color(white: brightness.value / 100))
        .overlay {
          Image(systemName: "sun.max.fill")
            .foregroundStyle(brightness.value < 50 ? .white : .black)
        }
        .frame(height: 100)
        .accessibilityHidden(true)
      BehaviorSlider($brightness) { Text("Brightness") }
        .accessibilityIdentifier("brightness-slider")
      Text("\(Int(brightness.value))%").font(.headline.monospacedDigit())
        .accessibilityIdentifier("brightness-value")
    }
    .padding(.horizontal, 24)
  }
}
