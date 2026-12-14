class ApiHostUrl {
  const ApiHostUrl._();

  /// 서버 주소. 빌드할 때 `--dart-define=API_HOST=https://…` 로 넣는다.
  static const String host = String.fromEnvironment(
    'API_HOST',
    defaultValue: 'http://localhost:8080',
  );
  static const String apiPath = 'api/v1';
  static const String apiHostUrl = '$host/$apiPath';

  static String get signupUrl => '$apiHostUrl/auth/signup';
  static String get loginUrl => '$apiHostUrl/auth/login';
  static String get syncUploadUrl => '$apiHostUrl/sync/upload';
  static String get syncDownloadUrl => '$apiHostUrl/sync/download';
}
