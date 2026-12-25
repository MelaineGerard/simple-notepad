import 'package:flutter_test/flutter_test.dart';
import 'package:simple_notepad/domain/text_encoding.dart';

void main() {
  for (final encoding in TextEncoding.values) {
    test('${encoding.label} round trip', () {
      final text = encoding == TextEncoding.ascii ? 'plain text\r\n' :
          encoding == TextEncoding.latin1 ? 'café\r\n' : 'café 🐧\r\n';
      expect(encoding.decode(encoding.encode(text)), text);
    });
  }

  test('UTF-16 rejects truncated units and invalid surrogate pairs', () {
    expect(() => TextEncoding.utf16le.decode([0xff]), throwsFormatException);
    expect(() => TextEncoding.utf16le.decode([0x00, 0xd8, 0x00, 0x00]), throwsFormatException);
  });
}
