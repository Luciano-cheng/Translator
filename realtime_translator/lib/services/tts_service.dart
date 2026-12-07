import 'package:flutter_tts/flutter_tts.dart';

/// 文字转语音服务：把英文译文读出来。
/// 基于 flutter_tts 插件，底层调用手机系统自带的语音引擎，
/// 不需要额外权限，也不联网（取决于系统是否装了英文语音数据）。
class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _ready = false;

  /// 初始化英文语音：美式英语、稍慢语速，方便对方听清
  Future<void> initialize() async {
    if (_ready) return;
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.85); // 0.5 最慢，1.0 正常
    await _flutterTts.setPitch(1.0);
    _ready = true;
  }

  /// 朗读一段英文。返回是否成功发起朗读。
  Future<bool> speak(String text) async {
    if (text.trim().isEmpty) return false;
    await initialize();
    // 停止上一段正在读的，避免多段声音叠在一起
    await _flutterTts.stop();
    final result = await _flutterTts.speak(text);
    return result == 1;
  }

  /// 停止朗读（用户点喇叭再次点击 / 清空时调用）
  Future<void> stop() => _flutterTts.stop();

  void dispose() {
    _flutterTts.stop();
  }
}
