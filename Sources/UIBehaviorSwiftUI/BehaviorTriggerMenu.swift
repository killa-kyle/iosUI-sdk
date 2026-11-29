import SwiftUI
import UIBehaviorCore

#if canImport(UIKit)
  import UIKit

  /// Matches text before the actual native caret. Suggestions sit below the field.
  public struct BehaviorTriggerMenu: View {
    @Binding private var text: String
    private let label: String
    private let rules: [TriggerMatch.Rule]
    private let options: (TriggerMatch) -> [BehaviorToken]
    private let onChoose: (BehaviorToken) -> Void
    @State private var selection = NSRange(location: 0, length: 0)
    @State private var editing = false
    @State private var dismissed: TriggerMatch?
    @State private var focus = FocusNavigation<String>()

    public init(
      _ label: String, text: Binding<String>, rules: [TriggerMatch.Rule],
      options: @escaping (TriggerMatch) -> [BehaviorToken],
      onChoose: @escaping (BehaviorToken) -> Void = { _ in }
    ) {
      self.label = label
      _text = text
      self.rules = rules
      self.options = options
      self.onChoose = onChoose
    }

    private var currentMatch: TriggerMatch? {
      guard editing else { return nil }
      return TriggerMatch.find(in: text, selection: selection, rules: rules)
    }

    public var body: some View {
      let match = currentMatch.flatMap { $0 == dismissed ? nil : $0 }
      let candidates = match.map(options) ?? []
      VStack(alignment: .leading, spacing: 8) {
        TriggerField(
          label: label, text: $text, selection: $selection, editing: $editing,
          onKey: { key in
            guard let match = currentMatch, match != dismissed else { return false }
            let candidates = options(match)
            switch key {
            case .dismiss:
              dismissed = match
              return true
            case .previous, .next:
              guard !candidates.isEmpty else { return false }
              focus.move(key == .previous ? .previous : .next, order: candidates.map(\.id))
              return true
            case .submit:
              guard
                let token = candidates.first(where: { $0.id == focus.focused }) ?? candidates.first
              else { return false }
              choose(token, match: match)
              return true
            }
          }
        )
        .frame(minHeight: 44)
        if let match {
          if candidates.isEmpty { Text("No suggestions").foregroundStyle(.secondary) }
          ForEach(candidates) { token in
            Button {
              choose(token, match: match)
            } label: {
              Text(token.label).frame(minHeight: 44)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(
              focus.focused == token.id ? Color.accentColor.opacity(0.14) : .clear,
              in: RoundedRectangle(cornerRadius: 8)
            )
            .accessibilityAddTraits(focus.focused == token.id ? .isSelected : [])
          }
        }
      }
      .onChange(of: currentMatch) { _, new in
        if new != dismissed { dismissed = nil }
        focus = FocusNavigation()
      }
    }

    private func choose(_ token: BehaviorToken, match: TriggerMatch) {
      guard match == currentMatch, match != dismissed,
        options(match).contains(token),
        let (replacement, caret) = match.replacing(in: text, with: token.label + " ")
      else { return }
      text = replacement
      selection = caret
      onChoose(token)
    }
  }

  private struct TriggerField: UIViewRepresentable {
    enum Key: Equatable { case previous, next, submit, dismiss }
    let label: String
    @Binding var text: String
    @Binding var selection: NSRange
    @Binding var editing: Bool
    let onKey: (Key) -> Bool

    func makeUIView(context: Context) -> Field {
      let field = Field()
      field.borderStyle = .roundedRect
      field.font = .preferredFont(forTextStyle: .body)
      field.adjustsFontForContentSizeCategory = true
      field.autocapitalizationType = .none
      field.delegate = context.coordinator
      field.addTarget(
        context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
      return field
    }

    func updateUIView(_ field: Field, context: Context) {
      let coordinator = context.coordinator
      coordinator.parent = self
      field.onKey = onKey
      field.placeholder = label
      field.accessibilityLabel = label
      guard field.markedTextRange == nil else { return }
      coordinator.applying = true
      defer { coordinator.applying = false }
      if field.text != text { field.text = text }
      if field.selection != selection, selection.location >= 0, selection.length >= 0,
        selection.location <= text.utf16.count,
        selection.length <= text.utf16.count - selection.location,
        let start = field.position(from: field.beginningOfDocument, offset: selection.location),
        let end = field.position(from: start, offset: selection.length)
      {
        field.selectedTextRange = field.textRange(from: start, to: end)
      }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UITextFieldDelegate {
      var parent: TriggerField
      var applying = false
      init(_ parent: TriggerField) { self.parent = parent }
      @objc func changed(_ sender: Field) {
        guard !applying else { return }
        if parent.text != sender.text ?? "" { parent.text = sender.text ?? "" }
        if let selection = sender.selection, parent.selection != selection {
          parent.selection = selection
        }
        parent.editing = sender.isFirstResponder && sender.markedTextRange == nil
      }
      func textFieldDidChangeSelection(_ textField: UITextField) {
        if let field = textField as? Field { changed(field) }
      }
      func textFieldDidBeginEditing(_ textField: UITextField) {
        parent.editing = true
        if let field = textField as? Field { changed(field) }
      }
      func textFieldDidEndEditing(_ textField: UITextField) { parent.editing = false }
      func textFieldShouldReturn(_ textField: UITextField) -> Bool { !parent.onKey(.submit) }
    }

    final class Field: UITextField {
      var onKey: ((Key) -> Bool)?
      var selection: NSRange? {
        selectedTextRange.map {
          NSRange(
            location: offset(from: beginningOfDocument, to: $0.start),
            length: offset(from: $0.start, to: $0.end))
        }
      }
      override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if markedTextRange == nil, presses.count == 1, let code = presses.first?.key?.keyCode {
          let key: Key?
          switch code {
          case .keyboardUpArrow: key = .previous
          case .keyboardDownArrow: key = .next
          case .keyboardEscape: key = .dismiss
          default: key = nil
          }
          if let key, onKey?(key) == true { return }
        }
        super.pressesBegan(presses, with: event)
      }
    }
  }
#endif
