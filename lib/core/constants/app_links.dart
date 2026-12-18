abstract final class AppLinks {
  static const creator = 'John Paul T. Camerino';
  static const facebook = 'https://www.facebook.com/johnpaul.camerino';
  // Distribution builds may configure their own feed. No upstream update
  // server or installer permission is included in the standalone APK.
  static const releasesApiUrl = String.fromEnvironment('JFLIX_RELEASES_API');
  static const releasesHtmlFallbackUrl = String.fromEnvironment('JFLIX_RELEASES_PAGE');
}
