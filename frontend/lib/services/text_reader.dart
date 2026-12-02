import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Reads printed text from a photo, on the device. The photo is never uploaded.
abstract class TextReader {
  Future<String> readText(String imagePath);
}

class OnDeviceTextReader implements TextReader {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  @override
  Future<String> readText(String imagePath) async {
    final result = await _recognizer.processImage(InputImage.fromFilePath(imagePath));
    // One line of the prescription per line of text, in reading order.
    return [
      for (final block in result.blocks)
        for (final line in block.lines) line.text,
    ].join('\n');
  }
}
