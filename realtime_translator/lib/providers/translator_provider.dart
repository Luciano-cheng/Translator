import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/translation.dart';
import '../services/language_detector.dart';
import '../services/speech_service.dart';
import '../services/translation_service.dart';
import '../services/tts_service.dart';

/// 翻译页的状态管理中枢。
/// 职责：接收输入（文字/语音）→ 防抖 → 调翻译服务 → 把结果/状态推给 UI。
class TranslatorProvider with ChangeNotifier {
  TranslatorProvider({
    required bool initialSpeechZh,
    TranslationService? translationService,
    SpeechService? speechService,
    TtsService? ttsService,
  })  : _translationService = translationService ?? TranslationService(),
        _speechService = speechService ?? SpeechService(),
        _ttsService = ttsService ?? TtsService(),
        _speechLang = initialSpeechZh ? SpeechLang.zh : SpeechLang.en;

  final TranslationService _translationService;
  final SpeechService _speechService;
  final TtsService _ttsService;

  Timer? _debounce;
  int _requestSeq = 0; // 请求序号：丢弃过期结果，避免竞态覆盖新结果
  static const _debounceDuration = Duration(milliseconds: 400);

  // ——— 对外暴露的状态 ———
  String _sourceText = '';
  String get sourceText => _sourceText;

  String _translatedText = '';
  String get translatedText => _translatedText;

  UiStatus _status = UiStatus.empty;
  UiStatus get status => _status;

  DirectionMode _directionMode = DirectionMode.auto;
  DirectionMode get directionMode => _directionMode;

  SpeechLang _speechLang;
  SpeechLang get speechLang => _speechLang;

  bool _isListening = false;
  bool get isListening => _isListening;

  bool _isOfflineResult = false;
  bool get isOfflineResult => _isOfflineResult;

  // ——— 朗读相关 ———
  bool _isSpeaking = false;
  bool get isSpeaking => _isSpeaking;

  /// 当前译文是否为英文（只有英文译文才提供朗读按钮）
  bool get canSpeak => _detectedFrom == 'zh' && _translatedText.trim().isNotEmpty;

  /// 本次输入是否来自语音（语音输入结束后自动朗读）
  bool _pendingAutoSpeak = false;

  String _detectedFrom = '';
  String get detectedFrom => _detectedFrom;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// 供界面直接显示的完整方向文案
  String get directionText => directionLabel(mode: _directionMode, detectedFrom: _detectedFrom);

  /// 语音识别要使用的 locale
  String get speechLocaleId => _speechLang == SpeechLang.zh ? 'zh_CN' : 'en_US';

  // ——— 输入处理 ———

  /// 用户输入文字（键盘输入或语音识别结果都会走这里）
  /// [fromSpeech] = true 表示来自语音识别，翻译完成后会自动朗读
  void onInputChanged(String text, {bool fromSpeech = false}) {
    _sourceText = text;
    _clearError();
    // 语音输入的最终结果需要自动朗读，先记下来
    if (fromSpeech) _pendingAutoSpeak = true;

    if (text.trim().isEmpty) {
      _resetToEmpty();
      return;
    }

    // 输入一变就标记为「翻译中」，给即时反馈
    _status = UiStatus.translating;
    _isOfflineResult = false;
    notifyListeners();

    // 防抖：停 400ms 再真正请求，避免每个字都发一次网络请求
    _debounce?.cancel();
    _debounce = Timer(_debounceDuration, () => _performTranslation(text));
  }

  /// 切换方向模式：循环 auto → enToZh → zhToEn → auto
  void cycleDirection() {
    _directionMode = switch (_directionMode) {
      DirectionMode.auto => DirectionMode.enToZh,
      DirectionMode.enToZh => DirectionMode.zhToEn,
      DirectionMode.zhToEn => DirectionMode.auto,
    };
    // 锁定方向时，语音识别语言跟着切换，保证「说英文出中文」体验一致
    if (_directionMode == DirectionMode.enToZh) _speechLang = SpeechLang.en;
    if (_directionMode == DirectionMode.zhToEn) _speechLang = SpeechLang.zh;
    notifyListeners();
    if (_sourceText.trim().isNotEmpty) onInputChanged(_sourceText);
  }

  /// 单独切换语音识别语言
  void setSpeechLang(SpeechLang lang) {
    _speechLang = lang;
    notifyListeners();
  }

  /// 清空全部内容
  void clear() {
    _debounce?.cancel();
    _requestSeq++;
    _sourceText = '';
    _translatedText = '';
    _pendingAutoSpeak = false;
    _ttsService.stop();
    _isSpeaking = false;
    _resetToEmpty();
  }

  /// 朗读英文译文（供译文卡片的喇叭按钮调用）
  Future<void> speak() async {
    if (!canSpeak) return;
    final ok = await _ttsService.speak(_translatedText);
    _isSpeaking = ok;
    notifyListeners();
  }

  /// 停止朗读
  Future<void> stopSpeaking() async {
    await _ttsService.stop();
    _isSpeaking = false;
    notifyListeners();
  }

  /// 错误态点击重试
  void retry() {
    if (_sourceText.trim().isNotEmpty) onInputChanged(_sourceText);
  }

  // ——— 语音识别 ———

  /// 是否真正进入了聆听状态（区别于"点了按钮"）
  bool _isActuallyListening = false;
  bool get isActuallyListening => _isActuallyListening;

  Timer? _noResultTimer;
  static const _noResultTimeout = Duration(seconds: 6);

  /// 点击麦克风：开始/停止识别
  Future<void> toggleListening() async {
    if (_isListening) {
      await _speechService.stop();
      _isListening = false;
      _isActuallyListening = false;
      _noResultTimer?.cancel();
      notifyListeners();
      return;
    }

    _clearError();
    _isListening = true;
    _isActuallyListening = false;
    notifyListeners();

    // 兜底：如果 6 秒内一个字都没识别出来，给出明确提示（常见于缺语音服务的机型）
    _noResultTimer?.cancel();
    _noResultTimer = Timer(_noResultTimeout, () {
      if (_isListening && _sourceText.trim().isEmpty) {
        _isListening = false;
        _isActuallyListening = false;
        _status = UiStatus.error;
        _errorMessage = '没识别到语音：请确认已授权麦克风，且手机装有语音识别服务（小米可尝试安装 Google 语音服务）。也可以直接打字输入';
        notifyListeners();
      }
    });

    await _speechService.listen(
      localeId: speechLocaleId,
      onText: (words, isFinal) {
        // 有文字回来了，取消"无结果"计时器
        if (words.trim().isNotEmpty) _noResultTimer?.cancel();
        // 中间结果也实时刷新译文，实现「边说边译」
        // 只有最终结果(finalResult)才标记为需要自动朗读，避免说到一半就念
        onInputChanged(words, fromSpeech: isFinal);
      },
      onError: (message) {
        _noResultTimer?.cancel();
        _isListening = false;
        _isActuallyListening = false;
        _status = UiStatus.error;
        _errorMessage = '语音识别失败：$message';
        notifyListeners();
      },
      onListening: () {
        // 系统真正开始聆听，此时提示用户"请说话"
        _isActuallyListening = true;
        notifyListeners();
      },
      onDone: () {
        _noResultTimer?.cancel();
        _isListening = false;
        _isActuallyListening = false;
        notifyListeners();
      },
    );
  }

  // ——— 内部逻辑 ———

  Future<void> _performTranslation(String text) async {
    final seq = ++_requestSeq;
    _status = UiStatus.translating;
    notifyListeners();

    // 判断方向：锁定模式优先，否则自动检测
    final from = switch (_directionMode) {
      DirectionMode.enToZh => 'en',
      DirectionMode.zhToEn => 'zh',
      DirectionMode.auto => LanguageDetector.detect(text),
    };
    _detectedFrom = from;

    try {
      final result = await _translationService.translate(text, fromLanguage: from);
      if (seq != _requestSeq) return; // 已过期，丢弃

      if (result.translatedText.isEmpty) {
        _status = UiStatus.error;
        _errorMessage = '翻译失败，请检查网络或换个说法重试';
        _translatedText = '';
      } else {
        _status = UiStatus.success;
        _translatedText = result.translatedText;
        _isOfflineResult = result.isOffline;
        _errorMessage = null;
      }
    } catch (e) {
      if (seq != _requestSeq) return;
      _status = UiStatus.error;
      _errorMessage = '翻译出错：$e';
    }

    // 翻译成功后：如果是语音输入的英文译文，自动朗读一次
    if (_status == UiStatus.success && _pendingAutoSpeak && canSpeak) {
      _pendingAutoSpeak = false;
      notifyListeners(); // 先刷新译文界面
      await speak(); // 再朗读
      return;
    }
    _pendingAutoSpeak = false;
    notifyListeners();
  }

  void _resetToEmpty() {
    _status = UiStatus.empty;
    _translatedText = '';
    _detectedFrom = '';
    _errorMessage = null;
    _isOfflineResult = false;
    _isSpeaking = false;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    if (_status == UiStatus.error) _status = UiStatus.translating;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _noResultTimer?.cancel();
    _speechService.dispose();
    _translationService.dispose();
    _ttsService.dispose();
    super.dispose();
  }
}
