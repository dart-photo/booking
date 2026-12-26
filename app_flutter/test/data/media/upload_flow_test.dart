import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/upload_flow.dart';

class _Compressor implements ImageCompressor {
  @override
  Future<CompressedImage> compress(
    PickedImage source,
    ImagePurpose purpose,
  ) async => const CompressedImage(
    path: 'temp.jpg',
    width: 1,
    height: 1,
    sizeBytes: 1,
  );
}

void main() {
  // The error reaches the listener while the delete is still running: whoever
  // waits for the stream to end must also wait for the delete.
  test('a failed upload ends only after the temporary file is gone', () async {
    var deletes = 0;
    var deleted = false;
    final events = uploadCompressed(
      compressor: _Compressor(),
      image: const PickedImage(
        path: 'picked.jpg',
        name: 'picked.jpg',
        sizeBytes: 1,
      ),
      purpose: ImagePurpose.portfolio,
      storagePath: 'x.jpg',
      put: (_, _, _) async => throw StateError('rejected'),
      deleteLocal: (_) async {
        deletes++;
        await Future<void>.delayed(const Duration(milliseconds: 50));
        deleted = true;
      },
    );

    await expectLater(events.drain<void>(), throwsStateError);

    expect(deleted, isTrue);
    expect(deletes, 1);
  });
}
