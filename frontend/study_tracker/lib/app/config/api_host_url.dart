class ApiHostUrl {
  const ApiHostUrl._();

  static const String host = 'http://localhost:8080';
  static const String apiPath = 'api/v1';
  static const String apiHostUrl = '$host/$apiPath';

  static String get signupUrl => '$apiHostUrl/auth/signup';
  static String get loginUrl => '$apiHostUrl/auth/login';
  static String get syncUploadUrl => '$apiHostUrl/sync/upload';
  static String get syncDownloadUrl => '$apiHostUrl/sync/download';
}
