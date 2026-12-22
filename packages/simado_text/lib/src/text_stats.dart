/// Anything between spaces that has a letter or a digit in it.
final _word = RegExp(r'\S*[\p{L}\p{N}]\S*', unicode: true);

/// The number of words in [text]. Marks that stand alone ("#", "-", "|")
/// are not words.
int countWords(String text) => _word.allMatches(text).length;

/// Where the character at [offset] of [text] is: line and column, both
/// counted from 1. An offset outside the text counts as its nearest end.
({int line, int column}) lineAndColumn(String text, int offset) {
  final end = offset.clamp(0, text.length);
  var line = 1;
  var lineStart = 0;
  for (
    var at = text.indexOf('\n');
    at >= 0 && at < end;
    at = text.indexOf('\n', at + 1)
  ) {
    line++;
    lineStart = at + 1;
  }
  return (line: line, column: end - lineStart + 1);
}

/// Where each line of [text] starts: the offset of its first character,
/// for the lines in order. A text always has one line.
List<int> lineStarts(String text) {
  final starts = [0];
  for (var at = text.indexOf('\n'); at >= 0; at = text.indexOf('\n', at + 1)) {
    starts.add(at + 1);
  }
  return starts;
}
