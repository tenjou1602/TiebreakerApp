/// Google AI (Gemini) API key for this app.
///
/// This key was shared in chat — restrict it in [Google AI Studio](https://aistudio.google.com/apikey)
/// (app/package restrictions) and rotate it if it was exposed publicly.
class GeminiConfig {
  static const String apiKey = 'AIzaSyDzG3Il_SIfRAIPRfsvTUMbxqObrbcRhkI';

  /// Primary model id compatible with the `google_generative_ai` package.
  static const String primaryModelName = 'gemini-3-flash-preview';

  /// Fallback model id (used when the primary model returns 503 UNAVAILABLE).
  static const String fallbackModelName = 'gemini-2.0-flash';
}
