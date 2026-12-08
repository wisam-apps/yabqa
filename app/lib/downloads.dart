import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Recitations saved on the phone, so a downloaded sura plays without internet.
/// Files: <documents>/quran/<reciter folder>/<001>.mp3
Future<Directory> _dir(String server) async {
  final key = Uri.parse(server).pathSegments.where((s) => s.isNotEmpty).join('_');
  return Directory('${(await getApplicationDocumentsDirectory()).path}/quran/$key').create(recursive: true);
}

Future<File> suraFile(String server, int n) async => File('${(await _dir(server)).path}/${n.toString().padLeft(3, '0')}.mp3');

/// Sura numbers already downloaded for this reciter.
Future<Set<int>> downloaded(String server) async {
  final d = await _dir(server);
  return {
    for (final f in d.listSync().whereType<File>())
      if (f.path.endsWith('.mp3')) int.parse(f.uri.pathSegments.last.substring(0, 3)),
  };
}

/// Downloads to a .part file first, so a cut connection never leaves a broken sura behind.
Future<void> downloadSura(String url, String server, int n, void Function(double) progress) async {
  final out = await suraFile(server, n);
  final part = File('${out.path}.part');
  final client = HttpClient();
  try {
    final res = await (await client.getUrl(Uri.parse(url))).close();
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final sink = part.openWrite();
    var got = 0;
    await for (final chunk in res) {
      sink.add(chunk);
      got += chunk.length;
      if (res.contentLength > 0) progress(got / res.contentLength);
    }
    await sink.close();
    await part.rename(out.path);
  } catch (_) {
    if (await part.exists()) await part.delete();
    rethrow;
  } finally {
    client.close();
  }
}
