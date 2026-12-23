Simado 0.2.1 for Windows (64-bit) and Linux: a simple Markdown editor with the text and its formatted page side by side.

**Install on Windows:** download `simado-0.2.1-setup.exe` and run it. The installer is not signed, so Windows may warn about an unknown publisher: "More info" → "Run anyway". No administrator rights are needed. The licences of everything the app is built from are shown before installing and are installed as `Licenses.txt`.

**Install on Linux** (64-bit Intel/AMD, with GTK 3; built on Rocky Linux 9, so glibc 2.34 or newer): `simado-0.2.1-1.x86_64.rpm` for Rocky Linux, AlmaLinux, RHEL 9 or newer and Fedora (`sudo dnf install ./simado-*.rpm`); `simado_0.2.1_amd64.deb` for Debian 12, Ubuntu 22.04 or newer (`sudo apt install ./simado_*.deb`); `Simado-0.2.1-x86_64.AppImage` to make executable and start; `simado-0.2.1-linux-x64.tar.gz` to unpack and start.

**New in 0.2.1**

- A right click on a tab opens a menu: close this tab, all tabs, those to its right or to its left, or all that are saved. Closing several asks about each one with changes.

**New in 0.2.0**

- Printing and PDF files: "Print…" (Ctrl+P) opens the system's print dialog, "Export as PDF…" (Ctrl+Shift+P) writes a file. Both ask first what goes on paper: the text as it is written, or the formatted page. The pages can have the file's name and their number at the foot.
- Printed pages follow the settings for the text (kind of font, size, line and paragraph spacing). Formulas are put in as pictures; links can be clicked in the PDF file.

**New in 0.1.1**

- Settings for the text, on a page of their own: font (sans, serif, mono, or any installed font by its name), size and line spacing, for the editor and for the preview each on its own; for the preview also the room between paragraphs.
- Fixed: text and preview did not scroll together after a file was opened into the empty first tab, as at a start with a file.

**What it does**

- Text and preview side by side, or only one of them, with a switch in the bar. They scroll together: the heading, paragraph or table at the top of one is at the top of the other.
- Several files open at once, each in a tab, with a menu on the tab to close several at once. "Open recent" in the menu lists the last ten files; "Clear list" empties it.
- The preview knows headings, lists, task lists, tables, quotes, code, links and pictures that lie next to the file.
- Formulas in LaTeX: `$a^2 + b^2$` inside a line, `$$…$$` set off, and as a block of their own between two lines of `$$`. A formula with a mistake is shown as its source in red.
- Settings: light or dark, nine themes (Simado, Solarized, Gruvbox, Nord, Catppuccin, GitHub, Tokyo Night, One, Rosé Pine), English or German, and how the texts are set.
- Printing and export as PDF, of the text or of the formatted page.
- It asks before changes are lost, and keeps a file's Windows line ends and byte order mark as they were.

**Known limits**

- On paper, a font chosen by its name is replaced by one the program brings (DejaVu), and pictures of the web are not fetched.
- The window's title does not show the file's name; the status line at the bottom does.
- A footnote whose text is defined in another paragraph is not resolved in the preview.
