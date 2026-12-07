import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

/// 语音识别服务：把「说话」变成文字，再交给上层触发翻译。
/// 使用 speech_to_text 插件，底层调用手机系统自带的语音识别引擎。
///
/// 国内小米/华为等手机如果没有 Google 语音服务，系统识别可能不可用，
/// 这时 initialize() 会返回 false，上层会显示明确提示，而不是静默失败。
class SpeechService {
  final SpeechToText _speech = SpeechToText();

  bool _initialized = false;

  /// 初始化并向系统申请麦克风 / 语音识别权限。
  /// 返回 false 表示设备不支持（比如缺语音引擎、权限被拒）。
  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      _initialized = await _speech.initialize(
        onError: (error) {
          _lastError = error.errorMsg;
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _onStatusDone?.call();
          } else if (status == 'listening') {
            _onStatusListening?.call();
          }
        },
      );
    } catch (e) {
      _lastError = e.toString();
      _initialized = false;
    }
    return _initialized;
  }

  String? _lastError;
  void Function()? _onStatusDone;
  void Function()? _onStatusListening;

  bool get isAvailable => _initialized;
  bool get isListening => _speech.isListening;

  /// 设备是否具备语音识别能力（不申请权限，仅检测）
  Future<bool> checkAvailable() async {
    try {
      return await _speech.initialize();
    } catch (_) {
      return false;
    }
  }

  /// 开始识别。
  /// [localeId] 例如 'en_US' / 'zh_CN'
  /// [onText] 每识别出一个字/词就会回调一次（含中间结果），从而实现「边说边译」
  /// [onError] 识别出错 / 设备不支持
  /// [onDone] 本次识别结束
  /// [onListening] 已进入监听状态（可以开始说话了）
  Future<void> listen({
    required String localeId,
    required void Function(String words, bool isFinal) onText,
    required void Function(String message) onError,
    required void Function() onDone,
    void Function()? onListening,
  }) async {
    final ready = await initialize();
    if (!ready) {
      onError(_lastError ?? '设备不支持语音识别，请检查是否安装了语音服务');
      return;
    }

    _onStatusDone = onDone;
    _onStatusListening = onListening;
    _lastError = null;

    try {
      await _speech.listen(
        onResult: (result) {
          onText(result.recognizedWords, result.finalResult);
        },
        localeId: localeId,
        // 注意：不用 ListenMode.dictation —— 部分国内机型在该模式下不返回结果
        partialResults: true,
        cancelOnError: false,
      );
    } catch (e) {
      onError('启动语音识别失败：$e');
    }
  }

  /// 主动停止（用户再次点麦克风）
  Future<void> stop() => _speech.stop();

  /// 取消并丢弃当前识别
  Future<void> cancel() => _speech.cancel();

  void dispose() {
    _onStatusDone = null;
    _onStatusListening = null;
  }
}
