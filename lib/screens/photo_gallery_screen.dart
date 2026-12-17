import 'dart:io';

import 'package:flutter/material.dart';

import '../data/media_store.dart';
import '../theme/app_theme.dart';

/// Tam ekran fotoğraf galerisi (yakınlaştırılabilir).
class PhotoGalleryScreen extends StatefulWidget {
  final List<String> photos;
  final int initialIndex;

  const PhotoGalleryScreen({
    super.key,
    required this.photos,
    this.initialIndex = 0,
  });

  @override
  State<PhotoGalleryScreen> createState() => _PhotoGalleryScreenState();
}

class _PhotoGalleryScreenState extends State<PhotoGalleryScreen> {
  late final PageController _pc;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pc = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTokens.bg,
      appBar: AppBar(
        title: Text('${_index + 1} / ${widget.photos.length}'),
      ),
      body: PageView.builder(
        controller: _pc,
        itemCount: widget.photos.length,
        onPageChanged: (int i) => setState(() => _index = i),
        itemBuilder: (BuildContext context, int i) {
          return InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            child: Center(
              child: Image.file(
                File(MediaStore.pathOf(widget.photos[i])),
                fit: BoxFit.contain,
                errorBuilder: (BuildContext c, Object e, StackTrace? s) =>
                    const Icon(Icons.broken_image_outlined,
                        size: 48, color: AppTokens.textMuted),
              ),
            ),
          );
        },
      ),
    );
  }
}
