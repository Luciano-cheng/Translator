import 'package:flutter/material.dart';

/// 通用结果卡片：既能显示原文（可编辑），也能显示译文（只读）
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.label,
    required this.text,
    required this.isEditable,
    required this.onChanged,
  });

  final String label;
  final String text;
  final bool isEditable;
  final ValueChanged<String> onChanged;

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
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF8A94A6),
              letterSpacing: 1.2,
            ),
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
