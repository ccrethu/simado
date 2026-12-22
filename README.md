# Simado

A simple Markdown editor for Linux, Windows and macOS, written in Flutter.

You write plain Markdown on the left and see the formatted page on the right.

## What it does (0.0.1)

- New, open, save and save as, with the system's file dialogs.
- Text and preview side by side, or only one of them.
- The preview follows while you type: headings, lists, task lists, tables, quotes,
  code, links, and pictures that lie next to the file.
- It asks before changes are lost: on New, on Open and when the window is closed.
- A file's Windows line ends and byte order mark are kept as they were.
- Follows the system's light or dark appearance.
- `simado file.md` opens a file from the command line.

| Keys           | Command  |
| -------------- | -------- |
| Ctrl+N         | New      |
| Ctrl+O         | Open     |
| Ctrl+S         | Save     |
| Ctrl+Shift+S   | Save as  |

On a Mac the keys are with ⌘ in place of Ctrl.

## Build

Simado needs the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable,
3.50 or newer) and what Flutter asks for on each system (`flutter doctor` tells).

```sh
flutter pub get
flutter run                     # start it for development
flutter build linux --release   # or: windows, macos
```

A build is made on the system it is for: the Windows app on Windows, the macOS app on a
Mac. The workflow "Desktop builds" on GitHub (started by hand) makes them without such a
computer.

## Checks

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

## The code

| File                    | What is in it                                             |
| ----------------------- | --------------------------------------------------------- |
| `lib/main.dart`         | Start; takes the file from the command line               |
| `lib/app.dart`          | The app and its light and dark theme                      |
| `lib/document.dart`     | The file being edited: text, path, changed or not         |
| `lib/editor_page.dart`  | The window: commands, text, preview, status line          |
| `lib/preview.dart`      | The formatted page and its styles                         |
