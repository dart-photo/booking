// lib/data/viewpoints/queue/queue_store.dart
import 'dart:io';

import 'package:photobooking/data/offline_queue/folder_queue_store.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';

/// The offline capture queue on disk (D8): one folder per capture,
/// `<root>/viewpoint_queue/<clientId>/` with `item.json` and `p<n>.jpg`.
class ViewpointQueueStore extends FolderQueueStore<QueueItem> {
  ViewpointQueueStore(super.root)
    : super(folder: 'viewpoint_queue', fromJson: QueueItem.fromJson);

  File photoFile(QueueItem item, QueuedPhoto p) =>
      File('${folderOf(item.clientId).path}/${p.fileName}');

  /// Moves [photos] (aligned with `item.photos`) into the item folder, then
  /// writes `item.json` last: a folder without it is not an item.
  Future<void> enqueue(QueueItem item, List<File> photos) => serial(() async {
    final folder = folderOf(item.clientId);
    await folder.create(recursive: true);
    for (var i = 0; i < photos.length; i++) {
      final target = photoFile(item, item.photos[i]);
      final source = photos[i];
      if (source.absolute.path == target.absolute.path) continue;
      await source.copy(target.path);
      await source.delete();
    }
    await write(item);
  });
}
