import 'package:flutter/material.dart';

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
