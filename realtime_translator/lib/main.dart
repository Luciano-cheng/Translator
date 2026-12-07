import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/translator_provider.dart';

void main() {
  // Flutter 引擎初始化：使用插件（语音识别）前必须调用
  WidgetsFlutterBinding.ensureInitialized();

  // 根据系统语言决定语音识别的默认语言：
  // 中文系统默认听中文，其他系统默认听英文，用户可在界面里一键切换
  final locale = WidgetsBinding.instance.platformDispatcher.locale;
  final initialSpeechZh = locale.languageCode.toLowerCase() == 'zh';

  runApp(
    ChangeNotifierProvider(
      create: (_) => TranslatorProvider(initialSpeechZh: initialSpeechZh),
      child: const TranslatorApp(),
    ),
  );
}
