import 'package:flutter/material.dart';

import 'theme/uqoder_theme.dart';
import 'widgets/workbench_page.dart';

final class UqoderApp extends StatelessWidget {
  const UqoderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'uqoder',
      debugShowCheckedModeBanner: false,
      theme: UqoderTheme.dark,
      home: const WorkbenchPage(),
    );
  }
}
