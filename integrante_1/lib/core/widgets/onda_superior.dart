import 'package:flutter/material.dart';

class OndaSuperiorClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, 36);
    path.quadraticBezierTo(size.width * 0.25, 0, size.width * 0.5, 28);
    path.quadraticBezierTo(size.width * 0.78, 58, size.width, 18);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
