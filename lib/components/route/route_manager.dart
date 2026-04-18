import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/game_providers.dart';
import 'obstacle.dart';
import 'road_segment.dart';
import 'stop_marker.dart';
import 'traffic_sign.dart';

/// Top-level container for everything that makes up the world: road, stops,
/// signs, obstacles. Loads a JSON route definition from `assets/routes/` or
/// generates a procedural fallback.
class RouteManager extends Component {
  RouteManager({required this.ref});
  final WidgetRef ref;

  final math.Random _rng = math.Random(42);

  /// Ordered list of stops along the route.
  final List<StopMarker> stops = [];
  final List<RoadSegment> _segments = [];
  final List<Obstacle> _obstacles = [];
  final List<TrafficSign> _signs = [];

  Vector2 spawnPoint = Vector2.zero();
  String firstStopName = 'Central Station';
  int totalPassengers = 0;

  int _currentStopIndex = 0;

  @override
  Future<void> onLoad() async {
    await _loadRoute();
  }

  Future<void> reset() async {
    removeAll([...stops, ..._segments, ..._obstacles, ..._signs]);
    stops.clear();
    _segments.clear();
    _obstacles.clear();
    _signs.clear();
    _currentStopIndex = 0;
    await _loadRoute();
  }

  Future<void> _loadRoute() async {
    try {
      final raw = await rootBundle.loadString('assets/routes/route_01.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      await _buildFromJson(json);
    } catch (_) {
      // Procedural fallback so the game always boots.
      await _buildProcedural();
    }
  }

  // ---------------------------------------------------------------------
  // JSON format (see assets/routes/route_01.json):
  //
  //   {
  //     "name": "Downtown Loop",
  //     "spawn": [0, 0],
  //     "path": [[0,0], [50,0], [100, 10], ...],
  //     "width": 8,
  //     "stops": [
  //       {"name": "Central", "at": 1, "passengers": 5}
  //     ],
  //     "signs": [{"type": "speed50", "at": 0.3}],
  //     "obstacles": [{"type": "cone", "at": 0.5, "offset": 2}]
  //   }
  // ---------------------------------------------------------------------
  Future<void> _buildFromJson(Map<String, dynamic> json) async {
    final pathRaw = (json['path'] as List).cast<List<dynamic>>();
    final path = pathRaw
        .map((p) => Vector2((p[0] as num).toDouble(), (p[1] as num).toDouble()))
        .toList();
    final width = (json['width'] as num?)?.toDouble() ?? 8;

    spawnPoint = path.isNotEmpty ? path.first.clone() : Vector2.zero();

    // Road segments: connect consecutive path points.
    for (var i = 0; i < path.length - 1; i++) {
      final segment = RoadSegment(start: path[i], end: path[i + 1], width: width);
      _segments.add(segment);
      await add(segment);
    }

    // Stops.
    final stopList = (json['stops'] as List? ?? []).cast<Map<String, dynamic>>();
    for (final s in stopList) {
      final t = (s['at'] as num).toDouble().clamp(0.0, 1.0);
      final pos = _samplePath(path, t);
      final passengers = (s['passengers'] as num? ?? 3).toInt();
      totalPassengers += passengers;
      final stop = StopMarker(
        position: pos,
        name: s['name'] as String? ?? 'Stop',
        passengers: passengers,
        onBusEnter: _onReachedStop,
      );
      stops.add(stop);
      await add(stop);
    }
    if (stops.isNotEmpty) firstStopName = stops.first.name;

    // Signs.
    final signList = (json['signs'] as List? ?? []).cast<Map<String, dynamic>>();
    for (final s in signList) {
      final t = (s['at'] as num).toDouble().clamp(0.0, 1.0);
      final pos = _samplePath(path, t);
      final sign = TrafficSign(
        position: pos + Vector2(0, -width / 2 - 1),
        type: TrafficSignType.values.firstWhere(
          (e) => e.name == (s['type'] as String? ?? 'speed50'),
          orElse: () => TrafficSignType.speed50,
        ),
      );
      _signs.add(sign);
      await add(sign);
    }

    // Obstacles.
    final obsList =
        (json['obstacles'] as List? ?? []).cast<Map<String, dynamic>>();
    for (final o in obsList) {
      final t = (o['at'] as num).toDouble().clamp(0.0, 1.0);
      final offset = (o['offset'] as num? ?? 0).toDouble();
      final pos = _samplePath(path, t);
      final obs = Obstacle(
        position: pos + Vector2(0, offset),
        type: ObstacleType.values.firstWhere(
          (e) => e.name == (o['type'] as String? ?? 'cone'),
          orElse: () => ObstacleType.cone,
        ),
      );
      _obstacles.add(obs);
      await add(obs);
    }
  }

  Future<void> _buildProcedural() async {
    spawnPoint = Vector2.zero();

    // A gentle, long S-curve.
    final path = <Vector2>[];
    for (var i = 0; i < 40; i++) {
      final x = i * 20.0;
      final y = math.sin(i * 0.35) * 12.0;
      path.add(Vector2(x, y));
    }

    for (var i = 0; i < path.length - 1; i++) {
      final segment = RoadSegment(start: path[i], end: path[i + 1], width: 8);
      _segments.add(segment);
      await add(segment);
    }

    // Three stops at 25/55/90%.
    const stopData = [
      ('Riverside', 0.25, 4),
      ('Market Square', 0.55, 6),
      ('University', 0.90, 3),
    ];
    for (final (name, t, passengers) in stopData) {
      final pos = _samplePath(path, t);
      totalPassengers += passengers;
      final stop = StopMarker(
        position: pos,
        name: name,
        passengers: passengers,
        onBusEnter: _onReachedStop,
      );
      stops.add(stop);
      await add(stop);
    }
    firstStopName = stops.first.name;

    // Scatter a few obstacles along the route.
    for (var i = 0; i < 8; i++) {
      final t = _rng.nextDouble() * 0.9 + 0.05;
      final pos = _samplePath(path, t);
      final obs = Obstacle(
        position: pos + Vector2(0, (_rng.nextDouble() * 6) - 3),
        type: _rng.nextBool() ? ObstacleType.cone : ObstacleType.barrel,
      );
      _obstacles.add(obs);
      await add(obs);
    }

    // A couple of signs.
    _signs.addAll([
      TrafficSign(
        position: _samplePath(path, 0.1) + Vector2(0, -5),
        type: TrafficSignType.speed50,
      ),
      TrafficSign(
        position: _samplePath(path, 0.4) + Vector2(0, -5),
        type: TrafficSignType.busStop,
      ),
    ]);
    for (final s in _signs) {
      await add(s);
    }
  }

  /// Linearly samples a polyline by normalized length `t` in [0,1].
  Vector2 _samplePath(List<Vector2> path, double t) {
    if (path.length < 2) return path.first.clone();
    final lengths = <double>[];
    var total = 0.0;
    for (var i = 0; i < path.length - 1; i++) {
      final len = path[i].distanceTo(path[i + 1]);
      lengths.add(len);
      total += len;
    }
    final target = total * t;
    var accum = 0.0;
    for (var i = 0; i < lengths.length; i++) {
      if (accum + lengths[i] >= target) {
        final local = (target - accum) / lengths[i];
        return path[i] + (path[i + 1] - path[i]) * local;
      }
      accum += lengths[i];
    }
    return path.last.clone();
  }

  void _onReachedStop(StopMarker stop) {
    if (_currentStopIndex >= stops.length) return;
    if (stops[_currentStopIndex] != stop) return;

    final notifier = ref.read(gameStateProvider.notifier);
    notifier.boardPassengers(stop.passengers);
    notifier.awardScore(50 + stop.passengers * 10);

    _currentStopIndex++;
    final nextName = _currentStopIndex < stops.length
        ? stops[_currentStopIndex].name
        : 'Terminus';
    notifier.arriveAtStop(stop.name, nextStop: nextName);

    if (_currentStopIndex >= stops.length) {
      notifier.endRun(crashed: false);
    }
  }
}
