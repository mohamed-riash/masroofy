/// Version of this build. Must match `version:` in pubspec.yaml
/// (test/app_version_test.dart checks it).
const String kAppVersion = '2.2.0';

/// Compares dotted versions such as `2.1.10` and `2.2`: negative when [a] is
/// older than [b], zero when equal, positive when newer. Missing or
/// non-numeric parts count as 0, and anything after `+` or `-` is ignored.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .trim()
      .split(RegExp(r'[+-]'))
      .first
      .split('.')
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final x = parts(a);
  final y = parts(b);
  final n = x.length > y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}
