import '../solver/models.dart';

Map<int, List<int>> buildRootedChildrenFromEdges(
  int n,
  int root,
  List<List<int>> edges,
) {
  final adj = List.generate(n + 1, (_) => <int>[]);
  final seen = <String>{};
  for (final e in edges) {
    int u = e[0], v = e[1];
    if (u == v) continue; 
    final key = (u < v) ? "$u-$v" : "$v-$u";
    if (seen.add(key)) {
      adj[u].add(v);
      adj[v].add(u);
    }
  }
  final parent = List.filled(n + 1, 0);
  final q = <int>[root];
  parent[root] = -1;
  for (int i = 0; i < q.length; i++) {
    final u = q[i];
    for (final v in adj[u]) {
      if (parent[v] == 0) {
        parent[v] = u;
        q.add(v);
      }
    }
  }
  final children = <int, List<int>>{};
  for (int v = 1; v <= n; v++) {
    if (v == root) continue;
    final p = parent[v];
    if (p > 0) {
      children.putIfAbsent(p, () => <int>[]).add(v);
    }
  }
  return children;
}

Set<EdgeUV> edgesFromChildren(Map<int, List<int>> children) {
  final s = <EdgeUV>{};
  children.forEach((u, kids) {
    for (final v in kids) {
      s.add(EdgeUV(u, v));
    }
  });
  return s;
}
