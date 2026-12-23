abstract final class AppLinks {
  static const creator = 'John Paul T. Camerino';
  static const facebook = 'https://www.facebook.com/johnpaul.camerino';
  static const sourceCode = 'https://github.com/javapaul129/jflix-build';
  static const privacy =
      'https://github.com/javapaul129/jflix-build/blob/main/PRIVACY.md';
  static const security =
      'https://github.com/javapaul129/jflix-build/blob/main/SECURITY.md';
  // Distribution builds may configure their own feed. No upstream update
  // server or installer permission is included in the standalone APK.
  static const releasesApiUrl = String.fromEnvironment('JFLIX_RELEASES_API');
  static const releasesHtmlFallbackUrl = String.fromEnvironment('JFLIX_RELEASES_PAGE');
}
