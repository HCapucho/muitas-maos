// Gera os PNGs de ícone e tela de abertura a partir de assets/brand/logo_symbol.svg.
// Rodar quando o logo mudar: fvm flutter test tool/render_brand_pngs_test.dart
// Depois: flutter_launcher_icons e flutter_native_splash (ver README).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _cream = Color(0xFFFBF5E8);

// Área ocupada pelo desenho dentro do SVG (viewBox 1024x1024).
const _content = Rect.fromLTRB(189, 210, 837, 801);

Future<void> _render(
  String path, {
  required int size,
  required double fill, // fração do lado ocupada pelo desenho
  Color? background,
}) async {
  final info = await vg.loadPicture(
    const SvgAssetLoader('assets/brand/logo_symbol.svg'),
    null,
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (background != null) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      Paint()..color = background,
    );
  }
  final scale = size * fill / _content.longestSide;
  canvas
    ..translate(size / 2, size / 2)
    ..scale(scale)
    ..translate(-_content.center.dx, -_content.center.dy)
    ..drawPicture(info.picture);
  final image = await recorder.endRecording().toImage(size, size);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  info.picture.dispose();
}

/// Logo dos e-mails (2x): selo creme e nome sobre o verde. E-mail não aceita SVG.
Future<void> _renderEmailLogo(String path) async {
  const size = Size(400, 276);
  const cream = ColorFilter.mode(_cream, BlendMode.srcIn);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFF185F62));

  const badge = Rect.fromLTWH(112, 0, 176, 176);
  canvas.drawRRect(
    RRect.fromRectAndRadius(badge, const Radius.circular(53)),
    Paint()..color = _cream,
  );
  final symbol = await vg.loadPicture(
    const SvgAssetLoader('assets/brand/logo_symbol.svg'),
    null,
  );
  final scale = badge.width * 0.66 / _content.longestSide;
  canvas
    ..save()
    ..translate(badge.center.dx, badge.center.dy)
    ..scale(scale)
    ..translate(-_content.center.dx, -_content.center.dy)
    ..drawPicture(symbol.picture)
    ..restore();

  final name = await vg.loadPicture(
    const SvgAssetLoader('assets/brand/logo_wordmark.svg'),
    null,
  );
  final nameScale = 372 / name.size.width;
  canvas
    ..saveLayer(null, Paint()..colorFilter = cream)
    ..translate((size.width - 372) / 2, 210)
    ..scale(nameScale)
    ..drawPicture(name.picture)
    ..restore();

  final image = await recorder.endRecording().toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
  symbol.picture.dispose();
  name.picture.dispose();
}

void main() {
  testWidgets('render brand PNGs', (tester) async {
    await tester.runAsync(() async {
      const dir = 'assets/brand/icon';
      // Ícone iOS, web e Android antigo: fundo creme, sem transparência.
      await _render(
        '$dir/app_icon.png',
        size: 1024,
        fill: 0.72,
        background: _cream,
      );
      // Android adaptativo: só o desenho, dentro da zona segura (66%).
      await _render('$dir/app_icon_foreground.png', size: 1024, fill: 0.56);
      // Tela de abertura.
      await _render('$dir/splash.png', size: 768, fill: 1);
      // Tela de abertura do Android 12+: desenho dentro do círculo central.
      await _render('$dir/splash_android12.png', size: 960, fill: 0.6);
      await _renderEmailLogo('web/email/logo.png');
    });
  });
}
