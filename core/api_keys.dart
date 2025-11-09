class ApiKeys {
  /// The API key for OpenAI (ChatGPT) services.
  static const String openAI = String.fromEnvironment(
    'openAI', // <<< CORRECT: Use the NAME of the variable
    defaultValue: '', // Default to an empty string if not provided.
  );
  /// The API key for Deepgram speech-to-text services.
  static const String deepgram = String.fromEnvironment(
    'DEEPGRAM_API_KEY',
    defaultValue: '',
  );

  /// The public App Key for your Dropbox application.
  static const String dropboxAppKey = String.fromEnvironment(
    'DROPBOX_APP_KEY',
    defaultValue: '',
  );

  /// The secret App Key for your Dropbox application.
  static const String dropboxAppSecret = String.fromEnvironment(
    'DROPBOX_APP_SECRET',
    defaultValue: '',
  );
}