import SwiftUI
import UIBehaviorCore

/// Text runs remain independently editable around removable native token controls.
public struct BehaviorTokenInput: View {
  @Binding private var model: TokenInput
  private let makeToken: (String) -> BehaviorToken?
  @FocusState private var focusedRun: Int?

  public init(_ model: Binding<TokenInput>, makeToken: @escaping (String) -> BehaviorToken?) {
    _model = model
    self.makeToken = makeToken
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      ForEach(model.textRuns.indices, id: \.self) { index in
        HStack {
          TextField(
            index == model.tokens.count ? "Add token or text" : "Text before token",
            text: Binding(
              get: { model.textRuns.indices.contains(index) ? model.textRuns[index] : "" },
              set: { model.edit($0, run: index) })
          )
          .textFieldStyle(.roundedBorder)
          .focused($focusedRun, equals: index)
          .onSubmit { if index == model.tokens.count { add() } }
          if index == model.tokens.count {
            Button("Add token", systemImage: "plus") { add() }.labelStyle(.iconOnly)
              .disabled(pending.isEmpty)
          }
        }
        if model.tokens.indices.contains(index) {
          let token = model.tokens[index]
          HStack {
            Text(token.label)
            Button("Remove \(token.label)", systemImage: "xmark.circle") {
              if model.remove(token.id) { focusedRun = index }
            }.labelStyle(.iconOnly)
          }.padding(.horizontal, 10).frame(minHeight: 44)
            .background(.thinMaterial, in: Capsule())
        }
      }
    }
  }

  private var pending: String {
    (model.textRuns.last ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private func add() {
    guard !pending.isEmpty, let token = makeToken(pending),
      let text = model.textRuns.last
    else { return }
    let index = model.tokens.count
    if model.insert(token, run: index, replacing: NSRange(location: 0, length: text.utf16.count)) {
      focusedRun = index + 1
    }
  }
}
