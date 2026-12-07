/// 轻量语言检测：V1 只区分中文和英文
/// 原理：中文字符落在 Unicode 的 \u4e00-\u9fff 区间，出现即判定为中文。
class LanguageDetector {
  static final _chineseRegExp = RegExp(r'[\u4e00-\u9fff]');

  static bool containsChinese(String text) => _chineseRegExp.hasMatch(text);

  /// 返回 'zh' 或 'en'
  static String detect(String text) => containsChinese(text) ? 'zh' : 'en';
}
