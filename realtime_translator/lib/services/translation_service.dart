import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/translation.dart';
import 'language_detector.dart';
import 'offline_dictionary.dart';

/// 翻译服务：联网优先，失败自动降级到本地词库。
/// 免费接口有调用额度限制，生产环境可替换成自己的 API（见 README）。
class TranslationService {
  TranslationService({http.Client? client, OfflineDictionary? offline})
      : _client = client ?? http.Client(),
        _offline = offline ?? OfflineDictionary();

  final http.Client _client;
  final OfflineDictionary _offline;

  /// 免费、无需密钥的公开翻译接口，按顺序尝试。
  /// 1) MyMemory：免费额度，中英互译可用
  /// 2) Google 非官方端点：部分网络环境下可用
  static const List<String> _onlineEndpoints = [
    'https://api.mymemory.translated.net/get?q={q}&langpair={sl}|{tl}',
    'https://translate.googleapis.com/translate_a/single?client=gtx&sl={sl}&tl={tl}&dt=t&q={q}',
  ];

  static const Duration _timeout = Duration(seconds: 5);

  /// 主入口：给定原文，返回翻译结果（永远不抛异常给 UI）。
  Future<TranslationResult> translate(String text, {required String fromLanguage}) async {
    final trimmed = text.trim();
    final toLanguage = fromLanguage == 'en' ? 'zh' : 'en';

    // 1) 先试联网
    try {
      final onlineText = await _translateOnline(trimmed, from: fromLanguage, to: toLanguage);
      if (onlineText != null && onlineText.isNotEmpty) {
        return TranslationResult(
          sourceText: trimmed,
          translatedText: onlineText,
          fromLanguage: fromLanguage,
          toLanguage: toLanguage,
          isOffline: false,
        );
      }
    } catch (_) {
      // 联网失败 → 走下面的离线降级
    }

    // 2) 断网 / 接口失败 → 本地词库
    final offlineText = _offline.lookup(trimmed, fromLanguage: fromLanguage);
    if (offlineText != null && offlineText.isNotEmpty) {
      return TranslationResult(
        sourceText: trimmed,
        translatedText: offlineText,
        fromLanguage: fromLanguage,
        toLanguage: toLanguage,
        isOffline: true,
      );
    }

    // 3) 离线词库也没有 → 返回带提示的结果，由 UI 显示错误态
    return TranslationResult(
      sourceText: trimmed,
      translatedText: '',
      fromLanguage: fromLanguage,
      toLanguage: toLanguage,
      isOffline: true,
    );
  }

  /// 依次尝试各联网接口，全部失败返回 null
  Future<String?> _translateOnline(String text, {required String from, required String to}) async {
    // MyMemory 用 zh-CN 这个 locale 代码
    final sl = from == 'zh' ? 'zh-CN' : 'en';
    final tl = to == 'zh' ? 'zh-CN' : 'en';

    for (final template in _onlineEndpoints) {
      try {
        final url = template
            .replaceAll('{q}', Uri.encodeComponent(text))
            .replaceAll('{sl}', sl)
            .replaceAll('{tl}', tl);
        final response = await _client.get(Uri.parse(url)).timeout(_timeout);
        if (response.statusCode != 200) continue;

        final decoded = jsonDecode(response.body);
        String? result;

        if (decoded is Map && decoded['responseData'] is Map) {
          // MyMemory 返回结构：{"responseData": {"translatedText": "..."}}
          final raw = decoded['responseData']['translatedText']?.toString() ?? '';
          // MyMemory 额度用尽时会返回警告文案，视为失败
          if (raw.toUpperCase().contains('MYMEMORY WARNING')) continue;
          result = _decodeEntities(raw);
        } else if (decoded is List && decoded.isNotEmpty && decoded[0] is List) {
          // Google 返回结构：[[["译文","原文",...]],null,"en"]
          final firstBlock = decoded[0];
          if (firstBlock.isNotEmpty && firstBlock[0] is List) {
            final first = firstBlock[0];
            if (first.isNotEmpty && first[0] is String) result = first[0] as String;
          }
        }

        if (result != null && result.isNotEmpty) return result;
      } catch (_) {
        // 单个接口失败，继续试下一个
      }
    }
    return null;
  }

  /// 还原接口返回的 HTML 实体（如 &#39; → '）
  String _decodeEntities(String value) => value
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');

  /// 仅用于界面展示：判断当前输入语言（复用检测器，避免 UI 层重复判断）
  String detectLanguage(String text) => LanguageDetector.detect(text);

  void dispose() => _client.close();
}
