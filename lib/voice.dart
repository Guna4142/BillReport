/// Turns a spoken Tamil or English phrase into a measurement expression.
/// Strict on purpose: an unknown word gives null instead of a guess.
library;

const _tamilUnits = {
  'ஒன்று': 1,
  'ஒரு': 1,
  'இரண்டு': 2,
  'ரெண்டு': 2,
  'மூன்று': 3,
  'மூணு': 3,
  'நான்கு': 4,
  'நாலு': 4,
  'ஐந்து': 5,
  'அஞ்சு': 5,
  'ஆறு': 6,
  'ஏழு': 7,
  'எட்டு': 8,
  'ஒன்பது': 9,
  'பத்து': 10,
  'பதினொன்று': 11,
  'பன்னிரண்டு': 12,
  'பதிமூன்று': 13,
  'பதிநான்கு': 14,
  'பதினான்கு': 14,
  'பதினைந்து': 15,
  'பதினாறு': 16,
  'பதினேழு': 17,
  'பதினெட்டு': 18,
  'பத்தொன்பது': 19,
  'இருபது': 20,
  'முப்பது': 30,
  'நாற்பது': 40,
  'ஐம்பது': 50,
  'அறுபது': 60,
  'எழுபது': 70,
  'எண்பது': 80,
  'தொண்ணூறு': 90,
  'நூறு': 100,
};

const _tensStems = {
  'இருபத்த': 20,
  'முப்பத்த': 30,
  'நாற்பத்த': 40,
  'ஐம்பத்த': 50,
  'அறுபத்த': 60,
  'எழுபத்த': 70,
  'எண்பத்த': 80,
  'தொண்ணூற்ற': 90,
};

const _fusedEndings = [
  'ொன்று',
  'ிரண்டு',
  'ிமூன்று',
  'ிநான்கு',
  'ைந்து',
  'ாறு',
  'ேழு',
  'ெட்டு',
  'ொன்பது',
];

const _halves = {
  'ஒன்றரை': 1.5,
  'இரண்டரை': 2.5,
  'ரெண்டரை': 2.5,
  'மூன்றரை': 3.5,
  'மூணரை': 3.5,
  'நான்கரை': 4.5,
  'நாலரை': 4.5,
  'ஐந்தரை': 5.5,
  'அஞ்சரை': 5.5,
  'ஆறரை': 6.5,
  'ஏழரை': 7.5,
  'எட்டரை': 8.5,
  'ஒன்பதரை': 9.5,
  'பத்தரை': 10.5,
};

const _english = {
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
  'thirteen': 13,
  'fourteen': 14,
  'fifteen': 15,
  'sixteen': 16,
  'seventeen': 17,
  'eighteen': 18,
  'nineteen': 19,
  'twenty': 20,
  'thirty': 30,
  'forty': 40,
  'fifty': 50,
  'sixty': 60,
  'seventy': 70,
  'eighty': 80,
  'ninety': 90,
};

const _feetWords = {
  'அடி',
  'அடிகள்',
  'ஃபீட்',
  'ஃபீட்டு',
  'பீட்',
  'feet',
  'foot',
  'ft',
  "'",
};
const _inchWords = {
  'இஞ்சி',
  'இஞ்சு',
  'இஞ்ச்',
  'இன்சி',
  'இன்சு',
  'இன்ச்',
  'இன்ச்சு',
  'இஞ்சிகள்',
  'இன்சிகள்',
  'inch',
  'inches',
  "''",
  '"',
};
const _multiplyWords = {
  'குணிக்கல்',
  'குணக்கல்',
  'பெருக்கல்',
  'இன்டு',
  'பை',
  'into',
  'by',
  'x',
  '×',
  '*',
  'times',
  'multiply',
  'cross',
};

class _Number {
  const _Number(this.value, {this.isTens = false});
  final double value;
  final bool isTens;
}

_Number? _number(String word) {
  final digits = double.tryParse(word);
  if (digits != null) return _Number(digits);
  final half = _halves[word];
  if (half != null) return _Number(half);
  final ta = _tamilUnits[word];
  if (ta != null) return _Number(ta.toDouble(), isTens: ta >= 20 && ta < 100);
  final en = _english[word];
  if (en != null) return _Number(en.toDouble(), isTens: en >= 20);
  for (final entry in _tensStems.entries) {
    if (!word.startsWith(entry.key)) continue;
    final rest = word.substring(entry.key.length);
    if (rest == 'ி') return _Number(entry.value.toDouble(), isTens: true);
    final i = _fusedEndings.indexOf(rest);
    if (i >= 0) return _Number((entry.value + i + 1).toDouble());
  }
  return null;
}

String _text(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

String? speechToExpression(String transcript) {
  final spaced = transcript
      .toLowerCase()
      .replaceAll(RegExp('[,?]'), ' ')
      .replaceAll(RegExp(r'\.(?!\d)'), ' ')
      .replaceAllMapped(RegExp("''|\"|'|\\*|×"), (m) => ' ${m[0]} ')
      .replaceAllMapped(RegExp(r'(\d)(?=[^\d.\s])'), (m) => '${m[1]} ')
      .replaceAllMapped(RegExp(r'([^\d.\s])(?=\d)'), (m) => '${m[1]} ');
  final words = spaced.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);

  final factors = <String>[];
  var current = '';
  double? pending;
  var pendingIsTens = false;
  var hasFeet = false;
  var hasInches = false;

  bool flushFactor() {
    if (pending != null) {
      if (hasInches) return false;
      // "5 feet 6" means five feet six inches.
      current += hasFeet ? "${_text(pending!)}''" : _text(pending!);
      pending = null;
    }
    if (current.isEmpty) return false;
    factors.add(current);
    current = '';
    hasFeet = false;
    hasInches = false;
    return true;
  }

  for (final word in words) {
    final n = _number(word);
    if (n != null) {
      if (pending == null) {
        pending = n.value;
        pendingIsTens = n.isTens;
      } else if (pendingIsTens && n.value < 10) {
        pending = pending! + n.value;
        pendingIsTens = false;
      } else {
        return null;
      }
    } else if (word == 'அரை' || word == 'half') {
      pending = (pending ?? 0) + 0.5;
    } else if (_feetWords.contains(word)) {
      if (pending == null || hasFeet || hasInches) return null;
      current += "${_text(pending!)}'";
      pending = null;
      hasFeet = true;
    } else if (_inchWords.contains(word)) {
      if (pending == null || hasInches) return null;
      current += "${_text(pending!)}''";
      pending = null;
      hasInches = true;
    } else if (_multiplyWords.contains(word)) {
      if (!flushFactor()) return null;
    } else {
      return null;
    }
  }
  if (!flushFactor()) return null;
  return factors.join('*');
}
