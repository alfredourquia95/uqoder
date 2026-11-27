import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'src/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final root = await _resolveWorkspace();
  runApp(UqoderApp(workspaceRoot: root));
}

Future<String> _resolveWorkspace() async {
  final configured = Platform.environment['UQODER_WORKSPACE'];
  final directory = configured != null && configured.trim().isNotEmpty
      ? Directory(configured)
      : Platform.isAndroid
      ? Directory(
          p.join((await getApplicationDocumentsDirectory()).path, 'workspace'),
        )
      : Directory.current;
  await directory.create(recursive: true);
  return directory.absolute.path;
}
