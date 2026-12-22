import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import '../../app/theme.dart';

/// Opens the camera inside the page and returns a JPEG, or null when the
/// person gives up. The browser file picker often offers only the gallery.
Future<Uint8List?> takeWebPhoto(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<Uint8List>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const _WebCameraPage(),
    ),
  );
}

class _WebCameraPage extends StatefulWidget {
  const _WebCameraPage();

  @override
  State<_WebCameraPage> createState() => _WebCameraPageState();
}

class _WebCameraPageState extends State<_WebCameraPage> {
  /// Longest side of the photo, to keep the upload small.
  static const _maxSide = 2000;

  web.MediaStream? _stream;
  web.HTMLVideoElement? _video;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(
            web.MediaStreamConstraints(
              audio: false.toJS,
              video: web.MediaTrackConstraints(
                facingMode: web.ConstrainDOMStringParameters(
                  ideal: 'environment'.toJS,
                ),
                width: web.ConstrainULongRange(ideal: 1920),
              ),
            ),
          )
          .toDart;
      if (!mounted) return _stop(stream);
      setState(() => _stream = stream);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  static void _stop(web.MediaStream? stream) {
    for (final track in stream?.getTracks().toDart ?? const []) {
      (track as web.MediaStreamTrack).stop();
    }
  }

  @override
  void dispose() {
    _stop(_stream);
    super.dispose();
  }

  void _onVideoCreated(Object element) {
    final video = element as web.HTMLVideoElement
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..srcObject = _stream;
    video.style
      ..width = '100%'
      ..height = '100%'
      ..objectFit = 'contain'
      ..pointerEvents = 'none';
    video.play().toDart.ignore();
    _video = video;
  }

  void _capture() {
    final video = _video;
    // The camera takes a moment before the first image.
    if (video == null || video.videoWidth == 0) return;
    final scale = math.min(
      1.0,
      _maxSide / math.max(video.videoWidth, video.videoHeight),
    );
    final canvas = web.HTMLCanvasElement()
      ..width = (video.videoWidth * scale).round()
      ..height = (video.videoHeight * scale).round();
    (canvas.getContext('2d')! as web.CanvasRenderingContext2D).drawImage(
      video,
      0,
      0,
      canvas.width,
      canvas.height,
    );
    final data = canvas.toDataURL('image/jpeg', 0.85.toJS);
    Navigator.of(context).pop(base64Decode(data.split(',').last));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_failed)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Não deu para abrir a câmera. Permita o uso dela no '
                  'navegador ou escolha uma foto da galeria.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.cream,
                  ),
                ),
              ),
            )
          else if (_stream == null)
            const Center(
              child: CircularProgressIndicator(color: AppColors.cream),
            )
          else
            HtmlElementView.fromTagName(
              tagName: 'video',
              onElementCreated: _onVideoCreated,
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.45),
                        foregroundColor: AppColors.cream,
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                  const Spacer(),
                  if (_stream != null)
                    IconButton(
                      tooltip: 'Tirar foto',
                      onPressed: _capture,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.orange,
                        foregroundColor: AppColors.white,
                        fixedSize: const Size.square(76),
                        side: const BorderSide(
                          color: AppColors.cream,
                          width: 4,
                        ),
                      ),
                      icon: const Icon(Icons.photo_camera_rounded, size: 34),
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
