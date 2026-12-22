import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../camera/web_camera_stub.dart'
    if (dart.library.js_interop) '../camera/web_camera.dart';
import 'app_sheet.dart';
import 'skeleton.dart';

/// A photo in a form: take or choose, see, change, remove.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    required this.bytes,
    required this.loading,
    required this.onPick,
    required this.onRemove,
    required this.emptyText,
  });

  /// Why a photo helps, shown while there is none.
  final String emptyText;

  /// The photo on screen (just picked or downloaded). Null without photo.
  final Uint8List? bytes;

  /// The saved photo is still downloading.
  final bool loading;
  final ValueChanged<ImageSource> onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bytes = this.bytes;

    if (loading) {
      return const SkeletonBox(height: 190, radius: AppRadius.card);
    }

    if (bytes == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              emptyText,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => onPick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_rounded),
                    label: const Text('Tirar foto'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => onPick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Galeria'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: 'Ampliar a foto',
          child: GestureDetector(
            onTap: () => showPhoto(context, bytes),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Stack(
                children: [
                  Image.memory(
                    bytes,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: ShapeDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.zoom_in_rounded,
                            size: 16,
                            color: AppColors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Ampliar',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton.icon(
              onPressed: () => onPick(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_rounded),
              label: const Text('Outra foto'),
            ),
            const Spacer(),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Remover foto'),
            ),
          ],
        ),
      ],
    );
  }
}

/// The photo on the whole screen, with pinch to zoom.
Future<void> showPhoto(BuildContext context, Uint8List bytes) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(child: Image.memory(bytes)),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: IconButton(
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A picked photo, already reduced for upload.
typedef PickedPhoto = ({Uint8List bytes, String extension});

/// Opens the camera or the gallery. Null when the person gives up.
Future<PickedPhoto?> pickPhoto(BuildContext context, ImageSource source) async {
  if (kIsWeb && source == ImageSource.camera) {
    final bytes = await takeWebPhoto(context);
    return bytes == null ? null : (bytes: bytes, extension: 'jpg');
  }
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 80,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return (
      bytes: bytes,
      extension: switch (file.mimeType ?? '') {
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/heic' => 'heic',
        _ => 'jpg',
      },
    );
  } catch (_) {
    if (context.mounted) {
      showMessage(context, 'Não foi possível abrir a câmera ou a galeria.');
    }
    return null;
  }
}
