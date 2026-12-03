# Native examples from Vercel UI SDK

Open the **BehaviorCatalog** scheme in Xcode, run it on an iOS simulator,
then tap **All behavior demos**. To open a story directly, add
`--story <id>` to the scheme’s launch arguments.

```sh
xcodegen generate --spec Examples/project.yml
open Examples/BehaviorCatalog.xcodeproj
```

| Story | Try it | Swift source | Upstream |
| --- | --- | --- | --- |
| Inbox gestures and shortcuts (`inbox`) | Move between messages with Next / Previous or a hardware keyboard. Swipe right to star, swipe left to archive, then tap Undo to restore a message. | [NativeInbox.swift](../Examples/Catalog/Recipes/NativeInbox.swift) | [Inbox shortcuts][inbox], [mail swipes][swipe] |
| Inline file rename (`inlineRename`) | Tap a pencil, edit the name, and save or cancel. A blank, invalid, or duplicate name keeps the editor open and shows the error. | [InlineFileRename.swift](../Examples/Catalog/Recipes/InlineFileRename.swift) | [File rename][rename] |
| Permission tree (`roleAccess`) | Expand a group, toggle a permission, or apply access to the whole group. The group shows its mixed state and keeps the required View pages permission on. | [RoleAccessExample.swift](../Examples/Catalog/Recipes/RoleAccessExample.swift) | [Access tree][tree] |
| Kitchen timer wheel (`kitchenTimer`) | Spin the native wheel from 1 to 60 minutes or jump to a preset. The wheel and preset buttons share one selection. | [NativePickerExamples.swift](../Examples/Catalog/Recipes/NativePickerExamples.swift) | [Timer wheel][timer] |
| Brightness slider (`brightness`) | Drag between 0% and 100%. The label, preview, and accessible slider value follow the same bounded value. | [NativePickerExamples.swift](../Examples/Catalog/Recipes/NativePickerExamples.swift) | [Slider endpoints][edge] |

The inbox combines `FocusNavigation`, `Selection`, and `ToastQueue` with SwiftUI
list gestures and shortcuts. Rename uses `FieldValidation` with a native text
field. The access tree uses `Selection` for bulk changes and native toggles for
individual grants. The timer uses SwiftUI’s wheel picker directly. Brightness
uses `BoundedValue` through the SDK’s `BehaviorSlider`. All changes apply to sample
data in the catalog.

[inbox]: https://github.com/vercel-labs/ui/blob/87a656230a7112b4b5339437e1d52927b0ba9b15/examples/shortcuts/react/inbox.tsx
[swipe]: https://github.com/vercel-labs/ui/blob/87a656230a7112b4b5339437e1d52927b0ba9b15/examples/behaviors/react/swipe-mail.tsx
[rename]: https://github.com/vercel-labs/ui/blob/87a656230a7112b4b5339437e1d52927b0ba9b15/examples/behaviors/react/inline-edit-files.tsx
[tree]: https://github.com/vercel-labs/ui/blob/87a656230a7112b4b5339437e1d52927b0ba9b15/examples/behaviors/react/tree-check-access.tsx
[timer]: https://github.com/vercel-labs/ui/blob/87a656230a7112b4b5339437e1d52927b0ba9b15/examples/behaviors/react/scroll-picker-timer.tsx
[edge]: https://github.com/vercel-labs/ui/blob/87a656230a7112b4b5339437e1d52927b0ba9b15/examples/components/slider/react/edge.tsx
