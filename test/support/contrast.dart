import 'dart:math' as math;

import 'package:flutter/material.dart';

double _linear(double channel) {
  final c = channel <= 1 ? channel : channel / 255;
  if (c <= 0.04045) return c / 12.92;
  return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(Color color) {
  return 0.2126 * _linear(color.r) +
      0.7152 * _linear(color.g) +
      0.0722 * _linear(color.b);
}

/// WCAG 2 contrast ratio of two opaque colors.
double contrast(Color a, Color b) {
  final first = _luminance(a);
  final second = _luminance(b);
  final hi = math.max(first, second);
  final lo = math.min(first, second);
  return (hi + 0.05) / (lo + 0.05);
}
