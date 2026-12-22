# widgets/message/text/ — Text Bubble Renderer

## Files
| File | Purpose |
|------|---------|
| `desktop_text_selection.dart` | Desktop mouse selection of a bubble's text, its right-click menu, and the hand-off to the message popup |
| `text_bubble.dart` | Renders the text content for a single message part; handles plain text, rich text (attributed body), mentions, and edit-unsent styling |

## How Text is Rendered
1. If `part.attributedBody` is non-null → `AttributedBodyHelpers.buildAttributedText()` for rich text (bold/italic/mentions/links)
2. Otherwise → plain `SelectableText` with `TextStyle` from `context.theme`

## Edit / Unsent States
- Edited messages show strikethrough on the original text part
- Unsent parts show "Unsent" label in muted style

## Related
- Attributed body helper: `lib/helpers/ui/attributed_body_helpers.dart`
- Message part model: `lib/database/global/message_part.dart`
- Parent dispatcher: `../message_holder.dart` → `MessagePartContent`

## Desktop Text Selection
On desktop `TextBubble` wraps the whole bubble, padding included, in `DesktopTextSelection` (a `SelectionArea`), so a
drag can start anywhere in the bubble, such as just past the last character. The `RichText` takes the registrar from
`SelectionContainer.maybeOf` and the color from `DefaultSelectionStyle`. Mouse drag selects, Ctrl+C
copies, and a click outside clears it (Flutter only does that on web, so a `TapRegion` unfocuses the area).
A right-click on the selection shows the platform text menu (Copy, Select All) plus "More Options"; a right-click with
nothing selected, or outside the selection, opens the message popup. The `SelectionArea` wins the right-click gesture
over `MessagePopupHolder`, so the popup is opened through `MessagePopupHolder.popupOpenerOf`. Double-click stays the
holder's (quick tapback or popup), so it doesn't select a word. On desktop `SwipeToReplyWrapper` ignores the mouse and
the timestamp drag in `MessagesView` takes no pointers: a horizontal drag recognizer above the bubble accepts after
1 px and the selection's after 2 px, so either would take a slow mouse drag. Inside the popup the text is selectable
too, with no "More Options".
