/// 默认指向本机已部署的 MicroChat 服务。
/// 真机请确保手机与服务器网络可达；可在登录页修改。
class AppConfig {
  /// 默认指向你 Windows 本机上的服务。
  /// 真机请改成电脑的局域网 IP，例如 http://192.168.1.8:3080
  /// 安卓模拟器访问本机可用 http://10.0.2.2:3080
  static const String defaultServerUrl = 'http://127.0.0.1:3080';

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
