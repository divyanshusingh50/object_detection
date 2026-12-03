import 'dart:typed_data';
import 'package:camera/camera.dart';

class ImageUtils {
  /// Convert a YUV420 [CameraImage] to a uint8 RGB [Uint8List]
  /// resized to [targetSize]×[targetSize].
  ///
  /// Handles both:
  ///  • I420   (3 planes, uvPixelStride == 1)  — most Android devices
  ///  • NV12/21 (2 or 3 planes, uvPixelStride == 2) — iOS + some Android
  static Uint8List convertYUV420ToRGB(CameraImage image, int targetSize) {
    final int srcW = image.width;
    final int srcH = image.height;

    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final yBytes = yPlane.bytes;
    final uBytes = uPlane.bytes;
    final vBytes = vPlane.bytes;

    final int yRowStride  = yPlane.bytesPerRow;
    final int uvRowStride = uPlane.bytesPerRow;
    final int uvPixelStride = uPlane.bytesPerPixel ?? 1;

    // ── BT.601 full-range coefficients ────────────────────────────────────────
    // R = Y                    + 1.40200 * Vd
    // G = Y - 0.34414 * Ud    - 0.71414 * Vd
    // B = Y + 1.77200 * Ud
    // where Ud = U-128, Vd = V-128

    // Build full-size RGB buffer
    final rgb = Uint8List(srcW * srcH * 3);

    for (int row = 0; row < srcH; row++) {
      for (int col = 0; col < srcW; col++) {
        final int yIndex  = row * yRowStride + col;
        final int uvRow   = row ~/ 2;
        final int uvCol   = col ~/ 2;
        final int uvIndex = uvRow * uvRowStride + uvCol * uvPixelStride;

        final int yVal = yBytes[yIndex] & 0xFF;
        final int uVal = (uBytes[uvIndex] & 0xFF) - 128;
        final int vVal = (vBytes[uvIndex] & 0xFF) - 128;

        // BT.601 full-range conversion
        int r = (yVal + 1.402   * vVal).round();
        int g = (yVal - 0.34414 * uVal - 0.71414 * vVal).round();
        int b = (yVal + 1.772   * uVal).round();

        r = r.clamp(0, 255);
        g = g.clamp(0, 255);
        b = b.clamp(0, 255);

        final int pixelIndex = (row * srcW + col) * 3;
        rgb[pixelIndex]     = r;
        rgb[pixelIndex + 1] = g;
        rgb[pixelIndex + 2] = b;
      }
    }

    // ── Nearest-neighbour resize to targetSize × targetSize ───────────────────
    if (srcW == targetSize && srcH == targetSize) return rgb;

    final resized = Uint8List(targetSize * targetSize * 3);
    final double xScale = srcW / targetSize;
    final double yScale = srcH / targetSize;

    for (int ty = 0; ty < targetSize; ty++) {
      final int srcY = (ty * yScale).floor().clamp(0, srcH - 1);
      for (int tx = 0; tx < targetSize; tx++) {
        final int srcX   = (tx * xScale).floor().clamp(0, srcW - 1);
        final int srcIdx = (srcY * srcW + srcX) * 3;
        final int dstIdx = (ty * targetSize + tx) * 3;
        resized[dstIdx]     = rgb[srcIdx];
        resized[dstIdx + 1] = rgb[srcIdx + 1];
        resized[dstIdx + 2] = rgb[srcIdx + 2];
      }
    }

    return resized;
  }
}