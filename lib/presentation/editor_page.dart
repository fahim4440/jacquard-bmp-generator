import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:universal_html/html.dart' as html;

import '../data/entity/color_entity.dart';

class EditorScreen extends StatefulWidget {
  final Uint8List originalBmpBytes;

  const EditorScreen({super.key, required this.originalBmpBytes});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late img.Image originalImage;

  List<Color> uniqueColors = [];
  List<RowDefinition> rows = [RowDefinition()];

  String currentType = 'K';

  int selectedRowIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  void _loadImage() {
    originalImage = img.decodeBmp(widget.originalBmpBytes)!;

    final Set<Color> colorSet = {};

    for (var y = 0; y < originalImage.height; y++) {
      for (var x = 0; x < originalImage.width; x++) {
        final pixel = originalImage.getPixel(x, y);

        colorSet.add(
          Color.fromARGB(
            pixel.a.toInt(),
            pixel.r.toInt(),
            pixel.g.toInt(),
            pixel.b.toInt(),
          ),
        );
      }
    }

    uniqueColors = colorSet.toList();
  }

  void _addColorToSelectedRow(Color color) {
    rows[selectedRowIndex].add(ColorEntry(color, type: currentType));
    setState(() {});
  }

  void _deleteColor(int rowIndex, int colorIndex) {
    rows[rowIndex].entries.removeAt(colorIndex);
    setState(() {});
  }

  void _addNewRow() {
    rows.add(RowDefinition());
    selectedRowIndex = rows.length - 1;
    setState(() {});
  }

  void _deleteRow(int index) {
    if (rows.length == 1) return;

    rows.removeAt(index);

    if (selectedRowIndex >= rows.length) {
      selectedRowIndex = rows.length - 1;
    }

    setState(() {});
  }

  Future<void> _generateAndDownload() async {
    final int outputHeight = originalImage.height * rows.length;

    final outputImg = img.Image(
      width: originalImage.width,
      height: outputHeight,
      format: img.Format.uint8,
      numChannels: 4,
    );

    for (int visualY = 0; visualY < outputHeight; visualY++) {
      final outY = outputHeight - 1 - visualY;

      final origYFromTop = visualY ~/ rows.length;
      final origY = originalImage.height - 1 - origYFromTop;

      final rowDefIndex = visualY % rows.length;

      final rowDef = rows[rowDefIndex];

      final rowColors = rowDef.entries.map((e) => e.color).toSet();

      final kColors = rowDef.entries
          .where((e) => e.type == 'K')
          .map((e) => e.color)
          .toSet();

      final tColors = rowDef.entries
          .where((e) => e.type == 'T')
          .map((e) => e.color)
          .toSet();

      for (int x = 0; x < originalImage.width; x++) {
        final pixel = originalImage.getPixel(x, origY);

        final pixelColor = Color.fromARGB(
          pixel.a.toInt(),
          pixel.r.toInt(),
          pixel.g.toInt(),
          pixel.b.toInt(),
        );

        Color resultColor;

        if (kColors.contains(pixelColor)) {
          resultColor = Colors.white;
        } else if (tColors.contains(pixelColor)) {
          resultColor = Colors.green;
        } else if (!rowColors.contains(pixelColor)) {
          resultColor = Colors.red;
        } else {
          resultColor = Colors.white;
        }

        outputImg.setPixelRgba(
          x,
          outY,
          resultColor.red,
          resultColor.green,
          resultColor.blue,
          255,
        );
      }
    }

    final bmpBytes = img.encodeBmp(outputImg);

    final blob = html.Blob([bmpBytes], 'image/bmp');
    final url = html.Url.createObjectUrlFromBlob(blob);

    final anchor = html.AnchorElement(href: url)
      ..setAttribute(
        "download",
        "generated_${DateTime.now().millisecondsSinceEpoch}.bmp",
      )
      ..click();

    html.Url.revokeObjectUrl(url);
  }

  Widget buildSharpPreview() {
    return InteractiveViewer(
      minScale: 1,
      maxScale: 30,
      child: Image.memory(
        widget.originalBmpBytes,
        fit: BoxFit.none,
        filterQuality: FilterQuality.none,
        isAntiAlias: false,
        gaplessPlayback: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Jacquard BMP Generator - Editor"),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _generateAndDownload,
          ),
        ],
      ),
      body: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                const Text("BMP Preview"),
                Expanded(child: buildSharpPreview()),
              ],
            ),
          ),

          Expanded(
            child: Column(
              children: [
                const Text("Palette"),

                Wrap(
                  children: uniqueColors.map((color) {
                    return GestureDetector(
                      onTap: () => _addColorToSelectedRow(color),
                      child: Container(
                        width: 45,
                        height: 45,
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: color,
                          border: Border.all(),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const Divider(),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text("K"),
                      selected: currentType == 'K',
                      onSelected: (_) => setState(() => currentType = 'K'),
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      label: const Text("T"),
                      selected: currentType == 'T',
                      onSelected: (_) => setState(() => currentType = 'T'),
                    ),
                  ],
                ),

                Expanded(
                  child: ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, index) {
                      final row = rows[index];

                      return Card(
                        color: selectedRowIndex == index
                            ? Colors.blue.shade50
                            : null,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              selectedRowIndex = index;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text("Row ${index + 1}"),
                                    const Spacer(),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () => _deleteRow(index),
                                    ),
                                  ],
                                ),

                                Wrap(
                                  children: List.generate(row.entries.length, (
                                    i,
                                  ) {
                                    final item = row.entries[i];

                                    return Stack(
                                      children: [
                                        Container(
                                          margin: const EdgeInsets.all(4),
                                          padding: const EdgeInsets.all(10),
                                          color: item.color,
                                          child: Text(
                                            item.type,
                                            style: TextStyle(
                                              color:
                                                  item.color
                                                          .computeLuminance() >
                                                      .5
                                                  ? Colors.black
                                                  : Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          right: 0,
                                          top: 0,
                                          child: GestureDetector(
                                            onTap: () => _deleteColor(index, i),
                                            child: Container(
                                              color: Colors.red,
                                              child: const Icon(
                                                Icons.close,
                                                size: 16,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                ElevatedButton(
                  onPressed: _addNewRow,
                  child: const Text("Add Row"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
