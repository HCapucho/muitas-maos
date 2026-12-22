import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../errors/supabase_errors.dart';

/// Photos in a private Storage bucket, one folder per person cared for.
/// The bucket rules check that the user takes care of that person.
class SupabasePhotoStorage {
  SupabasePhotoStorage(this._client, this.bucket);

  final SupabaseClient _client;
  final String bucket;

  StorageFileApi get _files => _client.storage.from(bucket);

  /// Returns where the photo was stored.
  Future<String> upload(
    String careRecipientId,
    Uint8List bytes, {
    required String extension,
  }) => guardSupabase(() async {
    final path = '$careRecipientId/${_randomName()}.$extension';
    await _files.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: _contentType(extension)),
    );
    return path;
  });

  Future<Uint8List> download(String path) =>
      guardSupabase(() => _files.download(path));

  Future<void> delete(String path) =>
      guardSupabase(() => _files.remove([path]));

  /// Deletes every photo of a person.
  Future<void> deleteAll(String careRecipientId) => guardSupabase(() async {
    const pageSize = 100;
    while (true) {
      final files = await _files.list(
        path: careRecipientId,
        searchOptions: const SearchOptions(limit: pageSize),
      );
      if (files.isEmpty) return;
      final removed = await _files.remove([
        for (final file in files) '$careRecipientId/${file.name}',
      ]);
      if (removed.isEmpty || files.length < pageSize) return;
    }
  });

  static String _randomName() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  static String _contentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    _ => 'image/jpeg',
  };
}
