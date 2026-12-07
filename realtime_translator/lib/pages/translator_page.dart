import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/translation.dart';
import '../providers/translator_provider.dart';
import '../widgets/direction_chip.dart';
import '../widgets/result_card.dart';
import '../widgets/status_view.dart';

/// 主翻译页：V1 唯一核心页面
class TranslatorPage extends StatelessWidget {
  const TranslatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 只监听状态变化，重建整个页面（V1 页面简单，够用）
    return Consumer<TranslatorProvider>(
      builder: (context, vm, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text(
              '实时翻译',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            centerTitle: true,
            backgroundColor: Colors.white,
            elevation: 0,
            actions: [
              IconButton(
                tooltip: '清空',
                icon: const Icon(Icons.delete_outline),
                onPressed: vm.clear,
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // —— 顶部：方向指示 + 语音语言切换 ——
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      DirectionChip(text: vm.directionText, onTap: vm.cycleDirection),
                      _SpeechLanguageButton(
                        lang: vm.speechLang,
                        onTap: () => vm.setSpeechLang(
                          vm.speechLang == SpeechLang.zh ? SpeechLang.en : SpeechLang.zh,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // —— 原文卡片（可编辑）——
                  ResultCard(
                    label: '原文',
                    text: vm.sourceText,
                    isEditable: true,
                    onChanged: vm.onInputChanged,
                  ),
                  const SizedBox(height: 14),

                  // —— 麦克风按钮 + 状态文字 ——
                  _MicButton(
                    isListening: vm.isListening,
                    isActuallyListening: vm.isActuallyListening,
                    onTap: vm.toggleListening,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    vm.isActuallyListening
                        ? '正在聆听，请说话…'
                        : (vm.isListening ? '正在启动语音识别…' : '点击麦克风说话'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: vm.isActuallyListening
                          ? const Color(0xFFD64545)
                          : const Color(0xFF9AA3B2),
                      fontWeight: vm.isActuallyListening ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // —— 译文卡片（只读，英文译文可点喇叭朗读）——
                  ResultCard(
                    label: '译文',
                    text: vm.translatedText,
                    isEditable: false,
                    onChanged: (_) {},
                    canSpeak: vm.canSpeak,
                    isSpeaking: vm.isSpeaking,
                    onSpeak: vm.isSpeaking ? vm.stopSpeaking : vm.speak,
                  ),

                  // —— 加载 / 空 / 错误 / 离线提示 ——
                  StatusView(
                    status: vm.status,
                    errorMessage: vm.errorMessage,
                    isOffline: vm.isOfflineResult,
                    onRetry: vm.retry,
                  ),

                  const SizedBox(height: 24),
                  const Text(
                    '无需点击提交 · 输入变化后自动刷新译文',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Color(0xFFB0B8C4)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 语音识别语言小按钮（中文 / 英文）
class _SpeechLanguageButton extends StatelessWidget {
  const _SpeechLanguageButton({required this.lang, required this.onTap});

  final SpeechLang lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E6ED)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.record_voice_over_outlined, size: 15, color: Color(0xFF6B7688)),
            const SizedBox(width: 6),
            Text(
              '语音：${lang == SpeechLang.zh ? '中文' : '英文'}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B7688)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 麦克风按钮：点击开始/停止识别，识别中有波纹动画
class _MicButton extends StatelessWidget {
  const _MicButton({
    required this.isListening,
    required this.isActuallyListening,
    required this.onTap,
  });

  final bool isListening;
  final bool isActuallyListening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isListening ? const Color(0xFFD64545) : const Color(0xFF3B6EF6);
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.35),
                blurRadius: isActuallyListening ? 24 : 12,
                spreadRadius: isActuallyListening ? 6 : 0,
              ),
            ],
          ),
          child: Icon(
            isListening ? Icons.stop : Icons.mic,
            color: Colors.white,
            size: 28,
          ),
        ),
      ),
    );
  }
}
