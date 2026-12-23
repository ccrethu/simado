# Simado

A simple Markdown editor for Linux, Windows and macOS, written in Flutter.

You write plain Markdown on the left and see the formatted page on the right.

## What it does

- Several files open at once, each in a tab; new, open (also several at a time), save,
  save as and close, with the system's file dialogs.
- "Open recent" in the menu lists the last ten files; "Clear list" there empties it.
- Text and preview side by side, or only one of them. They scroll together: the
  heading, paragraph or table at the top of one is at the top of the other.
- The preview follows while you type: headings, lists, task lists, tables, quotes,
  code, links, and pictures that lie next to the file.
- Formulas in LaTeX: `$a^2 + b^2$` or `\(…\)` inside a line, `$$…$$` or `\[…\]` set
  off, and as a block of their own between two lines of `$$`. A price like $5 stays a
  price; `\$` is a plain dollar sign. A formula with a mistake is shown as its source
  in red.
- Printing and PDF files: "Print…" opens the system's print dialog, "Export as PDF…" writes
  a file. Both ask first what to put on paper: the text as it is written, or the formatted
  page (what the window shows is offered). The pages can have the file's name and their
  number at the foot.
- A right click on a tab closes it, all tabs, those to its right or left, or those with
  unsaved changes.
- It asks before changes are lost: when a tab or the window is closed.
- A file's Windows line ends and byte order mark are kept as they were.
- `simado notes.md plan.md` opens files from the command line.

The bar above the text holds the tabs, a switch between the three views and the menu button. Everything
is in that menu, and on the keyboard:

| Keys           | Command           |
| -------------- | ----------------- |
| Ctrl+N         | New               |
| Ctrl+O         | Open              |
| Ctrl+S         | Save              |
| Ctrl+Shift+S   | Save as           |
| Ctrl+P         | Print             |
| Ctrl+Shift+P   | Export as PDF     |
| Ctrl+W         | Close             |
| Ctrl+1         | Text only         |
| Ctrl+2         | Text and preview  |
| Ctrl+3         | Preview only      |
| Ctrl+Tab       | Next tab          |
| Ctrl+Shift+Tab | Previous tab      |
| Ctrl+,         | Settings          |
| Ctrl+Q         | Quit              |

On a Mac the keys are with ⌘ in place of Ctrl, except the two for the tabs.

### Settings

- **Appearance:** light, dark, or as the system is set.
- **Theme:** Simado, Solarized, Gruvbox, Nord, Catppuccin, GitHub, Tokyo Night, One and
  Rosé Pine, each with a light and a dark form.
- **Language:** English or German, or the system's language.
- **Text:** for the editor and for the preview, each on its own: the font (sans, serif,
  mono, or any installed font by its name), the size and the line spacing; for the preview
  also the room between paragraphs. Headings and formulas grow with the size, code stays in
  fixed width. A font name the system does not know leaves the text in the app's font.

A choice applies at once and is kept for the next start.

### On paper

Printed pages and PDF files follow the settings for the text: the editor's for the text as
it is written, the preview's for the formatted page. Sizes are a point for every pixel of
the screen's (16 on the screen is 12 pt on paper); the margins are 2 cm.

- **Fonts:** a PDF file needs the font's file, and the fonts of the system cannot be had.
  Simado brings DejaVu Sans, DejaVu Serif and DejaVu Sans Mono (`assets/fonts/`) for the
  three kinds. A font chosen by its name is replaced by the sans (preview) or mono (editor)
  one on paper.
- **Formulas** are put in as pictures (about 380 dots per inch), so their signs cannot be
  selected in the PDF file. All other text can.
- **Pictures** that are files beside the document are printed; pictures of the web are not
  fetched, their describing text stands in for them.
- **Links** to web and mail addresses can be clicked in the PDF file.
- A table with a cell that could be higher than a page is printed cell below cell.

## Build

Simado needs the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable,
3.50 or newer) and what Flutter asks for on each system (`flutter doctor` tells).

```sh
flutter pub get
flutter run                     # start it for development
flutter build linux --release   # or: windows, macos
```

A build is made on the system it is for: the Windows app on Windows, the macOS app on a
Mac. Three workflows on GitHub make them, each started by hand (Actions → Run workflow):

| Workflow         | What it makes                                                        |
| ---------------- | -------------------------------------------------------------------- |
| Linux packages   | `.rpm`, `.deb`, `.AppImage` and `.tar.gz`, built on Rocky Linux 9; each is installed and started as a check |
| Windows build    | The installer `simado-<version>-setup.exe` (Inno Setup)              |
| macOS build      | `simado-<version>-macos.zip`, not signed                             |

The first two have a tick "release": with it, what they made is added to the release
`v<version>` on GitHub (the version in `pubspec.yaml`), which is created with the text of
`windows/installer/release-notes.md` if it is not there yet. A push starts none of them.

The Linux packages are also made by hand: `linux/packaging/package.sh <version>
build/linux/x64/release/bundle <out>`. The icon files of all systems come from
`tool/icon/app_icon.svg` (`python3 tool/icon/make_icons.py`).

## Checks

```sh
flutter gen-l10n                # after a change of lib/l10n/*.arb
dart format --output=none --set-exit-if-changed lib test packages
flutter analyze
python3 tool/check_l10n.py      # no text of the window outside the translations
(cd packages/simado_text && dart test)
(cd packages/simado_pdf && dart test)
flutter test
```

To look at the screens without starting the app, this draws them into
`build/screen_renders/` (the window, the menu, the recent files, the settings, every theme):

```sh
flutter test test/visual/screens_render_test.dart --dart-define=RENDER_SCREENS=true
```

## The code

| Where                    | What is in it                                                    |
| ------------------------ | ---------------------------------------------------------------- |
| `packages/simado_text/`  | Pure Dart: a text file's line ends and byte order mark; counting words, line and column; Markdown cut into its blocks; the rules for formulas |
| `lib/main.dart`, `lib/app.dart` | Start, and the app with its theme and language            |
| `lib/editor/`            | The window: open documents, the bar (tabs, view switch, menu), commands, recent files, text field, preview (with formulas) and their scrolling together, status line |
| `packages/simado_pdf/`   | Pure Dart: a text as a PDF file, as it is written or as the formatted page of its Markdown |
| `lib/print/`             | Printing and PDF files: the dialog, the fonts, formulas as pictures, the print job |
| `lib/settings/`          | What the user chose, where it is kept, and the settings window   |
| `lib/theme/`             | The themes and the fonts                                         |
| `lib/widgets/`           | Widgets several topics use: the parts of a dialog with things to set |
| `lib/texts/`             | `context.l10n`, the way to the translated texts                  |
| `lib/l10n/`              | The texts (`app_en.arb`, `app_de.arb`) and the code made from them |

How the code is kept:

- Nothing twice. What two places need lives in one: the menu and the keys are made from
  the same list of commands (`lib/editor/commands.dart`).
- Screen files show things; what can be worked out without a screen is in a file of its
  own, and in `packages/` when it needs no Flutter at all. Each package has its own tests.
- App code is grouped by topic, not by kind. A widget that several topics use goes to
  `lib/widgets/`.
- Every text of the window comes from the translations; a new text is added to both
  `.arb` files.
