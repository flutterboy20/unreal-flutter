import 'package:flutter/foundation.dart';

/// Text broken into typewriter lines of a fixed number of columns.
@immutable
class Typeset {
  const Typeset._(this.text, this.columns, this.starts, this.ends);

  factory Typeset(String text, int columns) {
    final starts = <int>[], ends = <int>[];
    var start = 0, lastSpace = -1;
    void push(int end, int next) {
      starts.add(start);
      ends.add(end);
      start = next;
      lastSpace = -1;
    }

    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (c == '\n') {
        push(i, i + 1);
        continue;
      }
      if (i - start >= columns) {
        if (c == ' ') {
          push(i, i + 1);
          continue;
        }
        if (lastSpace >= 0) {
          push(lastSpace, lastSpace + 1);
        } else {
          push(i, i);
        }
      }
      if (c == ' ') lastSpace = i;
    }
    push(text.length, text.length);
    return Typeset._(text, columns, starts, ends);
  }

  final String text;
  final int columns;

  /// Per line: first index and one past the last index in [text].
  final List<int> starts;
  final List<int> ends;

  int get lines => starts.length;
  int get cursorRow => lines - 1;
  int get cursorColumn => text.length - starts.last;

  static int words(String text) =>
      text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
}
