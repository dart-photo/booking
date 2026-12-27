import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/media/http_media_uploader.dart';
import 'package:photobooking/data/media/http_media_url_resolver.dart';
import 'package:photobooking/data/media/http_queue_file_api.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/media/native_image_compressor.dart';
import 'package:photobooking/data/media/plugin_image_picker.dart';
import 'package:photobooking/data/media/queue_file_api.dart';

final imagePickerProvider = Provider<ImagePickerPort>(
  (ref) => PluginImagePicker(),
);

final imageCompressorProvider = Provider<ImageCompressor>(
  (ref) => NativeImageCompressor(),
);

final mediaUploaderProvider = Provider<MediaUploader>((ref) {
  return HttpMediaUploader(
    api: ref.watch(apiClientProvider),
    compressor: ref.watch(imageCompressorProvider),
  );
});

final mediaUrlResolverProvider = Provider<MediaUrlResolver>((ref) {
  return HttpMediaUrlResolver(api: ref.watch(apiClientProvider));
});

/// The upload steps of the offline queues.
final queueFileApiProvider = Provider<QueueFileApi>(
  (ref) => HttpQueueFileApi(ref.watch(apiClientProvider)),
);
