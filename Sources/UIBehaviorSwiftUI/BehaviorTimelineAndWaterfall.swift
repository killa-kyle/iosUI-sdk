import SwiftUI
import UIBehaviorCore

public struct BehaviorTimeline: View {
  @Binding private var model: TimelineBehavior
  @FocusState private var focused: String?
  private let onSelect: (TimelineEvent) -> Void

  public init(
    _ model: Binding<TimelineBehavior>, onSelect: @escaping (TimelineEvent) -> Void = { _ in }
  ) {
    _model = model
    self.onSelect = onSelect
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      ForEach(model.events) { event in
        Button {
          model.select(event.id)
          onSelect(event)
        } label: {
          HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: "circle.fill").font(.caption).foregroundStyle(.tint)
              .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
              Text(event.date, format: .dateTime.month().day().hour().minute())
                .font(.caption).foregroundStyle(.secondary)
              Text(event.title).font(.headline)
              if let detail = event.detail { Text(detail) }
            }
            Spacer(minLength: 0)
          }.frame(minHeight: 44).padding(.vertical, 4).contentShape(Rectangle())
        }.buttonStyle(.plain)
          .focused($focused, equals: event.id)
          .onKeyPress(.upArrow) { move(.previous, from: event.id) }
          .onKeyPress(.downArrow) { move(.next, from: event.id) }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Timeline")
  }

  private func move(_ direction: FocusNavigation<String>.Movement, from id: String)
    -> KeyPress.Result
  {
    model.select(id)
    guard let next = model.move(direction) else { return .ignored }
    focused = next
    return .handled
  }
}

public struct BehaviorWaterfall: View {
  @Binding private var model: WaterfallBehavior

  public init(_ model: Binding<WaterfallBehavior>) { _model = model }

  public var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      if model.rows.isEmpty {
        Text("No spans").foregroundStyle(.secondary)
      } else {
        HStack {
          Text("0 s")
          Spacer()
          Text(seconds(model.axis.upperBound - model.axis.lowerBound))
        }.font(.caption.monospacedDigit())
          .accessibilityHidden(true)
        ForEach(model.rows) { row in
          VStack(alignment: .leading, spacing: 4) {
            if row.span.children.isEmpty {
              HStack {
                Text(row.span.title)
                Spacer()
                Text(seconds(row.span.duration))
              }
              .padding(.leading, indent(row.depth))
            } else {
              let expanded = model.expanded.contains(row.id)
              Button {
                model.toggle(row.id)
              } label: {
                HStack {
                  Image(systemName: expanded ? "chevron.down" : "chevron.right")
                    .accessibilityHidden(true)
                  Text(row.span.title)
                  Spacer()
                  Text(seconds(row.span.duration))
                }.frame(minHeight: 44).contentShape(Rectangle())
              }
              .padding(.leading, indent(row.depth))
              .buttonStyle(.plain)
              .accessibilityValue(expanded ? "Expanded" : "Collapsed")
            }
            GeometryReader { geometry in
              let placement = model.placement(for: row.span)
              let width = geometry.size.width
              let left = min(max(0, width - 1), width * placement.lowerBound)
              Capsule().fill(.quaternary)
              Capsule().fill(Color.accentColor)
                .frame(
                  width: min(
                    max(0, width - left),
                    max(1, width * (placement.upperBound - placement.lowerBound)))
                )
                .offset(x: left)
            }.frame(height: 5).accessibilityHidden(true)
          }
        }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Waterfall")
  }

  private func indent(_ depth: Int) -> CGFloat { CGFloat(min(depth, 6)) * 12 }

  private func seconds(_ value: TimeInterval) -> String {
    guard value.isFinite else { return "—" }
    return value.formatted(.number.precision(.fractionLength(0...3))) + " s"
  }
}
