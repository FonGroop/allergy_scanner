import 'parse_ingredient_text.dart';

const labelFragmentSeparator = '\n---\n';

final _fragmentBoundary = RegExp(r'^[ \t]*---[ \t]*\r?$', multiLine: true);
final _word = RegExp(r'^[\p{L}\p{M}\p{N}]+$', unicode: true);
final _token = RegExp(r'[\p{L}\p{M}\p{N}]+|\S', unicode: true);

/// Joins photos from either direction while preserving the reviewed wording.
String mergeLabelText(String reviewed, String recognized) {
  var incoming = recognized.trim();
  if (incoming.isEmpty) return reviewed;

  final fragments = reviewed
      .split(_fragmentBoundary)
      .map((fragment) => fragment.trim())
      .where((fragment) => fragment.isNotEmpty)
      .toList();
  var insertAt = fragments.length;
  for (var index = 0; index < fragments.length;) {
    final joined = _join(fragments[index], incoming);
    if (joined == null) {
      index++;
    } else {
      incoming = joined;
      fragments.removeAt(index);
      if (index < insertAt) insertAt = index;
      // A photo can bridge two previously disconnected fragments.
      index = 0;
    }
  }
  fragments.insert(insertAt, incoming);
  return fragments.join(labelFragmentSeparator);
}

String? _join(String reviewed, String incoming) {
  final first = _Fragment(reviewed);
  final second = _Fragment(incoming);
  if (_containedAt(first, second) != null) return reviewed;
  final contained = _containedAt(second, first);
  if (contained != null) {
    final start = second.tokens[contained].start;
    final end = second.tokens[contained + first.tokens.length - 1].end;
    return incoming.replaceRange(start, end, reviewed);
  }

  final forward = _overlap(first, second);
  final backward = _overlap(second, first);
  if (forward > backward) {
    return _stitch(first, second, forward, keepLeft: true);
  }
  if (backward > forward) {
    return _stitch(second, first, backward, keepLeft: false);
  }
  if (forward > 0) return null;

  // Two views of a curved label can share the end of each printed line
  // even when the OCR outputs have no overlap as a whole.
  final rows = reviewed.split('\n').map((line) => line.trim()).toList();
  final newRows = incoming.split('\n').map((line) => line.trim()).toList();
  if (rows.length < 2 || newRows.length < 2) return null;
  final left = rows.map(_Fragment.new).toList();
  final right = newRows.map(_Fragment.new).toList();
  if (left.length * right.length <= 8000) {
    final fromLeft = _alignRows(left, right, side: _Side.right);
    final fromRight = _alignRows(left, right, side: _Side.left);
    if (fromLeft == null || fromRight == null || fromLeft == fromRight) {
      final joined = fromLeft ?? fromRight;
      if (joined != null) return joined;
    }
  }
  return _alignRows(left, right);
}

int? _containedAt(_Fragment outer, _Fragment inner) {
  final size = inner.tokens.length;
  if (size == outer.tokens.length && _matches(outer, 0, inner, 0, size)) {
    return 0;
  }
  if (!_substantial(inner, 0, size)) return null;
  for (var start = 0; start + size <= outer.tokens.length; start++) {
    final end = start + size;
    // A crop such as "milk powder" does not duplicate "coconut milk powder".
    if (!_insidePhrase(outer, start) &&
        !_insidePhrase(outer, end) &&
        _matches(outer, start, inner, 0, size)) {
      return start;
    }
  }
  return null;
}

int _overlap(_Fragment left, _Fragment right, {bool alignedRows = false}) {
  final longest = left.tokens.length < right.tokens.length
      ? left.tokens.length
      : right.tokens.length;
  for (var size = longest; size > 0; size--) {
    final start = left.tokens.length - size;
    if (!_matches(left, start, right, 0, size) ||
        !_substantial(right, 0, size)) {
      continue;
    }
    if (alignedRows ||
        (!_insidePhrase(left, start) && !_insidePhrase(right, size))) {
      return size;
    }
  }
  return 0;
}

bool _insidePhrase(_Fragment fragment, int index) =>
    index > 0 &&
    index < fragment.values.length &&
    _word.hasMatch(fragment.values[index - 1]) &&
    _word.hasMatch(fragment.values[index]);

bool _matches(_Fragment left, int a, _Fragment right, int b, int size) {
  for (var index = 0; index < size; index++) {
    if (left.values[a + index] != right.values[b + index]) return false;
  }
  return true;
}

bool _substantial(_Fragment fragment, int start, int size) {
  var words = 0;
  var letters = 0;
  var separator = false;
  for (var index = start; index < start + size; index++) {
    final token = fragment.values[index];
    if (_word.hasMatch(token)) {
      words++;
      letters += token.length;
    } else if (token == ',' || token == ';') {
      separator = true;
    }
  }
  return words >= 2 || words == 1 && letters >= 4 && separator;
}

String _stitch(
  _Fragment left,
  _Fragment right,
  int size, {
  required bool keepLeft,
}) => keepLeft
    ? left.text + right.text.substring(right.tokens[size - 1].end)
    : left.text.substring(0, left.tokens[left.tokens.length - size].start) +
          right.text;

String? _stitchRow(_Fragment left, _Fragment right, {required bool keepLeft}) {
  final overlap = _overlap(left, right, alignedRows: true);
  if (overlap > 0) return _stitch(left, right, overlap, keepLeft: keepLeft);
  // An edge can cut through one word. Discard a clipped prefix or suffix
  // only when the other photo contains the full word and the interior matches.
  for (var head = 0; head <= 1; head++) {
    for (var tail = 0; tail <= 1; tail++) {
      if (head == 0 && tail == 0) continue;
      final leftEnd = left.values.length - tail;
      final rightCount = right.values.length - head;
      final longest = leftEnd < rightCount ? leftEnd : rightCount;
      for (var size = longest; size >= 3; size--) {
        final a = leftEnd - size;
        final b = head + size;
        if (head == 1 &&
            (a == 0 ||
                !_clipped(
                  right.values.first,
                  left.values[a - 1],
                  atStart: true,
                ))) {
          continue;
        }
        if (tail == 1 &&
            (b == right.values.length ||
                !_clipped(left.values.last, right.values[b], atStart: false))) {
          continue;
        }
        if (!_matches(left, a, right, head, size) ||
            right.values
                    .getRange(head, b)
                    .where(_word.hasMatch)
                    .take(3)
                    .length <
                3) {
          continue;
        }
        return keepLeft
            ? left.text.substring(0, left.tokens[leftEnd - 1].end) +
                  right.text.substring(right.tokens[b - 1].end)
            : left.text.substring(0, left.tokens[a].start) +
                  right.text.substring(right.tokens[head].start);
      }
    }
  }
  return null;
}

bool _clipped(String part, String whole, {required bool atStart}) =>
    part.length >= 2 &&
    part.length < whole.length &&
    _word.hasMatch(part) &&
    _word.hasMatch(whole) &&
    (atStart ? whole.endsWith(part) : whole.startsWith(part));

enum _Side { left, right }

String? _alignRows(List<_Fragment> left, List<_Fragment> right, {_Side? side}) {
  // Keep the alignment bounded even when the review contains pasted text.
  if (left.length * right.length > 100000) return null;
  final leftKeys = left.map((line) => line.values.join(' ')).toList();
  final rightKeys = right.map((line) => line.values.join(' ')).toList();
  // Align matching rows in order even when OCR skipped a line. Prefer exact
  // rows over equally long alignments that depend on joining partial rows.
  final matches = List.generate(left.length, (i) {
    return List.generate(right.length, (j) {
      if (leftKeys[i] == rightKeys[j]) return left[i].text;
      return switch (side) {
        _Side.right => _stitchRow(left[i], right[j], keepLeft: true),
        _Side.left => _stitchRow(right[j], left[i], keepLeft: false),
        null => null,
      };
    });
  });
  final weight = left.length + right.length;
  final lengths = List.generate(
    left.length + 1,
    (_) => List.filled(right.length + 1, 0),
  );
  for (var i = left.length - 1; i >= 0; i--) {
    for (var j = right.length - 1; j >= 0; j--) {
      final skipLeft = lengths[i + 1][j];
      final skipRight = lengths[i][j + 1];
      final skip = skipLeft >= skipRight ? skipLeft : skipRight;
      final paired =
          lengths[i + 1][j + 1] +
          weight +
          (leftKeys[i] == rightKeys[j] ? 1 : 0);
      lengths[i][j] = matches[i][j] != null && paired >= skip ? paired : skip;
    }
  }
  final common = lengths[0][0] ~/ weight;
  if (common < 2 || (common * 2 < left.length && common * 2 < right.length)) {
    return null;
  }

  var anchors = 0;
  var stitched = 0;
  var i = 0;
  var j = 0;
  var leftStart = 0;
  var rightStart = 0;
  final merged = <String>[];

  bool addGap() {
    final before = left.getRange(leftStart, i).map((line) => line.text);
    final after = right.getRange(rightStart, j).map((line) => line.text);
    // Conflicting section headings leave the order of the warnings unclear.
    if (before.isNotEmpty &&
        after.isNotEmpty &&
        (ParseIngredientText.containsSectionMarker(before.join('\n')) ||
            ParseIngredientText.containsSectionMarker(after.join('\n')))) {
      return false;
    }
    merged.addAll(before);
    merged.addAll(after);
    return true;
  }

  while (i < left.length && j < right.length) {
    final paired = matches[i][j];
    final exact = leftKeys[i] == rightKeys[j];
    if (paired != null &&
        lengths[i][j] == lengths[i + 1][j + 1] + weight + (exact ? 1 : 0)) {
      if (!addGap()) return null;
      if (exact) {
        if (left[i].values.where(_word.hasMatch).take(3).length == 3) anchors++;
      } else {
        stitched++;
      }
      merged.add(paired);
      leftStart = ++i;
      rightStart = ++j;
    } else if (lengths[i + 1][j] >= lengths[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  i = left.length;
  j = right.length;
  final sufficient = side == null ? anchors >= 2 : stitched >= 2;
  return sufficient && addGap() ? merged.join('\n') : null;
}

class _Fragment {
  _Fragment(this.text) : tokens = _token.allMatches(text).toList() {
    values = tokens.map((token) => token[0]!.toLowerCase()).toList();
  }

  final String text;
  final List<RegExpMatch> tokens;
  late final List<String> values;
}
