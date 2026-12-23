import 'dart:math' as math;

import 'geo.dart';

/// A small street graph over central Damascus that simulated rides follow.
///
/// Node positions are close to the real squares they are named after, but
/// the links between them are straight-ish segments, not surveyed roads.
class CityGraph {
  CityGraph._(this.nodes, this.names, this.adjacency, this._edgeShapes);

  final List<LatLngD> nodes;
  final List<String> names;
  final Map<int, List<int>> adjacency;
  final Map<String, List<LatLngD>> _edgeShapes;

  static final CityGraph damascus = _build();

  static const LatLngD center = LatLngD(33.5128, 36.2885);

  static CityGraph _build() {
    const raw = <(String, double, double)>[
      ('Umayyad Square', 33.5136, 36.2765), // 0
      ('Tishreen Park', 33.5196, 36.2737), // 1
      ('Al Malki', 33.5232, 36.2808), // 2
      ('Abu Rummaneh', 33.5185, 36.2862), // 3
      ('Shaalan', 33.5165, 36.2930), // 4
      ('Salhiyeh', 33.5205, 36.2960), // 5
      ('Marjeh', 33.5118, 36.3005), // 6
      ('Al Hamidiyah', 33.5110, 36.3043), // 7
      ('Umayyad Mosque', 33.5115, 36.3067), // 8
      ('Bab Touma', 33.5136, 36.3166), // 9
      ('Baramkeh', 33.5077, 36.2915), // 10
      ('Damascus University', 33.5110, 36.2880), // 11
      ('Mezzeh Autostrad', 33.5045, 36.2640), // 12
      ('Mezzeh West', 33.5000, 36.2480), // 13
      ('Kafr Sousa', 33.4975, 36.2760), // 14
      ('Al Midan', 33.4960, 36.2990), // 15
      ('Hijaz Station', 33.5098, 36.2950), // 16
      ('Al Rawda', 33.5205, 36.2905), // 17
    ];
    const edges = <(int, int)>[
      (0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (2, 17), (17, 5), (3, 17),
      (4, 16), (16, 6), (6, 7), (7, 8), (8, 9), (0, 11), (11, 10),
      (10, 16), (11, 3), (0, 12), (12, 13), (12, 14), (14, 15), (15, 10),
      (14, 10), (15, 6), (5, 6),
    ];
    final nodes = [for (final r in raw) LatLngD(r.$2, r.$3)];
    final names = [for (final r in raw) r.$1];
    final adj = <int, List<int>>{};
    final shapes = <String, List<LatLngD>>{};
    final rnd = math.Random(7);
    for (final e in edges) {
      adj.putIfAbsent(e.$1, () => []).add(e.$2);
      adj.putIfAbsent(e.$2, () => []).add(e.$1);
      final a = nodes[e.$1], b = nodes[e.$2];
      // a gentle bend in the middle so segments do not look ruler-drawn
      final len = Geo.distanceM(a, b);
      final brg = Geo.bearing(a, b);
      final mid = Geo.offset(Geo.lerp(a, b, 0.5),
          (rnd.nextDouble() - 0.5) * len * 0.12, brg + 90);
      final pts = <LatLngD>[];
      const steps = 8;
      for (var s = 0; s <= steps; s++) {
        final t = s / steps;
        // quadratic bezier a -> mid -> b
        final u = 1 - t;
        pts.add(LatLngD(
          u * u * a.lat + 2 * u * t * mid.lat + t * t * b.lat,
          u * u * a.lng + 2 * u * t * mid.lng + t * t * b.lng,
        ));
      }
      shapes['${e.$1}-${e.$2}'] = pts;
      shapes['${e.$2}-${e.$1}'] = pts.reversed.toList();
    }
    return CityGraph._(nodes, names, adj, shapes);
  }

  List<LatLngD> edgeShape(int a, int b) => _edgeShapes['$a-$b']!;

  int nearestNode(LatLngD p) {
    var best = 0;
    var bestD = double.infinity;
    for (var i = 0; i < nodes.length; i++) {
      final d = Geo.distanceM(p, nodes[i]);
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  /// Picks the next node, avoiding an immediate U-turn when possible.
  int nextNode(int current, int? previous, math.Random rnd) {
    final options = [...?adjacency[current]];
    if (options.length > 1 && previous != null) options.remove(previous);
    return options[rnd.nextInt(options.length)];
  }

  /// A random parking spot near a node, a few metres off the street.
  LatLngD spotNear(int node, math.Random rnd) => Geo.offset(
      nodes[node], 20 + rnd.nextDouble() * 140, rnd.nextDouble() * 360);
}

/// A position moving along the graph.
class RouteCursor {
  RouteCursor(this.graph, this.from, this.to, this.rnd)
      : _shape = graph.edgeShape(from, to);

  final CityGraph graph;
  int from;
  int to;
  int? _prev;
  final math.Random rnd;
  List<LatLngD> _shape;
  int _seg = 0;
  double _segT = 0;

  LatLngD get position {
    final a = _shape[_seg];
    final b = _shape[math.min(_seg + 1, _shape.length - 1)];
    return Geo.lerp(a, b, _segT);
  }

  double get heading {
    final a = _shape[_seg];
    final b = _shape[math.min(_seg + 1, _shape.length - 1)];
    return Geo.bearing(a, b);
  }

  /// How sharp the coming turn is, 0 (straight) to 1 (U-turn), and how far
  /// away it is in metres.
  (double sharpness, double distanceM) upcomingTurn() {
    final pos = position;
    var dist = Geo.distanceM(pos, _shape.last);
    final next = graph.adjacency[to]!;
    // look at the likely next edge
    final candidate = next.firstWhere((n) => n != from, orElse: () => from);
    final h1 = Geo.bearing(_shape[_shape.length - 2], _shape.last);
    final nextShape = graph.edgeShape(to, candidate);
    final h2 = Geo.bearing(nextShape.first, nextShape[1]);
    final sharp = (Geo.angleDiff(h1, h2).abs() / 180).clamp(0.0, 1.0);
    if (dist.isNaN) dist = 0;
    return (sharp, dist);
  }

  /// Moves [metres] forward and returns true when a node was passed.
  bool advance(double metres) {
    var passedNode = false;
    var left = metres;
    while (left > 0) {
      final a = _shape[_seg];
      final b = _shape[math.min(_seg + 1, _shape.length - 1)];
      final segLen = math.max(Geo.distanceM(a, b), 0.01);
      final remaining = segLen * (1 - _segT);
      if (left < remaining) {
        _segT += left / segLen;
        left = 0;
      } else {
        left -= remaining;
        _seg++;
        _segT = 0;
        if (_seg >= _shape.length - 1) {
          // arrived at node "to"
          final next = graph.nextNode(to, from, rnd);
          _prev = from;
          from = to;
          to = next;
          _shape = graph.edgeShape(from, to);
          _seg = 0;
          passedNode = true;
        }
      }
    }
    return passedNode;
  }

  int? get previousNode => _prev;
}
