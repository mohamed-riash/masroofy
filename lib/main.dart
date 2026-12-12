import 'package:flutter/widgets.dart';
import 'package:masroofy/app.dart';
import 'package:masroofy/bootstrap.dart';

Future<void> main() async {
  final prefs = await bootstrap();
  runApp(MasroofyApp(prefs: prefs));
}
