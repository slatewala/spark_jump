import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:audioplayers/audioplayers.dart';

void main() => runApp(const SparkJumpApp());

class SparkJumpApp extends StatelessWidget {
  const SparkJumpApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Spark Jump',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true),
        home: const GamePage(),
      );
}

class Node {
  Offset p;
  bool isGround = false;
  Node(this.p);
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});
  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  final _sfx = AudioPlayer();
  final _rng = Random();
  List<Node> _nodes = [];
  Map<int, List<int>> _edges = {};
  int _start = 0;
  int _ground = 0;
  int _current = 0;
  // animation: spark moving along edge from current to chosen next
  int? _movingTo;
  double _moveProgress = 0;
  double _charge = 1.0;
  int _level = 1;
  int _score = 0;
  int _best = 0;
  bool _dead = false;
  bool _won = false;
  Duration _last = Duration.zero;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_size == Size.zero) {
      _size = MediaQuery.of(context).size;
      _newGraph();
    }
  }

  void _newGraph() {
    _nodes.clear();
    _edges.clear();
    _moveProgress = 0;
    _movingTo = null;
    _dead = false;
    _won = false;
    _charge = 1.0;
    final rows = 5 + (_level ~/ 3).clamp(0, 3);
    final cols = 3;
    int idx = 0;
    final byRow = <int, List<int>>{};
    for (int r = 0; r < rows; r++) {
      final n = r == 0 ? 1 : (r == rows - 1 ? 1 : cols);
      for (int c = 0; c < n; c++) {
        final cx = (c + 0.5) / n * _size.width;
        final cy = 100 + (r / (rows - 1)) * (_size.height - 220);
        _nodes.add(Node(Offset(cx + (_rng.nextDouble() - 0.5) * 30, cy)));
        byRow.putIfAbsent(r, () => []).add(idx);
        idx++;
      }
    }
    _start = byRow[0]!.first;
    _ground = byRow[rows - 1]!.first;
    _nodes[_ground].isGround = true;
    _current = _start;
    // edges: each node connects to 1-3 nodes in next row
    for (int r = 0; r < rows - 1; r++) {
      for (final from in byRow[r]!) {
        final candidates = byRow[r + 1]!.toList()..shuffle(_rng);
        final n = 1 + _rng.nextInt(min(3, candidates.length));
        _edges[from] = candidates.take(n).toList();
      }
    }
    setState(() {});
  }

  void _tick(Duration t) {
    final dt = (t - _last).inMicroseconds / 1e6;
    _last = t;
    if (dt > 0.1 || _size == Size.zero || _dead || _won) return;
    setState(() {
      _charge -= dt * (0.05 + _level * 0.005);
      if (_charge <= 0) {
        _charge = 0; _dead = true;
        return;
      }
      if (_movingTo != null) {
        _moveProgress += dt * 1.6;
        if (_moveProgress >= 1.0) {
          _current = _movingTo!;
          _movingTo = null;
          _moveProgress = 0;
          if (_nodes[_current].isGround) {
            _won = true;
            _score++;
            if (_score > _best) _best = _score;
            _level++;
            _sfx.play(AssetSource('sfx.wav'));
            Future.delayed(const Duration(milliseconds: 600), _newGraph);
          } else if (_edges[_current] == null || _edges[_current]!.isEmpty) {
            _dead = true; // dead end
          }
        }
      }
    });
  }

  void _tapNode(int i) {
    if (_dead) { _level = 1; _score = 0; _newGraph(); return; }
    if (_won || _movingTo != null) return;
    final next = _edges[_current];
    if (next == null) { _dead = true; return; }
    if (!next.contains(i)) return;
    setState(() {
      _movingTo = i;
      _moveProgress = 0;
    });
  }

  @override
  void dispose() { _ticker.dispose(); _sfx.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerUp: (e) {
            for (int i = 0; i < _nodes.length; i++) {
              if ((_nodes[i].p - e.localPosition).distance < 40) {
                _tapNode(i);
                return;
              }
            }
          },
          child: Stack(children: [
            CustomPaint(
              size: Size.infinite,
              painter: _Painter(
                nodes: _nodes, edges: _edges,
                current: _current, movingTo: _movingTo,
                moveProgress: _moveProgress,
              ),
            ),
            Positioned(
              top: 12, left: 0, right: 0,
              child: IgnorePointer(
                child: Column(children: [
                  Text('LV $_level',
                      style: const TextStyle(color: Colors.white60)),
                  Text('$_score',
                      style: const TextStyle(fontSize: 36,
                          fontWeight: FontWeight.bold, color: Color(0xFF7DF9FF))),
                  Text('best $_best',
                      style: const TextStyle(color: Colors.white38)),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 60),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _charge,
                        minHeight: 10,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation(
                          _charge > 0.4
                              ? const Color(0xFF7DF9FF)
                              : const Color(0xFFFF6B6B),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            if (_dead) Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Text('DRAINED · TAP NODE TO RETRY',
                      style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 22)),
                ),
              ),
            ),
            const Positioned(
              bottom: 16, left: 0, right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Text('tap connected node · reach ground before charge dies',
                      style: TextStyle(color: Colors.white38)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  final List<Node> nodes;
  final Map<int, List<int>> edges;
  final int current;
  final int? movingTo;
  final double moveProgress;
  _Painter({required this.nodes, required this.edges,
            required this.current, required this.movingTo,
            required this.moveProgress});
  @override
  void paint(Canvas c, Size s) {
    // edges
    final edgePaint = Paint()..color = const Color(0xFF333333)..strokeWidth = 4;
    for (final e in edges.entries) {
      for (final to in e.value) {
        c.drawLine(nodes[e.key].p, nodes[to].p, edgePaint);
      }
    }
    // highlight available edges from current
    final hot = edges[current] ?? const [];
    final hotPaint = Paint()..color = const Color(0xFF7DF9FF)..strokeWidth = 4;
    for (final to in hot) {
      c.drawLine(nodes[current].p, nodes[to].p, hotPaint);
    }
    // moving spark trail
    if (movingTo != null) {
      final from = nodes[current].p;
      final to = nodes[movingTo!].p;
      final pos = Offset.lerp(from, to, moveProgress)!;
      c.drawLine(from, pos,
          Paint()..color = const Color(0xFF7DF9FF)..strokeWidth = 8);
      c.drawCircle(pos, 14, Paint()..color = Colors.white);
    }
    // nodes
    for (int i = 0; i < nodes.length; i++) {
      final n = nodes[i];
      final isCurrent = i == current;
      final isHot = hot.contains(i);
      Color col;
      if (n.isGround) col = const Color(0xFF06D6A0);
      else if (isCurrent) col = const Color(0xFF7DF9FF);
      else if (isHot) col = const Color(0xFFFFD60A);
      else col = const Color(0xFF555555);
      c.drawCircle(n.p, 22, Paint()..color = col);
      c.drawCircle(n.p, 10, Paint()..color = Colors.black);
      if (n.isGround) {
        // mark ground with arrow
        final tp = TextPainter(
          text: const TextSpan(
            text: '⏚',
            style: TextStyle(color: Colors.white, fontSize: 16,
                fontWeight: FontWeight.bold),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, n.p + Offset(-tp.width/2, -tp.height/2 - 30));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Painter old) => true;
}
