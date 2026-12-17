import 'dart:io';
import 'dart:ui' as ui;

import 'package:contacts_manager/core/widgets/orbit_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _capture(
  WidgetTester tester, {
  required Widget child,
  required double size,
  required String output,
  double pixelRatio = 2,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: size,
            height: size,
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(output);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
    image.dispose();
  });
}

void main() {
  testWidgets('render Orbit Contacts brand assets', (tester) async {
    await _capture(
      tester,
      child: const OrbitLogoMark(size: 512, radiusFactor: 0.225),
      size: 512,
      output: 'assets/branding/app_icon.png',
    );
    await _capture(
      tester,
      child: const Center(
        child: OrbitLogoMark(
          size: 330,
          showBackground: false,
        ),
      ),
      size: 512,
      output: 'assets/branding/app_icon_foreground.png',
    );
    await _capture(
      tester,
      child: const Center(
        child: OrbitLogoMark(
          size: 260,
          showBackground: false,
        ),
      ),
      size: 480,
      output: 'assets/branding/splash_logo.png',
    );
  });
}
