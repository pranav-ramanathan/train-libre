import 'package:llamadart/llamadart.dart';

/// One request owns the engine. Return its memory to iOS after generation.
Future<String> runBonsai({
  required String path,
  required String systemPrompt,
  required String prompt,
}) async {
  final engine = await LlamaEngine.load(
    LlamaModel(ModelSource.parse(path)),
    params: const ModelParams(contextSize: 8192),
  );
  try {
    final answer = await engine
        .create(
          [
            if (systemPrompt.trim().isNotEmpty)
              LlamaChatMessage.fromText(
                role: LlamaChatRole.system,
                text: systemPrompt,
              ),
            LlamaChatMessage.fromText(role: LlamaChatRole.user, text: prompt),
          ],
          enableThinking: false,
          params: const GenerationParams(maxTokens: 1024, temp: 0.2),
        )
        .text();
    if (answer.trim().isEmpty) throw StateError('Bonsai returned no text.');
    return answer.trim();
  } finally {
    await engine.dispose();
  }
}
