import 'package:flutter/services.dart';
import '../detection_module/model/detection_model.dart';

class LabelUtils {
  /// Load label strings from an asset file (one label per line).
  ///
  /// The standard COCO labelmap.txt from the TFLite model zoo looks like:
  ///   item { name: "???" id: 0 }     ← background / dummy
  ///   item { name: "person" id: 1 }
  ///   ...
  /// OR as a plain text file:
  ///   ???
  ///   person
  ///   bicycle
  ///   ...
  ///
  /// The SSD MobileNet model outputs class indices starting at 0 = person.
  /// So we must strip the leading '???' line so that our list[0] == 'person'.
  static Future<List<String>> loadLabels(String assetPath) async {
    try {
      final content = await rootBundle.loadString(assetPath);
      final lines = content
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      // Strip ALL leading dummy/background entries ('???', 'background', '__background__')
      final stripped = <String>[];
      bool foundReal = false;
      for (final line in lines) {
        final lower = line.toLowerCase();
        if (!foundReal &&
            (line == '???' ||
                lower == 'background' ||
                lower == '__background__')) {
          continue; // skip dummy entry
        }
        foundReal = true;
        stripped.add(line);
      }

      if (stripped.isEmpty) return cocoLabels;
      return stripped;
    } catch (_) {
      // Fall back to the hard-coded COCO list (already starts with 'person')
      return cocoLabels;
    }
  }
}