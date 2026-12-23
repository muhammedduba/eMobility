import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:emob_core/emob_core.dart';
import 'package:emob_server/emob_server.dart';

Future<void> main(List<String> argv) async {
  final parser = ArgParser()
    ..addOption('host', defaultsTo: '0.0.0.0')
    ..addOption('port', abbr: 'p', defaultsTo: Platform.environment['PORT'] ?? '8080')
    ..addOption('data', defaultsTo: 'data/emob.json', help: 'Where state is saved')
    ..addOption('public-url',
        help: 'Base URL written into scooter QR codes', defaultsTo: '')
    ..addFlag('fresh', negatable: false, help: 'Ignore saved state and reseed')
    ..addFlag('quiet', negatable: false)
    ..addFlag('help', abbr: 'h', negatable: false);
  final args = parser.parse(argv);
  if (args['help'] as bool) {
    stdout.writeln(parser.usage);
    return;
  }
  final port = int.parse(args['port'] as String);
  final file = File(args['data'] as String);
  Map<String, dynamic>? snapshot;
  if (!(args['fresh'] as bool) && file.existsSync()) {
    try {
      snapshot = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    } catch (e) {
      stderr.writeln('Could not read ${file.path} ($e), starting fresh');
    }
  }
  final publicUrl = (args['public-url'] as String).isEmpty
      ? 'http://localhost:$port'
      : args['public-url'] as String;
  final backend = EmobBackend.create(snapshot: snapshot, publicBaseUrl: publicUrl);
  final server = EmobServer(backend, dataFile: file, log: !(args['quiet'] as bool));
  final http = await server.serve(host: args['host'] as String, port: port);
  stdout.writeln('Hexabitz eMobility mock server on http://${http.address.host}:${http.port}');
  stdout.writeln('${backend.store.scooters.length} simulated scooters, '
      '${backend.store.rides.length} rides. Demo logins: admin / Admin@2026, '
      'ops / Ops@2026, rider / Rider@2026');
  for (final sig in [ProcessSignal.sigint, if (!Platform.isWindows) ProcessSignal.sigterm]) {
    sig.watch().listen((_) async {
      stdout.writeln('Saving and shutting down...');
      await server.close();
      exit(0);
    });
  }
}
