import 'package:flutter/material.dart';

import '../models/translation.dart';

/// 译文下方的状态区：加载 / 空结果 / 错误 三态
class StatusView extends StatelessWidget {
  const StatusView({
    super.key,
    required this.status,
    required this.errorMessage,
    required this.isOffline,
    required this.onRetry,
  });

  final UiStatus status;
  final String? errorMessage;
  final bool isOffline;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case UiStatus.empty:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Center(
            child: Text(
              '还没有内容，试试说话或输入文字',
              style: TextStyle(fontSize: 13, color: Color(0xFF9AA3B2)),
            ),
          ),
        );

      case UiStatus.translating:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Text('翻译中…', style: TextStyle(fontSize: 13, color: Color(0xFF8A94A6))),
              ],
            ),
          ),
        );

      case UiStatus.success:
        if (!isOffline) return const SizedBox(height: 20);
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: const [
              Icon(Icons.cloud_off, size: 14, color: Color(0xFFD98A2B)),
              SizedBox(width: 6),
              Text(
                '离线词库结果（仅常用词句，联网可翻任意内容）',
                style: TextStyle(fontSize: 12, color: Color(0xFFD98A2B)),
              ),
            ],
          ),
        );

      case UiStatus.error:
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFDEDED),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 18, color: Color(0xFFD64545)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    errorMessage ?? '翻译失败',
                    style: const TextStyle(fontSize: 13, color: Color(0xFFB73636)),
                  ),
                ),
                TextButton(onPressed: onRetry, child: const Text('重试')),
              ],
            ),
          ),
        );
    }
  }
}
