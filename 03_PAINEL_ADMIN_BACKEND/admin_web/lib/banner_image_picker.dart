import 'banner_image_picker_stub.dart'
    if (dart.library.js_interop) 'banner_image_picker_web.dart'
    as impl;

class PickedBannerImage {
  const PickedBannerImage({
    required this.dataUrl,
    required this.fileName,
    required this.width,
    required this.height,
    required this.bytesLength,
  });

  final String dataUrl;
  final String fileName;
  final int width;
  final int height;
  final int bytesLength;
}

/// Opens the browser image picker on Web (JPG/PNG/WebP up to 2 MB) and returns
/// a Base64 Data URL with measured pixel dimensions.
Future<PickedBannerImage?> pickBannerImageFile() => impl.pickBannerImageFileImpl();
