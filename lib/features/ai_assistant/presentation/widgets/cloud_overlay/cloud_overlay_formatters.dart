/// Formats a provider and model id into a clean display label.
String? formatModelDisplayName(String? providerId, String? modelId) {
  if (providerId == 'bonsai' || modelId == 'bonsai-2-9b') {
    return 'Bonsai 2 9B';
  }
  if (providerId == 'appleFoundation' || modelId == 'apple-foundation-system') {
    return 'Apple Intelligence';
  }
  if (modelId != null && modelId.trim().isNotEmpty) {
    return modelId.trim();
  }
  return null;
}
