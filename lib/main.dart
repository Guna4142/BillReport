import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home.dart';
import 'storage.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final store = await Store.open();
  runApp(BillReportApp(store: store));
}

class BillReportApp extends StatelessWidget {
  const BillReportApp({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bill Report',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      // Very large system fonts would push the keypad off the screen.
      builder: (context, child) =>
          MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: child!),
      home: HomeScreen(store: store),
    );
  }
}
