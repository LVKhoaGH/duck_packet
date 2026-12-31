// duck_art.dart  Hình game (Kenney, CC0) và vịt chuyển động.
import 'dart:math';
import 'package:flutter/material.dart';

Widget gameImg(String n, {double? w, double? h}) =>
    Image.asset('assets/mascot/game_$n.png', width: w, height: h, fit: BoxFit.contain, filterQuality: FilterQuality.none);

/// Lát một hình theo chiều ngang, cuộn theo [offset].
class Scene extends StatelessWidget {
  final String name;
  final double offset;
  const Scene(this.name, {super.key, this.offset = 0});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final s = max(1.0, c.maxHeight);
        return ClipRect(
          child: Stack(children: [
            for (var i = 0; i <= c.maxWidth / s + 1; i++)
              Positioned(left: i * s - offset % s, top: 0, width: s + 1, height: s, child: gameImg(name)),
          ]),
        );
      });
}

/// Dải đất hoặc nước.
Widget strip(String name, double offset) => ClipRect(
      child: Stack(children: [
        for (var i = 0; i < 30; i++) Positioned(left: i * 48 - offset % 48, top: 0, child: gameImg(name, w: 49, h: 49)),
      ]),
    );

const _frames = {'idle': 8, 'run': 4, 'jump': 2, 'fall': 2, 'hit': 2, 'cheer': 4, 'cry': 4, 'sleep': 4, 'swim': 4, 'fly': 4, 'climb': 4};

/// Vịt pixel của game, chạy theo khung hình.
class LiveDuck extends StatefulWidget {
  final double size;
  final String act;
  final bool left;
  const LiveDuck({super.key, this.size = 56, this.act = 'idle', this.left = false});
  @override
  State<LiveDuck> createState() => _LiveDuckState();
}

class _LiveDuckState extends State<LiveDuck> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 960))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) {
          final i = (c.value * 8).floor() % _frames[widget.act]!;
          return Transform.scale(
            scaleX: widget.left ? -1.15 : 1.15,
            scaleY: 1.15,
            alignment: Alignment.bottomCenter,
            child: Image.asset('assets/mascot/hero_${widget.act}_$i.png',
                width: widget.size, height: widget.size * 52 / 48, gaplessPlayback: true, filterQuality: FilterQuality.none),
          );
        },
      );
}
