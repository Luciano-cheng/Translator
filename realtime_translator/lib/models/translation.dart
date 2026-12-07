/// 翻译方向的三种模式
/// auto     = 根据输入文字自动判断中英方向
/// enToZh   = 锁定「英文 → 中文」（同时把语音识别切到英文）
/// zhToEn   = 锁定「中文 → 英文」（同时把语音识别切到中文）
enum DirectionMode { auto, enToZh, zhToEn }

/// 语音识别语言
enum SpeechLang { en, zh }

/// 界面状态：用于区分加载 / 空结果 / 成功 / 错误
enum UiStatus { empty, translating, success, error }

/// 一次翻译的结果
class TranslationResult {
  final String sourceText;
  final String translatedText;
  final String fromLanguage; // 'en' 或 'zh'
  final String toLanguage;

  /// true 表示来自离线词库（结果可能只是常用词句）
  final bool isOffline;

  const TranslationResult({
    required this.sourceText,
    required this.translatedText,
    required this.fromLanguage,
    required this.toLanguage,
    this.isOffline = false,
  });
}

/// 方向文案：界面上显示的「英文 → 中文」
String directionLabel({
  required DirectionMode mode,
  required String detectedFrom,
}) {
  final from = mode == DirectionMode.auto ? detectedFrom : (mode == DirectionMode.enToZh ? 'en' : 'zh');
  final to = from == 'en' ? 'zh' : 'en';
  final fromName = from == 'en' ? '英文' : '中文';
  final toName = to == 'en' ? '英文' : '中文';
  if (mode == DirectionMode.auto && detectedFrom.isEmpty) return '方向：自动检测';
  return '$fromName → $toName';
}
