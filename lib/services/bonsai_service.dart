import 'bonsai_download.dart';
import 'bonsai_inference.dart';

class BonsaiService {
  BonsaiService._();
  static final instance = BonsaiService._();
  final _model = BonsaiDownload();
  bool _busy = false;

  Future<bool> isInstalled() => _model.isInstalled();
  void cancelDownload() => _model.cancelDownload();

  Future<T> _exclusive<T>(Future<T> Function() operation) async {
    if (_busy) throw StateError('Bonsai is busy. Try again shortly.');
    _busy = true;
    try {
      return await operation();
    } finally {
      _busy = false;
    }
  }

  Future<void> download({required void Function(double) onProgress}) =>
      _exclusive(() => _model.download(onProgress: onProgress));

  Future<void> remove() => _exclusive(_model.remove);

  Future<String> generate({
    required String systemPrompt,
    required String prompt,
  }) => _exclusive(() async {
    if (!await isInstalled()) {
      throw StateError('Download Bonsai 2 9B in AI Features first.');
    }
    return runBonsai(
      path: (await _model.file()).path,
      systemPrompt: systemPrompt,
      prompt: prompt,
    );
  });
}
