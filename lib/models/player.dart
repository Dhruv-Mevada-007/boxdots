import 'package:flutter/material.dart';

class Player {
  final String name;
  final Color color;
  final String colorName;
  int score;

  Player({
    required this.name,
    required this.color,
    required this.colorName,
    this.score = 0,
  });

  Player copyWith({String? name, Color? color, String? colorName, int? score}) {
    return Player(
      name: name ?? this.name,
      color: color ?? this.color,
      colorName: colorName ?? this.colorName,
      score: score ?? this.score,
    );
  }
}
