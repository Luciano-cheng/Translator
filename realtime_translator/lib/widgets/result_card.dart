import 'package:flutter/material.dart';

/// 通用结果卡片：既能显示原文（可编辑），也能显示译文（只读）
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.label,
    required this.text,
    required this.isEditable,
    required this.onChanged,
    this.canSpeak = false,
    this.isSpeaking = false,
    this.onSpeak,
  });

  final String label;
  final String text;
  final bool isEditable;
  final ValueChanged<String> onChanged;

  // —— 朗读相关（仅译文卡片用得到）——
  /// 是否可以朗读（只有英文译文为 true）
  final bool canSpeak;
  /// 是否正在朗读
  final bool isSpeaking;
  /// 点喇叭按钮的回调
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题行：左边标签，右边喇叭按钮（仅译文且为英文时显示）
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8A94A6),
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              if (canSpeak && onSpeak != null)
                InkWell(
                  onTap: onSpeak,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B6EF6).withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isSpeaking ? Icons.volume_up : Icons.volume_up_outlined,
                          size: 15,
                          color: const Color(0xFF3B6EF6),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isSpeaking ? '朗读中' : '朗读',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF3B6EF6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (isEditable)
            TextField(
              onChanged: onChanged,
              maxLines: 4,
              style: const TextStyle(fontSize: 18, height: 1.5, color: Color(0xFF1F2733)),
              decoration: const InputDecoration(
                hintText: '说话，或直接输入文字…',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            )
          else
            Text(
              text,
              style: const TextStyle(
                fontSize: 19,
                height: 1.55,
                color: Color(0xFF1F2733),
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}
