import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Keeps only verified weights in the model path. iOS may evict these
/// re-downloadable files under storage pressure, but never backs them up.
class BonsaiDownload {
  static const _filename = 'Ternary-Bonsai-2-9B-Q2_0.gguf';
  static const _url =
      'https://huggingface.co/prism-ml/Ternary-Bonsai-2-9B-gguf/resolve/'
      '82265ccc78ddaac4700286a35e9badcc32376dd9/$_filename';

  BonsaiDownload()
    : this._(
        Uri.parse(_url),
        2556640128,
        '1f884aa56aacd2bbbb2e4b7abaead2b1102b74a9c75a23fc33dab916813a384d',
        Platform.isAndroid
            ? getApplicationSupportDirectory
            : getApplicationCacheDirectory,
      );

  BonsaiDownload._(this._uri, this._size, this._digest, this._directory);

  @visibleForTesting
  BonsaiDownload.forTesting(Uri uri, int size, String digest, Directory cache)
    : this._(uri, size, digest, () async => cache);

  final Uri _uri;
  final int _size;
  final String _digest;
  final Future<Directory> Function() _directory;
  Completer<void>? _cancel;
  Completer<void>? _finished;

  Future<File> file() async =>
      File(p.join((await _directory()).path, 'bonsai', _filename));

  Future<bool> isInstalled() async {
    final info = await (await file()).stat();
    return info.type == FileSystemEntityType.file && info.size == _size;
  }

  void cancelDownload() {
    final cancel = _cancel;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  Future<void> remove() async {
    cancelDownload();
    await _finished?.future;
    final model = await file();
    for (final entry in [model, File('${model.path}.part')]) {
      if (await entry.exists()) await entry.delete();
    }
  }

  Future<void> download({required void Function(double) onProgress}) async {
    if (_finished != null) throw StateError('Bonsai download in progress.');
    final cancel = _cancel = Completer<void>();
    final finished = _finished = Completer<void>();
    final client = http.Client();
    try {
      if (await isInstalled()) {
        onProgress(1);
        return;
      }
      final model = await file();
      await model.parent.create(recursive: true);
      final part = File('${model.path}.part');
      try {
        final request = http.AbortableRequest(
          'GET',
          _uri,
          abortTrigger: cancel.future,
        );
        const timeout = Duration(seconds: 60);
        final response = await client.send(request).timeout(timeout);
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException(
            'Bonsai download failed (HTTP ${response.statusCode}).',
          );
        }
        if (response.contentLength != null && response.contentLength != _size) {
          throw const FormatException('Incorrect Bonsai model size.');
        }

        final digest = StreamController<Digest>();
        final hash = sha256.startChunkedConversion(digest.sink);
        var bytes = 0;
        var lastPercent = -1;
        final chunks = response.stream.timeout(timeout).map((chunk) {
          bytes += chunk.length;
          if (bytes > _size) {
            throw const FormatException('Bonsai model too large.');
          }
          hash.add(chunk);
          final percent = bytes * 100 ~/ _size;
          if (percent != lastPercent && percent < 100) {
            onProgress(bytes / _size);
            lastPercent = percent;
          }
          return chunk;
        });
        // pipe applies disk backpressure and closes the sink on completion.
        await chunks.pipe(part.openWrite());
        hash.close();
        if (bytes != _size ||
            (await digest.stream.single).toString() != _digest) {
          throw const FormatException('Bonsai download failed verification.');
        }
        if (cancel.isCompleted) throw http.RequestAbortedException(_uri);
        await part.rename(model.path);
        onProgress(1);
      } finally {
        if (await part.exists()) await part.delete();
      }
    } finally {
      client.close();
      _cancel = null;
      _finished = null;
      finished.complete();
    }
  }
}
