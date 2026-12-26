import 'dart:io';

import 'package:material_ui/material_ui.dart';

class PhotoViewerDialog extends StatelessWidget {
  const PhotoViewerDialog({
    super.key,
    required this.photoPath,
    this.caption,
  });

  final String photoPath;
  final String? caption;

  static Future<void> show(
    BuildContext context, {
    required String photoPath,
    String? caption,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => PhotoViewerDialog(photoPath: photoPath, caption: caption),
    );
  }

  @override
  Widget build(BuildContext context) {
    final file = File(photoPath);
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Center(
            child: file.existsSync()
                ? InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.0,
                    child: Image.file(file, fit: BoxFit.contain),
                  )
                : const Text(
                    'Файл фото не найден',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: Colors.black54),
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
          if (caption != null && caption!.trim().isNotEmpty)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    caption!,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
