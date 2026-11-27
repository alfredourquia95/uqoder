abstract interface class TerminalSession {
  Stream<List<int>> get output;
  String get description;
  bool get isAlive;

  void write(List<int> bytes);
  void resize(int columns, int rows);
  Future<void> close();
}

typedef TerminalSessionFactory = TerminalSession Function({
  required String cwd,
  String? command,
  int columns,
  int rows,
});
