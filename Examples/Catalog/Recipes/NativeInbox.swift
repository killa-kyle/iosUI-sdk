import SwiftUI
import UIBehaviorCore
import UIBehaviorSwiftUI
import UIKit

/// Combines the upstream inbox shortcuts and mail swipe examples.
struct NativeInbox: View {
  private struct Message: Identifiable {
    let id: String
    let sender: String
    let subject: String
    let position: Int
    var starred = false
  }

  @State private var messages = [
    Message(
      id: "design", sender: "Maya Chen", subject: "Design review moved to Thursday", position: 0),
    Message(id: "invoice", sender: "Billing", subject: "Your invoice is ready", position: 1),
    Message(id: "photos", sender: "Sam Lee", subject: "Photos from the offsite", position: 2),
  ]
  @State private var active = Selection<String>(selected: ["design"])
  @State private var focus = FocusNavigation<String>(focused: "design", wraps: false)
  @State private var help = Disclosure()
  @State private var notices = ToastQueue()
  @State private var archived: [String: Message] = [:]
  @AccessibilityFocusState private var accessibilityRow: String?

  var body: some View {
    List {
      Section {
        HStack {
          Button("Previous", systemImage: "arrow.up") { step(.previous) }
            .keyboardShortcut("k", modifiers: [])
          Spacer()
          Button("Next", systemImage: "arrow.down") { step(.next) }
            .keyboardShortcut("j", modifiers: [])
          Spacer()
          Button("Shortcuts", systemImage: "keyboard") { help.open() }
            .keyboardShortcut("?", modifiers: [])
        }.buttonStyle(.borderless)
        HStack {
          Button("Star", systemImage: "star") {
            if let id = focus.focused { star(id) }
          }.keyboardShortcut("s", modifiers: [])
          Spacer()
          Button("Archive", systemImage: "archivebox") {
            if let id = focus.focused { archive(id) }
          }.keyboardShortcut("e", modifiers: [])
            .accessibilityIdentifier("inbox-archive-selection")
        }.buttonStyle(.borderless).disabled(messages.isEmpty)
      }
      Section("Messages") {
        if messages.isEmpty { Text("Inbox empty") }
        ForEach(messages) { message in
          Button {
            select(message.id)
          } label: {
            HStack {
              VStack(alignment: .leading, spacing: 5) {
                Text(message.sender).font(.headline)
                Text(message.subject).foregroundStyle(.secondary)
              }
              Spacer()
              if message.starred {
                Image(systemName: "star.fill").foregroundStyle(.orange)
                  .accessibilityLabel("Starred")
              }
            }.contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .listRowBackground(
            active.selected.contains(message.id)
              ? Color.accentColor.opacity(0.15)
              : Color(uiColor: .secondarySystemGroupedBackground)
          )
          .accessibilityIdentifier("inbox-" + message.id)
          .accessibilityAddTraits(active.selected.contains(message.id) ? .isSelected : [])
          .accessibilityFocused($accessibilityRow, equals: message.id)
          .swipeActions(edge: .leading) {
            Button(message.starred ? "Unstar" : "Star", systemImage: "star") { star(message.id) }
              .tint(.orange)
          }
          .swipeActions(edge: .trailing) {
            Button("Archive", systemImage: "archivebox") { archive(message.id) }.tint(.indigo)
          }
        }
      }
    }
    .safeAreaInset(edge: .bottom) {
      if notices.current != nil {
        BehaviorToastRegion($notices) { restore($0) }.padding(.horizontal)
      }
    }
    .behaviorSheet($help) {
      VStack(alignment: .leading, spacing: 12) {
        Text("Inbox shortcuts").font(.title2.bold())
        Text("J / K · Next / previous")
        Text("S · Star or unstar")
        Text("E · Archive")
        Button("Done") { help.dismiss(.action) }
      }.padding(24).presentationDetents([.medium])
    }
    .onChange(of: notices.entries) { _, entries in
      let liveIDs = Set(entries.map(\.id))
      archived = archived.filter { liveIDs.contains($0.key) }
    }
  }

  private func select(_ id: String) {
    focus.focus(id, order: messages.map(\.id))
    active.choose(id)
  }

  private func step(_ direction: FocusNavigation<String>.Movement) {
    guard let id = focus.move(direction, order: messages.map(\.id)) else { return }
    active.choose(id)
    accessibilityRow = id
  }

  private func star(_ id: String) {
    guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
    messages[index].starred.toggle()
  }

  private func archive(_ id: String) {
    guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
    let message = messages.remove(at: index)
    if active.selected.contains(id) {
      if messages.isEmpty {
        active.clear()
        focus.focus(nil, order: [])
      } else {
        let replacement = messages[min(index, messages.count - 1)].id
        select(replacement)
        accessibilityRow = replacement
      }
    }
    archived[id] = message
    notices.enqueue(
      BehaviorToast(id, title: "Message archived", action: "Undo", duration: 8),
      at: ProcessInfo.processInfo.systemUptime)
  }

  private func restore(_ id: String) {
    guard let message = archived.removeValue(forKey: id) else { return }
    let index = messages.firstIndex { $0.position > message.position } ?? messages.endIndex
    messages.insert(message, at: index)
    select(id)
    accessibilityRow = id
  }
}
