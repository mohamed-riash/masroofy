import 'package:flutter/widgets.dart';
import 'package:personal_expense_tracker/app.dart';
import 'package:personal_expense_tracker/bootstrap.dart';

Future<void> main() async {
  final prefs = await bootstrap();
  runApp(MasroofyApp(prefs: prefs));
}
