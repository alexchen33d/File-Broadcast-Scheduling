import 'package:flutter/material.dart';
import '../solver/models.dart';

class PropagationPainter extends CustomPainter {
  final int n;
  final int root;
  final Map<int, List<int>> children;   // 要畫的樹（原始 or 1-hop）
  final Set<EdgeUV> allEdges;           // 實體邊集合（灰）
  final List<List<EdgeUV>> scheduleEdges; // 逐輪傳送邊
  final int currentRound;               // -1 表示尚未開始
  final bool drawVirtualArcForNonEdge;  // 非實體邊是否畫弧線

  PropagationPainter({
    required this.n,
    required this.root,
    required this.children,
    required this.allEdges,
    required this.scheduleEdges,
    required this.currentRound,
    this.drawVirtualArcForNonEdge = false,
  });

  static const double _nodeR = 18;
  static const double _hPad = 28;
  static const double _vPad = 22;
  static const double _levelGapMin = 70;

  @override
  void paint(Canvas canvas, Size size) {
    if (n <= 0) return;

    // 深度 / 子樹大小
    final depth = <int, int>{};
    final subtree = <int, int>{};

    void dfsDepth(int u, int d) {
      depth[u] = d;
      for (final v in children[u] ?? const <int>[]) {
        dfsDepth(v, d + 1);
      }
    }
    dfsDepth(root, 0);

    int calcSub(int u) {
      int s = 1;
      for (final v in (children[u] ?? const <int>[])) {
        s += calcSub(v);
      }
      subtree[u] = s;
      return s;
    }
    calcSub(root);

    final maxDepth =
        depth.isEmpty ? 0 : depth.values.reduce((a, b) => a > b ? a : b);
    final levelGap =
        (maxDepth == 0) ? 0.0 : (size.height - 2 * _vPad) / (maxDepth + 0.5);
    final actualLevelGap = levelGap < _levelGapMin ? _levelGapMin : levelGap;

    // 依 subtree 比例配置 x
    final pos = <int, Offset>{};
    void place(int u, double xL, double xR) {
      final y = _vPad + depth[u]! * actualLevelGap + _nodeR;
      final x = (xL + xR) / 2;
      pos[u] = Offset(x, y);
      final kids = children[u] ?? const <int>[];
      if (kids.isEmpty) return;
      final total = kids.fold<int>(0, (sum, v) => sum + (subtree[v] ?? 1));
      double cur = xL;
      for (final v in kids) {
        final w = (xR - xL) * (subtree[v]! / total);
        place(v, cur, cur + w);
        cur += w;
      }
    }
    place(root, _hPad, size.width - _hPad);

    // 已啟用的紅邊與收到集合
    final activeEdges = <EdgeUV>{};
    final received = <int>{root};
    for (int r = 0; r <= currentRound && r < scheduleEdges.length; r++) {
      for (final e in scheduleEdges[r]) {
        activeEdges.add(e);
        received.add(e.v);
      }
    }

    // 實體邊（灰）
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFBDBDBD);
    for (final e in allEdges) {
      final p1 = pos[e.u]!;
      final p2 = pos[e.v]!;
      _drawEdge(canvas, p1, p2, edgePaint);
    }

    // 已啟用的實體紅邊
    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = const Color(0xFFE53935);
    for (final e in activeEdges) {
      if (allEdges.contains(e)) {
        final p1 = pos[e.u];
        final p2 = pos[e.v];
        if (p1 != null && p2 != null) _drawEdge(canvas, p1, p2, activePaint);
      }
    }

    // 累積畫到 currentRound 的所有「非實體」跨層弧線
    if (drawVirtualArcForNonEdge && currentRound >= 0 && scheduleEdges.isNotEmpty) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFFE53935);
      final rMax = currentRound.clamp(0, scheduleEdges.length - 1);
      for (int r = 0; r <= rMax; r++) {
        for (final e in scheduleEdges[r]) {
          if (!allEdges.contains(e)) {
            final p1 = pos[e.u];
            final p2 = pos[e.v];
            if (p1 != null && p2 != null) _drawArc(canvas, p1, p2, arcPaint);
          }
        }
      }
    }

    // 計算「本輪新收到」節點集合
    final newReceived = <int>{};
    if (currentRound >= 0 && currentRound < scheduleEdges.length) {
      for (final e in scheduleEdges[currentRound]) {
        newReceived.add(e.v);
      }
    }

    // 畫節點：之前已收到（藍）／本輪新收到（綠）／未收到（灰）
    for (final entry in pos.entries) {
      final id = entry.key;
      final p = entry.value;
      Color fill;
      if (id == root) {
        fill = const Color(0xFF1E88E5); // 藍
      } else if (newReceived.contains(id)) {
        fill = const Color(0xFF43A047); // 綠
      } else if (received.contains(id)) {
        fill = const Color(0xFF1E88E5); // 藍
      } else {
        fill = const Color(0xFF9E9E9E); // 灰
      }

      canvas.drawCircle(p, _nodeR, Paint()..color = fill);

      final tp = TextPainter(
        text: TextSpan(
          text: id.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }
  }

  void _drawEdge(Canvas canvas, Offset a, Offset b, Paint paint) {
    final midY = (a.dy + b.dy) / 2;
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
    canvas.drawPath(path, paint);
  }

  void _drawArc(Canvas canvas, Offset a, Offset b, Paint paint) {
    // 左右彎的 S 型拱弧，避免與父子邊重疊、避免垂直直落
    final dx = (b.dx - a.dx);
    final dy = (b.dy - a.dy);
    final ady = dy.abs();
    final kick = (ady * 0.55).clamp(40.0, 160.0);
    final dir = dx >= 0 ? 1.0 : -1.0;
    final c1 = Offset(a.dx + dir * kick, a.dy);
    final c2 = Offset(b.dx - dir * kick, b.dy);

    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy);

    final arcPaint = Paint()
      ..style = paint.style
      ..strokeWidth = paint.strokeWidth
      ..color = paint.color
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, arcPaint);
  }

  @override
  bool shouldRepaint(covariant PropagationPainter old) {
    return old.currentRound != currentRound ||
        old.children != children ||
        old.allEdges != allEdges ||
        old.n != n ||
        old.root != root ||
        old.drawVirtualArcForNonEdge != drawVirtualArcForNonEdge;
  }
}
