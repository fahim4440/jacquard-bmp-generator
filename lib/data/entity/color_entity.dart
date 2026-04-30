import 'package:flutter/material.dart';

class ColorEntry {
  final Color color;
  String type; // 'K' or 'T'

  ColorEntry(this.color, {this.type = 'K'});
}

class RowDefinition {
  List<ColorEntry> entries = [];

  void add(ColorEntry entry) => entries.add(entry);
}