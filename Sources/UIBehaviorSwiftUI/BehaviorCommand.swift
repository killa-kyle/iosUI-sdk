import SwiftUI
import UIBehaviorCore

public struct BehaviorCommandMenu: View {
  @Binding private var model: CommandMenuBehavior
  private let onAction: (String) -> Void
  @FocusState private var searchFocused: Bool

  public init(_ model: Binding<CommandMenuBehavior>, onAction: @escaping (String) -> Void) {
    _model = model
    self.onAction = onAction
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      if model.depth > 0 {
        Button("Back", systemImage: "chevron.left") { goBack() }
      }
      TextField("Search commands", text: Binding(get: { model.query }, set: { model.search($0) }))
        .textFieldStyle(.roundedBorder)
        .focused($searchFocused)
        .onSubmit {
          if model.focused == nil { model.move(.first) }
          choose()
        }
        .onKeyPress(.downArrow) {
          model.move(.next)
          return .handled
        }
        .onKeyPress(.upArrow) {
          model.move(.previous)
          return .handled
        }
        .onKeyPress(.escape) {
          if model.back() { return .handled }
          if !model.query.isEmpty {
            model.search("")
            return .handled
          }
          return .ignored
        }
      if model.results.isEmpty { Text("No commands").foregroundStyle(.secondary) }
      ForEach(model.results) { item in
        Button {
          choose(item.id)
        } label: {
          HStack {
            Text(item.title)
            Spacer()
            if !item.children.isEmpty { Image(systemName: "chevron.right") }
          }
          .frame(minHeight: 44)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!item.enabled)
        .background(
          model.focused == item.id ? Color.accentColor.opacity(0.14) : .clear,
          in: RoundedRectangle(cornerRadius: 8)
        )
        .accessibilityAddTraits(model.focused == item.id ? .isSelected : [])
      }
    }
  }

  private func choose(_ id: String? = nil) {
    let depth = model.depth
    if let action = model.activate(id) { onAction(action) }
    if depth != model.depth { searchFocused = true }
  }

  private func goBack() {
    if model.back() { searchFocused = true }
  }
}
