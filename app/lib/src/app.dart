import 'package:material_ui/material_ui.dart';

import 'terminal/native_session.dart';
import 'ui/home_page.dart';
import 'ui/uqoder_theme.dart';
import 'workspace/workspace_repository.dart';

final class UqoderApp extends StatelessWidget {
  const UqoderApp({
    required this.workspaceRoot,
    this.repository = const WorkspaceRepository(),
    this.sessionFactory = NativeTerminalSession.open,
    super.key,
  });

  final String workspaceRoot;
  final WorkspaceRepository repository;
  final TerminalSessionFactory sessionFactory;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'uqoder',
      debugShowCheckedModeBanner: false,
      theme: UqoderTheme.dark,
      home: HomePage(
        workspaceRoot: workspaceRoot,
        repository: repository,
        sessionFactory: sessionFactory,
      ),
    );
  }
}
