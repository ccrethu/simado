import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'document.dart';

/// The documents that are open, one of them the one being worked on.
/// There is always at least one: closing the last leaves an empty one.
///
/// Listeners hear of every change: of the list, of the active document
/// and of each document's own state (saved, changed, renamed).
class OpenDocuments extends ChangeNotifier {
  OpenDocuments() {
    _add(Document());
  }

  final _documents = <Document>[];
  var _activeIndex = 0;

  List<Document> get all => List.unmodifiable(_documents);

  Document get active => _documents[_activeIndex];

  int get activeIndex => _activeIndex;

  /// The documents with changes that are not saved.
  List<Document> get modified =>
      _documents.where((document) => document.modified).toList();

  /// The documents before [document] in the row of tabs.
  List<Document> leftOf(Document document) =>
      _documents.sublist(0, max(0, _documents.indexOf(document)));

  /// The documents after [document] in the row of tabs.
  List<Document> rightOf(Document document) =>
      _documents.sublist(_documents.indexOf(document) + 1);

  /// The documents without changes: nothing is lost when they close.
  List<Document> get saved =>
      _documents.where((document) => !document.modified).toList();

  void activate(Document document) {
    final index = _documents.indexOf(document);
    if (index < 0 || index == _activeIndex) return;
    _activeIndex = index;
    notifyListeners();
  }

  /// Makes the document [steps] further on the active one, going round at
  /// the ends (1: the next, -1: the one before).
  void activateBy(int steps) {
    activate(_documents[(_activeIndex + steps) % _documents.length]);
  }

  /// Opens a new, empty document.
  Document addNew() {
    final document = Document();
    _add(document);
    _activeIndex = _documents.length - 1;
    notifyListeners();
    return document;
  }

  /// The open document of the file at [path], if there is one.
  Document? find(String path) {
    final wanted = p.canonicalize(path);
    for (final document in _documents) {
      final own = document.path;
      if (own != null && p.canonicalize(own) == wanted) return document;
    }
    return null;
  }

  /// Opens the file at [path] and makes it the active document. A file
  /// that is open already is only shown; an empty document that nothing
  /// was done with gives its place to the file. Throws what
  /// [Document.load] throws; the open documents then stay as they were.
  Future<Document> open(String path) async {
    final existing = find(path);
    if (existing != null) {
      activate(existing);
      return existing;
    }
    final document = Document();
    try {
      await document.load(path);
    } on Object {
      document.dispose();
      rethrow;
    }
    final blank = _documents.indexWhere((other) => other.isBlank);
    if (blank >= 0) {
      _remove(_documents[blank]);
      _add(document, at: blank);
      _activeIndex = blank;
    } else {
      _add(document);
      _activeIndex = _documents.length - 1;
    }
    notifyListeners();
    return document;
  }

  /// Closes [document] without asking; its changes are lost.
  void close(Document document) {
    final index = _documents.indexOf(document);
    if (index < 0) return;
    _remove(document);
    if (_documents.isEmpty) _add(Document());
    if (index < _activeIndex || _activeIndex >= _documents.length) {
      _activeIndex--;
    }
    notifyListeners();
  }

  void _add(Document document, {int? at}) {
    _documents.insert(at ?? _documents.length, document);
    document.addListener(notifyListeners);
  }

  void _remove(Document document) {
    _documents.remove(document);
    document
      ..removeListener(notifyListeners)
      ..dispose();
  }

  @override
  void dispose() {
    for (final document in _documents) {
      document.dispose();
    }
    super.dispose();
  }
}
