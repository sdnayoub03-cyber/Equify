import 'dart:typed_data';
import 'package:equify/photo_proof.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('proof path is deterministic', () {
    expect(proofPath('8b6afbe4-4e90-4ca0-a7c1-0eb2ca6e89d8'),
        '8b6afbe4-4e90-4ca0-a7c1-0eb2ca6e89d8/proof.jpg');
  });
  test('proof resized, encoded as JPEG, metadata not retained', () {
    final source = img.Image(width: 1800,height: 1000,numChannels:3);
    img.fill(source,color:img.ColorRgb8(84,143,119));
    final bytes = prepareProof(img.encodePng(source));
    expect(bytes.length,lessThanOrEqualTo(proofMaxBytes));
    final result=img.decodeJpg(bytes)!;
    expect(result.width,1600);
    expect(result.height,889);
    expect(result.exif.isEmpty,true);
  });
  test('rejects invalid image', () {
    expect(()=>prepareProof(Uint8List.fromList([1,2,3])),throwsFormatException);
  });
}
