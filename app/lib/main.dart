import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Brand colours from the Fajr Movement poster (see prototype/fajar-movement.html).
abstract final class FajrColors {
  static const night = Color(0xFF06101F);
  static const surface = Color(0xFF0C1C36);
  static const ink = Color(0xFFF3F5FA);
  static const muted = Color(0xFF9AA9C4);
  static const gold = Color(0xFFF5B82E);
  static const goldHi = Color(0xFFFFD86E);
  static const goldLo = Color(0xFFD98A12);
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FajarMovApp());
}

class FajarMovApp extends StatelessWidget {
  const FajarMovApp({super.key, this.versionLoader});

  /// Injected in tests; defaults to reading the installed package version.
  final Future<String> Function()? versionLoader;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'fajarMov',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: FajrColors.night,
        colorScheme: const ColorScheme.dark(
          primary: FajrColors.gold,
          onPrimary: Color(0xFF1A1204),
          surface: FajrColors.surface,
          onSurface: FajrColors.ink,
        ),
      ),
      home: HomeScreen(versionLoader: versionLoader ?? _installedVersion),
    );
  }
}

Future<String> _installedVersion() async {
  final info = await PackageInfo.fromPlatform();
  return 'fajarMov ${info.version} (build ${info.buildNumber})';
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.versionLoader});

  final Future<String> Function() versionLoader;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A1A38), Color(0xFF173264), Color(0xFF7A4A3A), Color(0xFFC8642A)],
            stops: [0, .5, .85, 1],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 96, height: 96, child: CustomPaint(painter: FajrLogoPainter())),
                  const SizedBox(height: 20),
                  const Text('THE FAJR',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: FajrColors.ink, height: 1)),
                  ShaderMask(
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [FajrColors.goldHi, FajrColors.gold, FajrColors.goldLo],
                    ).createShader(r),
                    child: const Text('MOVEMENT',
                        style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1)),
                  ),
                  const SizedBox(height: 10),
                  const Text('RISE • PRAY • LEAD • SERVE',
                      style: TextStyle(fontSize: 13, letterSpacing: 2.4, fontWeight: FontWeight.w700, color: Color(0xFFFFF0D6))),
                  const SizedBox(height: 40),
                  FutureBuilder<String>(
                    future: versionLoader(),
                    builder: (context, snap) => Text(
                      snap.data ?? '',
                      key: const Key('version'),
                      style: const TextStyle(color: FajrColors.muted, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gold dome arch with a rising sun and crescent (the app logo).
class FajrLogoPainter extends CustomPainter {
  const FajrLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 40;
    final gold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFE38A), FajrColors.gold, FajrColors.goldLo],
      ).createShader(Offset.zero & size);
    final stroke = Paint()
      ..shader = gold.shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final arch = Path()
      ..moveTo(7 * s, 34 * s)
      ..lineTo(7 * s, 23 * s)
      ..cubicTo(7 * s, 15 * s, 14 * s, 11.5 * s, 20 * s, 3.5 * s)
      ..cubicTo(26 * s, 11.5 * s, 33 * s, 15 * s, 33 * s, 23 * s)
      ..lineTo(33 * s, 34 * s);
    canvas.drawPath(arch, stroke);

    // Rising sun on the horizon.
    canvas.drawArc(Rect.fromCircle(center: Offset(20 * s, 30 * s), radius: 7.5 * s), 3.14159, 3.14159, true, gold);
    canvas.drawLine(Offset(9.5 * s, 30 * s), Offset(30.5 * s, 30 * s), stroke..strokeWidth = 2 * s);

    // Crescent.
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: Offset(21.6 * s, 14.8 * s), radius: 3.6 * s)),
      Path()..addOval(Rect.fromCircle(center: Offset(23.2 * s, 14.1 * s), radius: 2.9 * s)),
    );
    canvas.drawPath(crescent, gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
