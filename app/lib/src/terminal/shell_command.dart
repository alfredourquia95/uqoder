import 'package:path/path.dart' as p;

String? runCommandForFile(String path) {
  final quoted = shellQuote(path);
  return switch (p.extension(path).toLowerCase()) {
    '.sh' || '.bash' => 'sh $quoted',
    '.py' => 'python3 $quoted',
    '.js' || '.mjs' => 'node $quoted',
    '.dart' => 'dart run $quoted',
    '.rb' => 'ruby $quoted',
    '.pl' => 'perl $quoted',
    _ => null,
  };
}

String shellQuote(String value) => "'${value.replaceAll("'", "'\\''")}'";
