import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:web/web.dart' as web;

import 'banner_image_picker.dart';

Future<PickedBannerImage?> pickBannerImageFileImpl() async {
  final completer = Completer<PickedBannerImage?>();
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = 'image/png,image/jpeg,image/webp';

  void handleChange(web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final reader = web.FileReader();
    void onLoadEnd(web.Event _) {
      try {
        final result = reader.result;
        if (result == null) {
          if (!completer.isCompleted) completer.complete(null);
          return;
        }
        final buffer = (result as JSArrayBuffer).toDart;
        final bytes = buffer.asUint8List();
        if (bytes.length > 2 * 1024 * 1024) {
          if (!completer.isCompleted) completer.complete(null);
          return;
        }
        final mime = file.type.isNotEmpty ? file.type : 'image/jpeg';
        final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
        unawaited(
          _measureImage(bytes).then((dims) {
            if (!completer.isCompleted) {
              completer.complete(
                PickedBannerImage(
                  dataUrl: dataUrl,
                  fileName: file.name,
                  width: dims.$1,
                  height: dims.$2,
                  bytesLength: bytes.length,
                ),
              );
            }
          }),
        );
      } catch (_) {
        if (!completer.isCompleted) completer.complete(null);
      }
    }

    reader.onloadend = onLoadEnd.toJS;
    reader.readAsArrayBuffer(file);
  }

  input.onchange = handleChange.toJS;
  input.click();
  return completer.future.timeout(
    const Duration(minutes: 2),
    onTimeout: () => null,
  );
}

Future<(int, int)> _measureImage(Uint8List bytes) {
  final c = Completer<(int, int)>();
  ui.decodeImageFromList(bytes, (ui.Image img) {
    final w = img.width;
    final h = img.height;
    img.dispose();
    if (!c.isCompleted) c.complete((w, h));
  });
  return c.future;
}
