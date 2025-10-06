class PropagationEntry {
  final int src;      // 來源節點
  final int hop;      // 距離 d-hop (d >= 1)
  PropagationEntry({required this.src, required this.hop});
}

class SolveResult {
  final int n;
  final int root;
  final int k;
  final int minRounds;
  final List<PropagationEntry?> propagation; // v != root 才有
  final List<List<String>> schedule;         // 每輪 "u -> v"
  SolveResult({
    required this.n,
    required this.root,
    required this.k,
    required this.minRounds,
    required this.propagation,
    required this.schedule,
  });
}

/// 一條有向邊 (u -> v)，避免和 Flutter Edge 衝突，取名 EdgeUV
class EdgeUV {
  final int u;
  final int v;
  const EdgeUV(this.u, this.v);
  @override
  bool operator ==(Object other) => other is EdgeUV && other.u == u && other.v == v;
  @override
  int get hashCode => Object.hash(u, v);
}
