/// Digit conversion between Latin (0-9) and Persian (۰-۹) numerals.
abstract final class Digits {
  static const _latin = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  static const _persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  static const _arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  /// Converts every Latin digit in [input] to a Persian digit.
  static String toPersian(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      final index = _latin.indexOf(ch);
      buffer.write(index >= 0 ? _persian[index] : ch);
    }
    return buffer.toString();
  }

  /// Converts Persian and Arabic-Indic digits in [input] to Latin digits.
  static String toLatin(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      var index = _persian.indexOf(ch);
      if (index < 0) index = _arabic.indexOf(ch);
      buffer.write(index >= 0 ? _latin[index] : ch);
    }
    return buffer.toString();
  }

  /// Localizes digits for display: Persian numerals when [persian] is true.
  static String localize(String input, {required bool persian}) =>
      persian ? toPersian(input) : toLatin(input);
}
