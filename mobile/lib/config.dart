/// 默认指向本机已部署的 MicroChat 服务。
/// 真机请确保手机与服务器网络可达；可在登录页修改。
class AppConfig {
  /// 云主机公网地址（端口 3080）。
  static const String defaultServerUrl = 'http://110.40.155.43:3080';

  static String normalizeBaseUrl(String raw) {
    var url = raw.trim();
    if (url.isEmpty) return defaultServerUrl;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }
}
