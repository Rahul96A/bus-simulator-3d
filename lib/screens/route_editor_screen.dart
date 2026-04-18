import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';

/// Minimal in-app route authoring tool.
///
/// Tap an empty area to add a path point (road). Tap an existing point to
/// select it (it can be dragged). Use the toolbar to switch to stop / sign
/// / obstacle tools — those attach to the nearest path segment.
///
/// The output is a JSON blob identical to `assets/routes/route_01.json`;
/// Copy it to the clipboard with the top-right button and drop it into the
/// assets folder.
class RouteEditorScreen extends StatefulWidget {
  const RouteEditorScreen({super.key});

  @override
  State<RouteEditorScreen> createState() => _RouteEditorScreenState();
}

enum _Tool { path, stop, sign, obstacle }

class _PathPoint {
  _PathPoint(this.pos);
  Offset pos;
}

class _Stop {
  _Stop({required this.t, required this.name, required this.passengers});
  double t;
  String name;
  int passengers;
}

class _Sign {
  _Sign({required this.t, required this.type});
  double t;
  String type; // speed30/speed50/speed80/stop/yield/busStop
}

class _Obstacle {
  _Obstacle({required this.t, required this.type, required this.offset});
  double t;
  String type; // cone/barrel/barrier
  double offset;
}

class _RouteEditorScreenState extends State<RouteEditorScreen> {
  final List<_PathPoint> _path = [];
  final List<_Stop> _stops = [];
  final List<_Sign> _signs = [];
  final List<_Obstacle> _obstacles = [];
  double _roadWidth = 8;

  _Tool _tool = _Tool.path;
  int? _selected; // index into _path

  String _routeName = 'New Route';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D10),
      body: SafeArea(
        child: Column(
          children: [
            _buildToolbar(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => _handleTap(d.localPosition, constraints),
                    onPanUpdate: (d) => _handleDrag(d, constraints),
                    child: CustomPaint(
                      painter: _EditorPainter(
                        path: _path,
                        stops: _stops,
                        signs: _signs,
                        obstacles: _obstacles,
                        roadWidth: _roadWidth,
                        selected: _selected,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  );
                },
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Toolbar
  // ---------------------------------------------------------------------
  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.black54,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          SizedBox(
            width: 240,
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Route name',
                hintStyle: TextStyle(color: Colors.white38),
                border: InputBorder.none,
              ),
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700),
              onChanged: (v) => _routeName = v,
            ),
          ),
          const SizedBox(width: 16),
          _toolChip('Path', Icons.timeline_rounded, _Tool.path),
          _toolChip('Stop', Icons.place_rounded, _Tool.stop),
          _toolChip('Sign', Icons.report_rounded, _Tool.sign),
          _toolChip('Obstacle', Icons.warning_rounded, _Tool.obstacle),
          const Spacer(),
          Text('Road width: ${_roadWidth.toStringAsFixed(1)}m',
              style: const TextStyle(color: Colors.white70)),
          SizedBox(
            width: 160,
            child: Slider(
              value: _roadWidth,
              min: 4,
              max: 14,
              onChanged: (v) => setState(() => _roadWidth = v),
              activeColor: AppTheme.accent,
            ),
          ),
          TextButton.icon(
            icon: const Icon(Icons.delete_outline_rounded,
                color: Colors.white70),
            label: const Text('Clear',
                style: TextStyle(color: Colors.white70)),
            onPressed: _confirmClear,
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.black,
            ),
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy JSON'),
            onPressed: _copyJson,
          ),
        ],
      ),
    );
  }

  Widget _toolChip(String label, IconData icon, _Tool tool) {
    final selected = _tool == tool;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => setState(() {
          _tool = tool;
          _selected = null;
        }),
        avatar: Icon(icon,
            color: selected ? Colors.black : Colors.white70, size: 16),
        label: Text(label,
            style: TextStyle(
                color: selected ? Colors.black : Colors.white70,
                fontWeight: FontWeight.w700)),
        selectedColor: AppTheme.accent,
        backgroundColor: Colors.white12,
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Footer — summary counters
  // ---------------------------------------------------------------------
  Widget _buildFooter() {
    String activeToolHelp() => switch (_tool) {
          _Tool.path =>
            'Tap empty space → add path point. Tap a point → select & drag. Double-tap to delete.',
          _Tool.stop =>
            'Tap near the path to drop a bus stop.',
          _Tool.sign =>
            'Tap near the path to place a traffic sign.',
          _Tool.obstacle =>
            'Tap near the path to drop an obstacle.',
        };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Colors.black87,
      child: Row(
        children: [
          _stat('Points', _path.length),
          _stat('Stops', _stops.length),
          _stat('Signs', _signs.length),
          _stat('Obstacles', _obstacles.length),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              activeToolHelp(),
              style:
                  const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String k, int v) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Text(k,
                style:
                    const TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(width: 4),
            Text(v.toString(),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      );

  // ---------------------------------------------------------------------
  // Interaction
  // ---------------------------------------------------------------------
  void _handleTap(Offset pos, BoxConstraints c) {
    switch (_tool) {
      case _Tool.path:
        final hit = _hitTestPoint(pos);
        if (hit != null) {
          setState(() => _selected = hit);
        } else {
          setState(() {
            _path.add(_PathPoint(pos));
            _selected = _path.length - 1;
          });
        }
        break;
      case _Tool.stop:
        _addAlongPath(pos, (t) {
          _stops.add(_Stop(t: t, name: 'Stop ${_stops.length + 1}', passengers: 3));
        });
        break;
      case _Tool.sign:
        _addAlongPath(pos, (t) {
          _signs.add(_Sign(t: t, type: 'speed50'));
        });
        break;
      case _Tool.obstacle:
        _addAlongPath(pos, (t) {
          _obstacles.add(_Obstacle(t: t, type: 'cone', offset: 0));
        });
        break;
    }
  }

  void _handleDrag(DragUpdateDetails d, BoxConstraints c) {
    if (_tool != _Tool.path || _selected == null) return;
    if (_selected! >= _path.length) return;
    setState(() => _path[_selected!].pos += d.delta);
  }

  int? _hitTestPoint(Offset pos) {
    for (var i = 0; i < _path.length; i++) {
      if ((_path[i].pos - pos).distance < 12) return i;
    }
    return null;
  }

  void _addAlongPath(Offset pos, void Function(double t) add) {
    if (_path.length < 2) {
      _toast('Draw at least two path points first');
      return;
    }
    final t = _closestTOnPath(pos);
    setState(() => add(t));
  }

  double _closestTOnPath(Offset pos) {
    final offsets = _path.map((p) => p.pos).toList();
    final lengths = <double>[];
    var total = 0.0;
    for (var i = 0; i < offsets.length - 1; i++) {
      final len = (offsets[i + 1] - offsets[i]).distance;
      lengths.add(len);
      total += len;
    }
    double bestT = 0;
    double bestDist = double.infinity;
    var accum = 0.0;
    for (var i = 0; i < lengths.length; i++) {
      final segT = _projectOnSegment(offsets[i], offsets[i + 1], pos);
      final p = Offset.lerp(offsets[i], offsets[i + 1], segT)!;
      final d = (p - pos).distance;
      if (d < bestDist) {
        bestDist = d;
        bestT = total == 0 ? 0 : (accum + lengths[i] * segT) / total;
      }
      accum += lengths[i];
    }
    return bestT.clamp(0.0, 1.0);
  }

  double _projectOnSegment(Offset a, Offset b, Offset p) {
    final ab = b - a;
    final t = ((p - a).dx * ab.dx + (p - a).dy * ab.dy) /
        (ab.distanceSquared == 0 ? 1 : ab.distanceSquared);
    return t.clamp(0.0, 1.0);
  }

  // ---------------------------------------------------------------------
  // Clear / export
  // ---------------------------------------------------------------------
  void _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.panel,
        title: const Text('Clear the canvas?',
            style: TextStyle(color: Colors.white)),
        content: const Text('All points, stops, signs, obstacles will be deleted.',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      setState(() {
        _path.clear();
        _stops.clear();
        _signs.clear();
        _obstacles.clear();
        _selected = null;
      });
    }
  }

  void _copyJson() async {
    if (_path.length < 2) {
      _toast('Draw a path first');
      return;
    }
    // Canvas pixels → world meters; we arbitrarily pick 1 canvas pixel = 0.25m
    // so editors scale reasonably. Adjust to taste.
    const double scale = 0.25;
    final first = _path.first.pos;
    List<List<double>> mapped = _path
        .map((p) => [
              ((p.pos.dx - first.dx) * scale).toDouble(),
              ((p.pos.dy - first.dy) * scale).toDouble(),
            ])
        .toList();

    final blob = {
      'name': _routeName,
      'spawn': [0, 0],
      'width': _roadWidth,
      'path': mapped,
      'stops': _stops
          .map((s) => {
                'name': s.name,
                'at': double.parse(s.t.toStringAsFixed(3)),
                'passengers': s.passengers,
              })
          .toList(),
      'signs': _signs
          .map((s) =>
              {'type': s.type, 'at': double.parse(s.t.toStringAsFixed(3))})
          .toList(),
      'obstacles': _obstacles
          .map((o) => {
                'type': o.type,
                'at': double.parse(o.t.toStringAsFixed(3)),
                'offset': o.offset,
              })
          .toList(),
    };

    final text = const JsonEncoder.withIndent('  ').convert(blob);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _toast('Route JSON copied to clipboard');
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(milliseconds: 900)),
    );
  }
}

// ---------------------------------------------------------------------
// Custom painter — the drawable canvas
// ---------------------------------------------------------------------
class _EditorPainter extends CustomPainter {
  _EditorPainter({
    required this.path,
    required this.stops,
    required this.signs,
    required this.obstacles,
    required this.roadWidth,
    required this.selected,
  });

  final List<_PathPoint> path;
  final List<_Stop> stops;
  final List<_Sign> signs;
  final List<_Obstacle> obstacles;
  final double roadWidth;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    // Grid background
    final gridPaint = Paint()..color = Colors.white.withOpacity(0.04);
    for (double x = 0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Road segments
    if (path.length >= 2) {
      final roadPaint = Paint()
        ..color = const Color(0xFF2B2F36)
        ..strokeWidth = roadWidth * 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < path.length - 1; i++) {
        canvas.drawLine(path[i].pos, path[i + 1].pos, roadPaint);
      }

      // Centre dashed line
      final dashPaint = Paint()
        ..color = const Color(0xFFE8C547)
        ..strokeWidth = 2;
      for (var i = 0; i < path.length - 1; i++) {
        _drawDashedLine(canvas, path[i].pos, path[i + 1].pos, dashPaint);
      }
    }

    // Path handles
    for (var i = 0; i < path.length; i++) {
      final isSel = i == selected;
      canvas.drawCircle(
        path[i].pos,
        isSel ? 10 : 6,
        Paint()..color = isSel ? AppTheme.accent : Colors.white70,
      );
      if (isSel) {
        canvas.drawCircle(
          path[i].pos,
          14,
          Paint()
            ..color = AppTheme.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }

    // Stops
    for (final s in stops) {
      final p = _sample(s.t);
      if (p == null) continue;
      canvas.drawCircle(
        p,
        14,
        Paint()..color = AppTheme.success.withOpacity(0.3),
      );
      canvas.drawCircle(
        p,
        8,
        Paint()..color = AppTheme.success,
      );
      _drawLabel(canvas, s.name, p + const Offset(12, -10));
    }

    // Signs
    for (final s in signs) {
      final p = _sample(s.t);
      if (p == null) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: p, width: 22, height: 22),
          const Radius.circular(4),
        ),
        Paint()..color = Colors.white,
      );
      _drawLabel(canvas, s.type, p + const Offset(12, -10));
    }

    // Obstacles
    for (final o in obstacles) {
      final p = _sample(o.t);
      if (p == null) continue;
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy - 10)
          ..lineTo(p.dx + 10, p.dy + 7)
          ..lineTo(p.dx - 10, p.dy + 7)
          ..close(),
        Paint()..color = const Color(0xFFFF7043),
      );
      _drawLabel(canvas, o.type, p + const Offset(12, -10));
    }
  }

  Offset? _sample(double t) {
    if (path.length < 2) return null;
    final lengths = <double>[];
    var total = 0.0;
    for (var i = 0; i < path.length - 1; i++) {
      final len = (path[i + 1].pos - path[i].pos).distance;
      lengths.add(len);
      total += len;
    }
    final target = total * t;
    var accum = 0.0;
    for (var i = 0; i < lengths.length; i++) {
      if (accum + lengths[i] >= target) {
        final local = (target - accum) / (lengths[i] == 0 ? 1 : lengths[i]);
        return Offset.lerp(path[i].pos, path[i + 1].pos, local);
      }
      accum += lengths[i];
    }
    return path.last.pos;
  }

  void _drawLabel(Canvas canvas, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(at.dx - 2, at.dy - 2, tp.width + 4, tp.height + 2),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.black54,
    );
    tp.paint(canvas, at);
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dashLen = 6.0;
    const gap = 5.0;
    final total = (b - a).distance;
    if (total == 0) return;
    final dir = (b - a) / total;
    double covered = 0;
    while (covered < total) {
      final start = a + dir * covered;
      final end = a + dir * math.min(covered + dashLen, total);
      canvas.drawLine(start, end, paint);
      covered += dashLen + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _EditorPainter old) => true;
}
