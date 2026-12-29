// duck_art.dart  Hình game (Kenney, CC0) và vịt chuyển động.
import 'dart:math';
import 'package:flutter/material.dart';
import 'duck.dart';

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

/// Vịt nhún, lắc khi đi; [air] > 0 thì vươn người và nghiêng.
class LiveDuck extends StatefulWidget {
  final double size, air;
  final bool left;
  const LiveDuck({super.key, this.size = 56, this.air = 0, this.left = false});
  @override
  State<LiveDuck> createState() => _LiveDuckState();
}

class _LiveDuckState extends State<LiveDuck> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 360))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        child: DuckView(size: widget.size),
        builder: (_, duck) {
          final w = sin(c.value * 2 * pi);
          final air = widget.air != 0;
          final sy = air ? 1.1 : 1 + 0.07 * w.abs() - 0.04;
          return Transform.translate(
            offset: Offset(0, air ? 0 : -w.abs() * widget.size * 0.1),
            child: Transform.rotate(
              angle: air ? (widget.left ? 0.22 : -0.22) : w * 0.12,
              alignment: Alignment.bottomCenter,
              child: Transform.scale(
                scaleX: (widget.left ? -1 : 1) * (2 - sy),
                scaleY: sy,
                alignment: Alignment.bottomCenter,
                child: duck,
              ),
            ),
          );
        },
      );
}
