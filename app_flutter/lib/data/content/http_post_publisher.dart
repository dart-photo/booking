// lib/data/content/http_post_publisher.dart
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// `PostPublisher` over the API (#52). The composer has already uploaded each
/// photo through `HttpMediaUploader` (purpose `portfolio`), so the draft's
/// images carry their file ids. The draft id is the `Idempotency-Key`: a retry
/// after a lost answer replays the first result instead of posting twice, and
/// the same id without a key returns the stored post.
class HttpPostPublisher implements PostPublisher {
  HttpPostPublisher(this._api);
  final ApiClient _api;

  @override
  Future<PostSummary> publish(PostDraft draft) async {
    final body = createPostBody(draft);
    try {
      final json = await _api.post(
        ApiPaths.posts,
        body,
        idempotencyKey: draft.id,
      );
      return postFromJson(json);
    } on ApiException catch (e) {
      // A refused caption or location (be#153): nothing was written; the
      // composer shows the error under that field.
      if (e.code == 'contact_leak') {
        throw PostPublishError(e.code, field: e.field);
      }
      // A retry whose body changed (the composer drops a refused spot tag, the
      // user edits the caption) reuses the key and is refused; if the first
      // attempt did land, the post is there: return it instead of failing forever.
      if (e.code == 'invalid_argument' || e.code == 'conflict') {
        final landed = await _landed(draft);
        if (landed != null) return landed;
      }
      rethrow;
    }
  }

  Future<PostSummary?> _landed(PostDraft draft) async {
    try {
      final post = postFromJson(await _api.get(ApiPaths.post(draft.id)));
      return post.authorId == draft.photographerId ? post : null;
    } on ApiException {
      return null;
    }
  }
}
