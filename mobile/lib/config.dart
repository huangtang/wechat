/// 默认指向本机已部署的 MicroChat 服务。
/// 真机请确保手机与服务器网络可达；可在登录页修改。
class AppConfig {
  /// 默认指向本机公网出口 IP:3080。
  /// 若手机无法直连，请在登录页改成可达地址（局域网 IP 或隧道 URL）。
  static const String defaultServerUrl = 'http://3.41.214.76:3080';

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
