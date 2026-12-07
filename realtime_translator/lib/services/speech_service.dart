import 'package:speech_to_text/speech_to_text.dart';

/// 语音识别服务：把「说话」变成文字，再交给上层触发翻译。
/// 使用 speech_to_text 插件，Android / iOS 双端都支持。
class SpeechService {
  final SpeechToText _speech = SpeechToText();

  bool _initialized = false;

  /// 初始化并向系统申请麦克风 / 语音识别权限
  Future<bool> initialize() async {
    if (_initialized) return true;
    _initialized = await _speech.initialize(
      onError: (error) {
        // 错误由上层通过 listen 的 onError 回调处理，这里只记录
        _lastError = error.errorMsg;
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _onStatusDone?.call();
        }
      },
    );
    return _initialized;
  }

  String? _lastError;
  void Function()? _onStatusDone;

  bool get isAvailable => _initialized;
  bool get isListening => _speech.isListening;

  /// 开始识别。
  /// [localeId] 例如 'en_US' / 'zh_CN'
  /// [onText] 每识别出一个字/词就会回调一次（含中间结果），从而实现「边说边译」
  /// [onDone] 本次识别结束
  /// [onError] 识别出错
  Future<void> listen({
    required String localeId,
    required void Function(String words, bool isFinal) onText,
    required void Function(String message) onError,
    required void Function() onDone,
  }) async {
    final ready = await initialize();
    if (!ready) {
      onError(_lastError ?? '当前设备不支持语音识别');
      return;
    }

    _onStatusDone = onDone;
    _lastError = null;
    await _speech.listen(
      onResult: (result) {
        onText(result.recognizedWords, result.finalResult);
      },
      localeId: localeId,
      // 听写模式：说完一句不会立刻停，适合连续说话
      listenMode: ListenMode.dictation,
      // 返回中间结果，这是「即时看到译文」的关键
      partialResults: true,
      cancelOnError: false,
    );
  }

  /// 主动停止（用户再次点麦克风）
  Future<void> stop() => _speech.stop();

  /// 取消并丢弃当前识别
  Future<void> cancel() => _speech.cancel();

  void dispose() {
    _onStatusDone = null;
  }
}
