import 'models.dart';

class Solver {
  final int n;
  final int root;
  final int k;
  final List<List<int>> adj;

  late List<int> _parent;
  late List<int> _depth;

  Solver(this.n, this.root, List<List<int>> edges, {this.k = 1})
      : adj = List.generate(n + 1, (_) => []) {
    for (var e in edges) {
      final u = e[0], v = e[1];
      adj[u].add(v);
      adj[v].add(u);
    }
    _parent = List.filled(n + 1, 0);
    _depth = List.filled(n + 1, 0);
    _dfsBuild(root, 0, 0);
  }

  void _dfsBuild(int u, int p, int d) {
    _parent[u] = p;
    _depth[u] = d;
    for (final v in adj[u]) {
      if (v != p) _dfsBuild(v, u, d + 1);
    }
  }

  // 向上取得第 d 層祖先（d >= 1）
  int _ancestor(int v, int d) {
    int cur = v;
    for (int i = 0; i < d; i++) {
      cur = _parent[cur];
      if (cur == 0) return 0;
    }
    return cur;
  }

  SolveResult solve() {
    final nodes = <int>[];
    for (int v = 1; v <= n; v++) {
      if (v != root) nodes.add(v);
    }

    final src = List.filled(n + 1, 0);
    final hop = List.filled(n + 1, 0);

    int? bestT;
    List<int>? bestSrc;
    List<int>? bestHop;
    List<List<int>>? bestOrder;

    void dfsEnum(int idx) {
      if (idx == nodes.length) {
        final comp = _computeTandOrder(src);
        final T = comp.$1;
        final orderChildren = comp.$3;
        final tRoot = T[root];
        if (bestT == null || tRoot < bestT!) {
          bestT = tRoot;
          bestSrc = List<int>.from(src);
          bestHop = List<int>.from(hop);
          bestOrder = orderChildren;
        }
        return;
      }
      final v = nodes[idx];
      final maxD = _depth[v] < k ? _depth[v] : k;
      if (maxD <= 0) {
        src[v] = _parent[v];
        hop[v] = 1;
        dfsEnum(idx + 1);
        return;
      }
      for (int d = 1; d <= maxD; d++) {
        final a = _ancestor(v, d);
        if (a == 0) continue;
        src[v] = a;
        hop[v] = d;
        dfsEnum(idx + 1);
      }
    }

    dfsEnum(0);

    final schedule = _buildSchedule(bestOrder!, bestSrc!);

    final prop = List<PropagationEntry?>.filled(n + 1, null);
    for (int v = 1; v <= n; v++) {
      if (v == root) continue;
      prop[v] = PropagationEntry(src: bestSrc![v], hop: bestHop![v]);
    }

    return SolveResult(
      n: n,
      root: root,
      k: k,
      minRounds: bestT!,
      propagation: prop,
      schedule: schedule,
    );
  }

  // 回傳 (T, txChildren, orderChildren)
  (List<int>, List<List<int>>, List<List<int>>) _computeTandOrder(List<int> src) {
    final txChildren = List.generate(n + 1, (_) => <int>[]);
    for (int v = 1; v <= n; v++) {
      if (v == root) continue;
      final u = src[v];
      if (u != 0) txChildren[u].add(v);
    }

    final T = List.filled(n + 1, 0);
    final orderChildren = List.generate(n + 1, (_) => <int>[]);

    final topo = <int>[];
    void dfs(int u) {
      for (final v in txChildren[u]) {
        dfs(v);
      }
      topo.add(u);
    }
    dfs(root);

    for (final u in topo) {
      final kids = txChildren[u];
      if (kids.isEmpty) {
        T[u] = 0;
        orderChildren[u] = const <int>[];
      } else {
        kids.sort((a, b) => a.compareTo(b)); // 固定性
        final ord = List<int>.from(kids)
          ..sort((a, b) {
            final tb = T[b], ta = T[a];
            if (tb != ta) return tb.compareTo(ta); // T 大者優先
            return a.compareTo(b);                  // tie-break
          });

        int best = 0;
        for (int i = 0; i < ord.length; i++) {
          final v = ord[i];
          final cand = T[v] + (i + 1); // 第 i 個要等 i+1 輪
          if (cand > best) best = cand;
        }
        T[u] = best;
        orderChildren[u] = ord;
      }
    }

    return (T, txChildren, orderChildren);
  }

  // 依最佳本地順序模擬逐回合排程（收到隔輪才能傳，每輪每點最多一次）
  List<List<String>> _buildSchedule(List<List<int>> orderChildren, List<int> src) {
    final rounds = <List<String>>[];
    final hasFile = List.filled(n + 1, false);
    hasFile[root] = true;

    final txChildren = List.generate(n + 1, (_) => <int>[]);
    for (int v = 1; v <= n; v++) {
      if (v == root) continue;
      txChildren[src[v]].add(v);
    }

    final nextIndex = List.filled(n + 1, 0);
    var ready = <int>[root];

    while (true) {
      final nextRoundPairs = <String>[];
      final newReady = <int>[];

      for (final u in ready) {
        final ord = orderChildren[u];
        int i = nextIndex[u];
        while (i < ord.length && hasFile[ord[i]]) {
          i++;
        }
        nextIndex[u] = i;
        if (i < ord.length) {
          final v = ord[i];
          nextRoundPairs.add("$u -> $v");
          newReady.add(v);
          hasFile[v] = true;
          nextIndex[u] = i + 1;
        }
      }

      if (nextRoundPairs.isEmpty) break;
      rounds.add(nextRoundPairs);
      ready = List<int>.from(ready)..addAll(newReady);
    }

    return rounds;
  }
}
