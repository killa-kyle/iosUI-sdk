import SwiftUI
import UIBehaviorCore

struct InlineFileRename: View {
  private struct File: Identifiable {
    let id: String
    var name: String
    let size: String
  }

  @State private var files = [
    File(id: "notes", name: "Meeting notes.txt", size: "4 KB"),
    File(id: "plan", name: "Garden plan.pdf", size: "1.2 MB"),
    File(id: "seeds", name: "Seed order.csv", size: "18 KB"),
  ]
  @State private var editing: String?
  @State private var draft = ""
  @State private var validation = FieldValidation()
  @FocusState private var fieldFocused: Bool
  @AccessibilityFocusState private var renameFocus: String?

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      ForEach(files) { file in
        if editing == file.id {
          VStack(alignment: .leading, spacing: 8) {
            TextField("File name", text: $draft)
              .textFieldStyle(.roundedBorder)
              .textInputAutocapitalization(.never)
              .autocorrectionDisabled()
              .focused($fieldFocused)
              .onAppear { fieldFocused = true }
              .onSubmit { save(file.id) }
              .onChange(of: draft) { _, _ in validate(file.id) }
              .onKeyPress(.escape) {
                finish(file.id)
                return .handled
              }
            ForEach(validation.visibleErrors, id: \.self) { error in
              Text(error).font(.caption).foregroundStyle(.red)
                .accessibilityIdentifier("rename-error")
            }
            HStack {
              Button("Save") { save(file.id) }.buttonStyle(.borderedProminent)
              Button("Cancel") { finish(file.id) }.buttonStyle(.bordered)
            }
          }
        } else {
          HStack {
            Label(file.name, systemImage: "doc")
            Spacer()
            Text(file.size).font(.caption).foregroundStyle(.secondary)
            Button("Rename \(file.name)", systemImage: "pencil") {
              draft = file.name
              validation.reset()
              editing = file.id
            }.labelStyle(.iconOnly).buttonStyle(.bordered)
              .accessibilityFocused($renameFocus, equals: file.id)
          }.frame(minHeight: 44)
        }
      }
    }
  }

  private var cleanName: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

  private func validate(_ id: String) {
    if cleanName.isEmpty || cleanName == "." || cleanName == ".." || cleanName.contains("/") {
      validation.validate(["Enter a valid file name."])
    } else if files.contains(where: {
      $0.id != id && $0.name.caseInsensitiveCompare(cleanName) == .orderedSame
    }) {
      validation.validate(["A file already uses that name."])
    } else {
      validation.validate([])
    }
  }

  private func save(_ id: String) {
    validation.submit()
    validate(id)
    guard validation.isValid, let index = files.firstIndex(where: { $0.id == id }) else { return }
    files[index].name = cleanName
    finish(id)
  }

  private func finish(_ id: String) {
    fieldFocused = false
    editing = nil
    renameFocus = id
  }
}
