import SwiftUI
import UIBehaviorCore

struct RoleAccessExample: View {
  private struct Permission: Identifiable {
    let id: String
    let title: String
    var required = false
  }
  private struct Group: Identifiable {
    let title: String
    let permissions: [Permission]
    var id: String { title }
  }
  private let groups = [
    Group(
      title: "Pages",
      permissions: [
        Permission(id: "view", title: "View pages", required: true),
        Permission(id: "edit", title: "Edit pages"),
        Permission(id: "publish", title: "Publish pages"),
      ]),
    Group(
      title: "Members",
      permissions: [
        Permission(id: "members", title: "See members"),
        Permission(id: "invite", title: "Invite members"),
      ]),
  ]
  @State private var grants = Selection<String>(mode: .multiple, selected: ["view", "edit"])
  @State private var expanded: Set<String> = ["Pages", "Members"]

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("Editor permissions").font(.headline)
      ForEach(groups) { group in
        DisclosureGroup(
          isExpanded: Binding(
            get: { expanded.contains(group.id) },
            set: { if $0 { expanded.insert(group.id) } else { expanded.remove(group.id) } })
        ) {
          ForEach(group.permissions) { item in
            Toggle(
              isOn: Binding(
                get: { grants.selected.contains(item.id) },
                set: { _ in grants.toggle(item.id, disabled: item.required ? [item.id] : []) }
              )
            ) {
              Label(item.title, systemImage: item.required ? "lock" : "checkmark.shield")
            }
            .disabled(item.required)
            .accessibilityHint(item.required ? "Required permission" : "")
          }
        } label: {
          Label(group.title, systemImage: "folder")
        }
        let ids = group.permissions.map(\.id)
        let required = Set(group.permissions.filter(\.required).map(\.id))
        let granted = ids.filter { grants.selected.contains($0) }.count
        Button {
          grants.toggleAll(order: ids, disabled: required)
        } label: {
          Label(
            group.title + " access",
            systemImage: granted == 0
              ? "square" : granted == ids.count ? "checkmark.square.fill" : "minus.square.fill")
        }
        .accessibilityValue(granted == 0 ? "None" : granted == ids.count ? "All" : "Mixed")
        .disabled(ids.allSatisfy { required.contains($0) })
      }
      Text(
        grants.selected.count == 1
          ? "1 permission granted" : "\(grants.selected.count) permissions granted"
      )
      .font(.caption).accessibilityIdentifier("permission-count")
    }
  }
}
