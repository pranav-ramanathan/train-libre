import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:train_libre/features/ai_assistant/application/assistant_chat_service.dart';
import 'package:train_libre/features/ai_assistant/data/ai_overlay_live_chat_service.dart';
import 'package:train_libre/features/ai_assistant/data/assistant_image_attachment.dart';
import 'package:train_libre/features/ai_assistant/presentation/widgets/cloud_overlay/cloud_overlay_formatters.dart';
import 'package:train_libre/services/ai_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = AiService.instance;
  const provider = AiProvider.bonsai;
  const assistant = ConfiguredAssistantModelClient();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await service.setApiKey(AiProvider.openai, 'configured-cloud-provider');
    await service.setSelectedProvider(provider);
  });

  test('Bonsai has one fixed, text-only model on iOS and Android', () async {
    final meta = service.getProviderMetadata(provider);
    expect(meta.supportsVision, isFalse);
    expect(meta.supportsDynamicModelLoading, isFalse);
    expect(
      service.getSupportedProviders().contains(meta),
      Platform.isIOS || Platform.isAndroid,
    );
    await service.setSelectedModel(provider, 'another-model');
    expect(await service.getSelectedModel(provider), 'bonsai-2-9b');
    expect(await service.getActiveModelDisplayName(), 'Bonsai 2 9B');
    expect(await service.getApiKey(provider), isNull);
    expect(
      formatModelDisplayName(provider.name, meta.defaultModel),
      meta.displayName,
    );
  });

  test('assistant keeps Bonsai selected even with a saved cloud key', () async {
    final identity = await assistant.identity();
    expect(identity.configuration?.provider, provider);
    expect(identity.configuration?.apiKey, isEmpty);
    expect(identity.configuration?.model, 'bonsai-2-9b');
  });

  test(
    'assistant refuses images before dispatch at every entry point',
    () async {
      final identity = await assistant.identity();
      final unsupported = throwsA(isA<AiUnsupportedImageException>());
      await expectLater(assistant.identityForImages(), unsupported);
      await expectLater(assistant.validateImageSupport(identity), unsupported);
      var dispatched = false;
      await expectLater(
        AiOverlayLiveChatService.instance
            .streamChat(
              prompt: 'test',
              configuration: identity.configuration,
              images: const [
                AssistantImagePayload(mimeType: 'image/jpeg', base64: 'data'),
              ],
              onDispatch: () async {
                dispatched = true;
              },
            )
            .join(),
        unsupported,
      );
      expect(dispatched, isFalse);
    },
  );

  test(
    'meal photos fail before reading any files or using a network',
    () async {
      final images = [File('does-not-exist.jpg')];
      final unsupported = throwsA(isA<AiUnsupportedFeatureException>());
      await expectLater(
        service.analyzeDirectNutritionImages(images),
        unsupported,
      );
      await expectLater(service.analyzeImages(images), unsupported);
    },
  );
}
