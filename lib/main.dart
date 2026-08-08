import 'package:flutter/widgets.dart';

import 'app.dart';
import 'app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  runApp(RudiApp(store: store));
}
