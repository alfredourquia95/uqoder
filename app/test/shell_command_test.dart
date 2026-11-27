import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/src/terminal/shell_command.dart';

void main() {
  test('construye comandos para intérpretes disponibles', () {
    expect(runCommandForFile('/tmp/inicio.sh'), "sh '/tmp/inicio.sh'");
    expect(runCommandForFile('/tmp/main.py'), "python3 '/tmp/main.py'");
    expect(runCommandForFile('/tmp/main.rs'), isNull);
  });

  test('cita espacios y comillas sin ejecutar expansión de shell', () {
    final command = runCommandForFile("/tmp/carpeta/it's.sh");
    expect(command, "sh '/tmp/carpeta/it'\\''s.sh'");
  });
}
