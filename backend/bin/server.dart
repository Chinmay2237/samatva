import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

import 'package:samatva_server/api.dart';
import 'package:samatva_server/auth.dart';
import 'package:samatva_server/db.dart';
import 'package:samatva_server/store.dart';

Future<void> main(List<String> args) async {
  final env = Platform.environment;
  var host = env['HOST'] ?? '0.0.0.0';
  var port = int.tryParse(env['PORT'] ?? '') ?? 8787;
  var dbPath = env['SAMATVA_DB'] ?? 'data/samatva.db';
  var webDir = env['SAMATVA_WEB'] ?? '../build/web';

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--port':
        if (i + 1 < args.length) port = int.parse(args[++i]);
      case '--host':
        if (i + 1 < args.length) host = args[++i];
      case '--db':
        if (i + 1 < args.length) dbPath = args[++i];
      case '--web':
        if (i + 1 < args.length) webDir = args[++i];
      case '--help':
        stdout.writeln(
          'Samatva API\n'
          '  --port 8787        port to listen on\n'
          '  --host 0.0.0.0     interface to bind\n'
          '  --db data/samatva.db\n'
          '  --web ../build/web  optional Flutter web build to serve\n',
        );
        return;
    }
  }

  final dbFile = File(dbPath);
  if (!dbFile.parent.existsSync()) {
    dbFile.parent.createSync(recursive: true);
  }

  final auth = AuthService(
    secret: env['SAMATVA_SECRET'] ?? 'samatva-dev-secret-change-me',
  );
  final database = SamatvaDatabase.open(dbPath, auth: auth);
  final store = Store(database, auth);
  final api = SamatvaApi(store, auth);

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(corsMiddleware())
      .addMiddleware(errorMiddleware())
      .addHandler(api.handler(webDir: webDir));

  final server = await shelf_io.serve(handler, host, port);
  server.autoCompress = true;

  stdout.writeln('Samatva API listening on http://$host:$port');
  stdout.writeln('Database: ${dbFile.absolute.path}');
  if (Directory(webDir).existsSync()) {
    stdout.writeln('Serving Flutter web build from ${Directory(webDir).absolute.path}');
  }

  ProcessSignal.sigint.watch().listen((_) async {
    stdout.writeln('\nShutting down...');
    await server.close(force: true);
    database.close();
    exit(0);
  });
}
