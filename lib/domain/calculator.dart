/// Tiny calculator for the amount keypad: numbers joined by + − × ÷,
/// evaluated with normal precedence. Returns null for incomplete input.
abstract final class Calculator {
  static const String plus = '+';
  static const String minus = '−';
  static const String times = '×';
  static const String divide = '÷';
  static const Set<String> operators = {plus, minus, times, divide};

  static bool hasOperator(String expr) =>
      expr.split('').any(operators.contains);

  static double? evaluate(String expr) {
    if (expr.isEmpty) return null;
    final numbers = <double>[];
    final ops = <String>[];
    final buffer = StringBuffer();
    for (final ch in expr.split('')) {
      if (operators.contains(ch)) {
        final n = double.tryParse(buffer.toString());
        if (n == null) return null;
        numbers.add(n);
        ops.add(ch);
        buffer.clear();
      } else {
        buffer.write(ch);
      }
    }
    if (buffer.isEmpty) {
      // Trailing operator: evaluate what we have so far.
      if (ops.isNotEmpty) ops.removeLast();
    } else {
      final n = double.tryParse(buffer.toString());
      if (n == null) return null;
      numbers.add(n);
    }
    if (numbers.isEmpty) return null;

    // × and ÷ first.
    final n2 = <double>[numbers.first];
    final o2 = <String>[];
    for (var i = 0; i < ops.length; i++) {
      final op = ops[i];
      final rhs = numbers[i + 1];
      if (op == times) {
        n2.last = n2.last * rhs;
      } else if (op == divide) {
        if (rhs == 0) return null;
        n2.last = n2.last / rhs;
      } else {
        o2.add(op);
        n2.add(rhs);
      }
    }
    var result = n2.first;
    for (var i = 0; i < o2.length; i++) {
      result = o2[i] == plus ? result + n2[i + 1] : result - n2[i + 1];
    }
    // Round away floating point noise (0.1 + 0.2).
    return (result * 100).roundToDouble() / 100;
  }

  /// Appends a keypad key to [expr], keeping the expression valid.
  static String press(String expr, String key) {
    if (key == '⌫') {
      return expr.isEmpty ? expr : expr.substring(0, expr.length - 1);
    }
    final last = expr.isEmpty ? '' : expr[expr.length - 1];
    if (operators.contains(key)) {
      if (expr.isEmpty) return expr;
      if (operators.contains(last)) {
        return expr.substring(0, expr.length - 1) + key;
      }
      if (last == '.') return expr;
      return expr + key;
    }
    final segment = expr.split(RegExp('[${operators.join()}]')).last;
    if (key == '.') {
      if (segment.contains('.')) return expr;
      return expr + (segment.isEmpty ? '0.' : '.');
    }
    // Digits.
    if (segment == '0') {
      return expr.substring(0, expr.length - 1) + key;
    }
    final dot = segment.indexOf('.');
    if (dot >= 0 && segment.length - dot > 2) return expr; // 2 decimals max
    if (segment.replaceAll('.', '').length >= 10) return expr;
    return expr + key;
  }
}
