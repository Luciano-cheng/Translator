/// 离线词库：断网时的降级方案。
/// 说明：这里内置的是高频词 + 常用短句，覆盖问路/点餐/打招呼等场景。
/// 真正的「任意句子离线翻译」需要端侧大模型（几百 MB），不在 V1 范围。
class OfflineDictionary {
  OfflineDictionary() {
    // 由英→中词库反推出中→英词库，避免维护两份
    _zhToEn = {
      for (final entry in _enToZh.entries) entry.value: entry.key,
    };
  }

  final Map<String, String> _enToZh = const {
    // —— 打招呼 / 礼貌用语 ——
    'hello': '你好',
    'hi': '嗨',
    'good morning': '早上好',
    'good afternoon': '下午好',
    'good evening': '晚上好',
    'good night': '晚安',
    'thank you': '谢谢',
    'thanks': '谢谢',
    'thank you very much': '非常感谢',
    'you are welcome': '不客气',
    'sorry': '对不起',
    'excuse me': '打扰一下',
    'please': '请',
    'yes': '是',
    'no': '不',
    'nice to meet you': '很高兴认识你',
    'how are you': '你好吗',
    'i am fine': '我很好',
    'goodbye': '再见',
    'bye': '再见',
    'see you': '回头见',
    // —— 高频短句 ——
    'can you help me': '你能帮我吗',
    'help': '帮忙',
    'i do not understand': '我不明白',
    'i dont know': '我不知道',
    'what is this': '这是什么',
    'where is the restroom': '洗手间在哪里',
    'where is the toilet': '洗手间在哪里',
    'how much is it': '这个多少钱',
    'how much does it cost': '这个多少钱',
    'i want to eat': '我想吃饭',
    'i would like some water': '我想要一些水',
    'water': '水',
    'food': '食物',
    'restaurant': '餐厅',
    'hotel': '酒店',
    'airport': '机场',
    'train station': '火车站',
    'bus stop': '公交站',
    'taxi': '出租车',
    'ticket': '票',
    'phone': '手机',
    'friend': '朋友',
    'where': '哪里',
    'when': '什么时候',
    'why': '为什么',
    'how': '怎么',
    'what': '什么',
    'who': '谁',
    'left': '左',
    'right': '右',
    'straight': '直走',
    'near': '近',
    'far': '远',
    'open': '开门',
    'closed': '关门',
    'today': '今天',
    'tomorrow': '明天',
    'yesterday': '昨天',
    'now': '现在',
    'i love you': '我爱你',
    'love': '爱',
    'welcome': '欢迎',
    'good luck': '祝你好运',
  };

  late final Map<String, String> _zhToEn;

  /// 归一化：去首尾空格、压缩多余空格、英文转小写
  String _normalize(String text, {required bool lowercase}) {
    var t = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (lowercase) t = t.toLowerCase();
    return t;
  }

  /// 查词：先整句精确匹配，再尝试逐词/子串匹配。
  /// 返回 null 表示词库里没有，调用方应提示用户联网。
  String? lookup(String text, {required String fromLanguage}) {
    final isEn = fromLanguage == 'en';
    final map = isEn ? _enToZh : _zhToEn;
    final normalized = _normalize(text, lowercase: isEn);
    if (normalized.isEmpty) return null;

    // 1) 整句 / 整词精确匹配
    final exact = map[normalized];
    if (exact != null) return exact;

    // 2) 去掉末尾标点后再试一次（如 "hello!" -> "hello"）
    final stripped = normalized.replaceAll(RegExp(r'[.,!?，。！？；;:：]+$'), '');
    final strippedResult = map[stripped];
    if (strippedResult != null) return strippedResult;

    if (isEn) {
      // 3) 英文：逐词翻译后用空格拼回（弥补词库没收录的完整句子）
      final words = normalized.split(' ');
      final translated = <String>[];
      var hit = false;
      for (final word in words) {
        final clean = word.replaceAll(RegExp(r"[^a-z']"), '');
        final found = map[clean];
        if (found != null) {
          translated.add(found);
          hit = true;
        } else {
          translated.add(word);
        }
      }
      if (hit) return translated.join(' ');
    } else {
      // 4) 中文：把句子里认识的词替换成英文（长词优先，避免短词截断）
      final keys = map.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
      var result = normalized;
      var hit = false;
      for (final key in keys) {
        if (result.contains(key)) {
          result = result.replaceAll(key, map[key]!);
          hit = true;
        }
      }
      if (hit) return result;
    }

    return null;
  }
}
