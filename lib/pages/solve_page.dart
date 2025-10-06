import 'dart:async';
import 'package:flutter/material.dart';

import '../solver/solver.dart';
import '../solver/models.dart';
import '../utils/tree_utils.dart';
import '../painters/propagation_painter.dart';
import '../widgets/control_bar.dart';

class SolvePage extends StatefulWidget {
  const SolvePage({super.key});
  @override
  State<SolvePage> createState() => _SolvePageState();
}

class _SolvePageState extends State<SolvePage> {
  final nController = TextEditingController(text: "16");
  final rootController = TextEditingController(text: "1");
  final kController = TextEditingController(text: "2");
  final edgesController = TextEditingController(
    text: "1 2\n1 3\n2 4\n3 5\n3 6\n3 7\n4 8\n6 9\n6 10\n8 11\n8 12\n10 13\n11 14\n13 15\n15 16",
  );

  SolveResult? result;

  int currentRound = -1; // -1 尚未開始
  Timer? _timer;

  // 1-hop 傳送樹
  Map<int, List<int>> _txChildren = {};
  Set<EdgeUV> _txAllEdges = {};
  List<List<EdgeUV>> _scheduleEdges = [];

  // 原始樹（root 化）
  Map<int, List<int>> _origChildren = {};
  Set<EdgeUV> _origAllEdges = {};

  void runSolve() {
    try {
      final n = int.parse(nController.text.trim());
      final root = int.parse(rootController.text.trim());
      final k = int.parse(kController.text.trim());

      final edgeLines = edgesController.text.trim().split('\n');
      final edges = <List<int>>[];
      for (var line in edgeLines) {
        final parts = line.trim().split(RegExp(r'\s+'));
        if (parts.length == 2) {
          edges.add([int.parse(parts[0]), int.parse(parts[1])]);
        }
      }

      final solver = Solver(n, root, edges, k: k);
      final res = solver.solve();

      // 1-hop 傳送樹
      final txChildren = <int, List<int>>{};
      final txAllEdges = <EdgeUV>{};
      for (int v = 1; v <= res.n; v++) {
        if (v == res.root) continue;
        final p = res.propagation[v];
        if (p == null) continue;
        txChildren.putIfAbsent(p.src, () => <int>[]).add(v);
        txAllEdges.add(EdgeUV(p.src, v));
      }

      // schedule -> 邊
      final schEdges = <List<EdgeUV>>[];
      for (final round in res.schedule) {
        final parsed = <EdgeUV>[];
        for (final s in round) {
          final parts = s.split('->');
          if (parts.length == 2) {
            final u = int.parse(parts[0].trim());
            final v = int.parse(parts[1].trim());
            parsed.add(EdgeUV(u, v));
          }
        }
        schEdges.add(parsed);
      }

      // 原始樹（root 化）
      final origChildren = buildRootedChildrenFromEdges(n, root, edges);
      final origAllEdges = edgesFromChildren(origChildren);

      _timer?.cancel();
      setState(() {
        result = res;
        _txChildren = txChildren;
        _txAllEdges = txAllEdges;
        _scheduleEdges = schEdges;

        _origChildren = origChildren;
        _origAllEdges = origAllEdges;

        currentRound = -1;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("錯誤：$e")),
      );
    }
  }

  void _resetAnimation() {
    _timer?.cancel();
    setState(() => currentRound = -1);
  }

  void _nextStep() {
    if (result == null) return;
    setState(() {
      if (currentRound + 1 < _scheduleEdges.length) currentRound++;
    });
  }

  void _playAnimation() {
    if (result == null) return;
    if (_timer?.isActive == true) return; // 防止重複啟動
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (currentRound + 1 >= _scheduleEdges.length) {
        t.cancel();
        return;
      }
      setState(() => currentRound++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final res = result;

    final totalRounds = _scheduleEdges.length;
    final atEnd = totalRounds == 0 || currentRound >= totalRounds - 1;

    return Scaffold(
      appBar: AppBar(title: const Text("File Broadcast")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // 輸入區
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: nController,
                    decoration: const InputDecoration(labelText: "節點數 n"),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: rootController,
                    decoration: const InputDecoration(labelText: "Root 節點"),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: kController,
                    decoration: const InputDecoration(labelText: "k（允許的最大 hop）"),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: edgesController,
              decoration: const InputDecoration(
                labelText: "邊 (每行兩個數字，例如: 1 2)",
              ),
              keyboardType: TextInputType.multiline,
              maxLines: null,  // 依內容自動增高，無內部滾動
              minLines: 1,     // 至少一行
              style: const TextStyle(fontFamily: 'RobotoMono'),  // 等寬字更好對齊
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                ElevatedButton(
                  onPressed: runSolve,
                  child: const Text("計算最佳傳送方式"),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 輸出資訊
            if (res != null) ...[
              Text("參數：n=${res.n}, root=${res.root}, k=${res.k}"),
              const SizedBox(height: 8),
              Text("最佳完成回合數：${res.minRounds}"),
              const SizedBox(height: 8),
              const Text("來源指派（顯示為：節點 v <- 來源 (d-hop)）"),
              for (int i = 1; i <= res.n; i++)
                if (i != res.root)
                  Text("節點 $i <- ${res.propagation[i]!.src} (${res.propagation[i]!.hop}-hop)"),
              const SizedBox(height: 8),
              const Text("傳播時間表："),
              for (int r = 0; r < res.schedule.length; r++)
                Text("Round ${r + 1}: ${res.schedule[r].join(', ')}"),
              const SizedBox(height: 12),

              // 控制列（圖的上方）
              ControlBar(
                hasSchedule: _scheduleEdges.isNotEmpty,
                atEnd: atEnd,
                onPlay: _playAnimation,
                onNext: _nextStep,
                onReset: _resetAnimation,
                currentRound: currentRound,
                totalRounds: totalRounds,
              ),
              const SizedBox(height: 12),

              // 左原始樹 / 右 1-hop 傳送樹
              SizedBox(
                height: 520,
                child: Row(
                  children: [
                    // 左：原始樹
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              "原始樹",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: CustomPaint(
                                painter: PropagationPainter(
                                  n: res.n,
                                  root: res.root,
                                  children: _origChildren,
                                  allEdges: _origAllEdges,
                                  scheduleEdges: _scheduleEdges,
                                  currentRound: currentRound,
                                  drawVirtualArcForNonEdge: true, // 畫跨層弧線
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // 右：壓成 1-hop 的傳送樹
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              "壓成 1-hop 的傳送樹",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: CustomPaint(
                                painter: PropagationPainter(
                                  n: res.n,
                                  root: res.root,
                                  children: _txChildren,
                                  allEdges: _txAllEdges,
                                  scheduleEdges: _scheduleEdges,
                                  currentRound: currentRound,
                                  drawVirtualArcForNonEdge: false, // 不需要弧線
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
