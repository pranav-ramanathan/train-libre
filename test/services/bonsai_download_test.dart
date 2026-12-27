import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:train_libre/services/bonsai_download.dart';

void main() {
  final tinyModel = 'GGUF test'.codeUnits;
  late HttpServer server;
  late Directory cache;
  late BonsaiDownload downloader;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('bonsai-test-');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    downloader = BonsaiDownload.forTesting(
      Uri.parse('http://127.0.0.1:${server.port}/model'),
      tinyModel.length,
      sha256.convert(tinyModel).toString(),
      cache,
    );
  });

  tearDown(() async {
    await server.close(force: true);
    await cache.delete(recursive: true);
  });

  test('publishes only a complete verified model and removes it', () async {
    final finish = Completer<void>();
    final first = Completer<void>();
    server.listen((request) async {
      final response = request.response
        ..bufferOutput = false
        ..contentLength = tinyModel.length
        ..add(tinyModel.sublist(0, 4));
      await response.flush();
      await finish.future;
      response.add(tinyModel.sublist(4));
      await response.close();
    });
    final progress = <double>[];
    final task = downloader.download(
      onProgress: (fraction) {
        progress.add(fraction);
        if (!first.isCompleted) first.complete();
      },
    );
    await first.future.timeout(const Duration(seconds: 5));
    expect(await downloader.isInstalled(), isFalse);
    expect(await (await downloader.file()).exists(), isFalse);
    finish.complete();
    await task;
    expect(progress, [4 / tinyModel.length, 1.0]);
    expect(await downloader.isInstalled(), isTrue);
    expect(await (await downloader.file()).readAsBytes(), tinyModel);
    await downloader.remove();
    expect(await downloader.isInstalled(), isFalse);
  });

  for (final body in ['GGUF fake', 'short', 'way too large']) {
    test('rejects invalid data ($body) and cleans up', () async {
      server.listen((request) {
        request.response
          ..write(body)
          ..close();
      });
      await expectLater(
        downloader.download(onProgress: (_) {}),
        throwsFormatException,
      );
      expect(await (await downloader.file()).parent.list().toList(), isEmpty);
    });
  }

  test('cancel interrupts a blocked response and allows a retry', () async {
    final streaming = Completer<void>();
    server.listen((request) async {
      if (!streaming.isCompleted) {
        request.response
          ..bufferOutput = false
          ..contentLength = tinyModel.length
          ..add(tinyModel.sublist(0, 4));
        await request.response.flush();
      } else {
        request.response.add(tinyModel);
        await request.response.close();
      }
    });
    final result = expectLater(
      downloader.download(onProgress: (_) => streaming.complete()),
      throwsA(isA<http.RequestAbortedException>()),
    );
    await streaming.future.timeout(const Duration(seconds: 5));
    downloader.cancelDownload();
    await result.timeout(const Duration(seconds: 5));
    expect(await (await downloader.file()).parent.list().toList(), isEmpty);
    await downloader.download(onProgress: (_) {});
    expect(await downloader.isInstalled(), isTrue);
  });
}
