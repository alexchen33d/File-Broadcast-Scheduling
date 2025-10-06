import 'package:flutter/material.dart';

class ControlBar extends StatelessWidget {
  final bool hasSchedule;
  final bool atEnd;
  final VoidCallback onPlay;
  final VoidCallback onNext;
  final VoidCallback onReset;
  final int currentRound;   // 0-based 顯示時 +1
  final int totalRounds;

  const ControlBar({
    super.key,
    required this.hasSchedule,
    required this.atEnd,
    required this.onPlay,
    required this.onNext,
    required this.onReset,
    required this.currentRound,
    required this.totalRounds,
  });

  @override
  Widget build(BuildContext context) {
    final atStart = currentRound < 0;
    return Row(
      children: [
        ElevatedButton(
          onPressed: hasSchedule
              ? () {
                  if (atEnd) onReset();
                  onPlay();
                }
              : null,
          child: const Text("播放動畫"),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: (hasSchedule && !atEnd) ? onNext : null,
          child: const Text("下一回合"),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: onReset,
          child: const Text("重置"),
        ),
        const SizedBox(width: 12),
        if (totalRounds > 0)
          Text(
            "目前回合：${atStart ? 0 : (currentRound + 1)} / $totalRounds",
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
      ],
    );
  }
}
