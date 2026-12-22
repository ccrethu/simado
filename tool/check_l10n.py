#!/usr/bin/env python3
"""Rejects hard-coded user-facing strings in the app's widgets.

Every UI text must go through AppLocalizations (see MASTERPLAN, section 3).
Flags string literals passed to common text-taking widgets and properties.
A literal with no words of its own (punctuation, numbers, symbols and
interpolated values, e.g. '• $title' or '$label – $warning') passes: there
is nothing to translate. Add `// l10n-ignore: <why>` at the end of a line
for a deliberate exception.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / 'lib'
PATTERNS = [
    r"\bText\(\s*['\"]",
    r"\b(?:labelText|hintText|helperText|tooltip|title|semanticLabel|message|label)\s*:\s*['\"]",
    r"\bTextSpan\(\s*text\s*:\s*['\"]",
]
regex = re.compile('|'.join(PATTERNS))
# Interpolations: ${...} (one level of nested braces) and $name.
INTERPOLATION = re.compile(r"\$\{(?:[^{}]|\{[^{}]*\})*\}|\$[A-Za-z_]\w*")


def literal_at(line, quote_at):
    """The string literal opening at line[quote_at]; None if it does not
    close on this line (the match was inside another string)."""
    quote = line[quote_at]
    i = quote_at + 1
    while i < len(line):
        if line[i] == '\\':
            i += 2
            continue
        if line[i] == quote:
            return line[quote_at + 1:i]
        i += 1
    return None


def has_words(text):
    return re.search(r"[^\W\d_]", INTERPOLATION.sub('', text)) is not None

problems = []
for path in sorted(ROOT.rglob('*.dart')):
    if path.parent.name == 'l10n':
        continue
    for no, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
        if 'l10n-ignore' in line or line.lstrip().startswith('//'):
            continue
        flagged = False
        for match in regex.finditer(line):
            text = literal_at(line, match.end() - 1)
            if text is not None and has_words(text):
                flagged = True
        if flagged:
            problems.append(f'{path.relative_to(ROOT.parent)}:{no}: {line.strip()}')

if problems:
    print('Hard-coded UI strings (use AppLocalizations):')
    print('\n'.join(problems))
    sys.exit(1)
print('l10n check: no hard-coded UI strings.')
