import 'package:flutter/material.dart';
import 'home_folder.dart' show StickerPeek;

String _asset(String name) => 'assets/img/recovery-$name.webp';

Widget _image(String name, double height) =>
    Image.asset(_asset(name), height: height, fit: BoxFit.contain, cacheHeight: (height * 3).round());

class RecoveryArt extends StatelessWidget {
  const RecoveryArt(this.kind, {super.key, this.size = 58});

  final String kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size,
      child: _image(switch (kind) {
        'sauna' => 'sauna',
        'cold' => 'cold',
        'contrast' => 'contrast',
        _ => 'lungs',
      }, size),
    );
  }
}

class RecoveryPeek extends StatelessWidget {
  const RecoveryPeek({super.key});

  static const _items = [
    ('recovery-towel', -124.0, 50.0, -0.06, 1.31, 8.0),
    ('recovery-sauna', -66.0, 68.0, -0.05, 0.89, 6.0),
    ('recovery-heat', 4.0, 64.0, 0.06, 0.85, 10.0),
    ('recovery-cold', 72.0, 64.0, -0.06, 0.86, 6.0),
    ('recovery-lungs', 140.0, 60.0, 0.1, 0.92, 2.0),
  ];

  static const _compact = [
    ('recovery-heat', -50.0, 56.0, -0.12, 0.85, 4.0),
    ('recovery-cold', 50.0, 56.0, 0.12, 0.86, 4.0),
    ('recovery-sauna', 0.0, 64.0, -0.02, 0.89, 8.0),
  ];

  @override
  Widget build(BuildContext context) => const StickerPeek(items: _items, compact: _compact);
}
