import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../app/theme.dart';

/// Opens the camera to read the barcode of a medication box.
/// Returns the numbers, or null when the person gives up.
Future<String?> scanBarcode(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const BarcodeScannerPage(),
    ),
  );
}

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  final _controller = MobileScannerController(
    // Medication boxes in Brazil use EAN-13 (sometimes EAN-8 or UPC-A).
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
    ],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final digits = barcode.rawValue?.replaceAll(RegExp(r'\D'), '') ?? '';
      if (digits.length >= 8) {
        _done = true;
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop(digits);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.tealDeep,
        body: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error) => _CameraError(error: error),
              placeholderBuilder: (_) => const ColoredBox(
                color: AppColors.tealDeep,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.cream),
                ),
              ),
            ),
            // The window and the hint only make sense with the camera on.
            ValueListenableBuilder(
              valueListenable: _controller,
              builder: (context, state, _) => state.isRunning
                  ? const IgnorePointer(child: _Window())
                  : const SizedBox.shrink(),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Fechar',
                          onPressed: () => Navigator.of(context).pop(),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(
                              alpha: 0.35,
                            ),
                            foregroundColor: AppColors.cream,
                          ),
                          icon: const Icon(Icons.close_rounded),
                        ),
                        const Spacer(),
                        ValueListenableBuilder(
                          valueListenable: _controller,
                          builder: (context, state, _) {
                            if (state.torchState == TorchState.unavailable) {
                              return const SizedBox.shrink();
                            }
                            return IconButton(
                              tooltip: 'Lanterna',
                              onPressed: _controller.toggleTorch,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black.withValues(
                                  alpha: 0.35,
                                ),
                                foregroundColor: AppColors.cream,
                              ),
                              icon: Icon(
                                state.torchState == TorchState.on
                                    ? Icons.flashlight_off_rounded
                                    : Icons.flashlight_on_rounded,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const Spacer(),
                    ValueListenableBuilder(
                      valueListenable: _controller,
                      builder: (context, state, hint) =>
                          state.isRunning ? hint! : const SizedBox.shrink(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(
                            AppRadius.control,
                          ),
                        ),
                        child: Text(
                          'Aponte para o código de barras da caixa',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: AppColors.cream,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Darkens the camera around a wide window, the shape of a barcode.
class _Window extends StatelessWidget {
  const _Window();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 64).clamp(200.0, 420.0);
        final rect = Rect.fromCenter(
          center: constraints.biggest.center(Offset.zero),
          width: width,
          height: width * 0.5,
        );
        return CustomPaint(painter: _WindowPainter(rect));
      },
    );
  }
}

class _WindowPainter extends CustomPainter {
  _WindowPainter(this.window);

  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(window, const Radius.circular(20));
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(frame);
    canvas.drawPath(
      shade,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..color = AppColors.peach
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_WindowPainter oldDelegate) =>
      oldDelegate.window != window;
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.error});

  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: AppColors.tealDeep,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_rounded,
                color: AppColors.peach,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                denied ? 'Sem acesso à câmera' : 'Não deu para abrir a câmera',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: AppColors.cream,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                denied
                    ? 'Permita o uso da câmera nas configurações do aparelho, '
                          'ou digite os números que estão embaixo do código.'
                    : 'Digite os números que estão embaixo do código de barras.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.cream.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.cream,
                  foregroundColor: AppColors.teal,
                  minimumSize: const Size(200, 50),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Digitar os números'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
