import 'dart:convert';

import 'package:flutter/services.dart';

final class RoverAssetDataSource {
  const RoverAssetDataSource(this._bundle);

  final AssetBundle _bundle;
  static const maxBytes = 12 * 1024 * 1024;

  Future<String> readText(String path) async =>
      utf8.decode(await readBytes(path));

  Future<Uint8List> readBytes(String path, {int? expectedBytes}) async {
    final data = await _bundle.load(path);
    if (data.lengthInBytes > maxBytes ||
        (expectedBytes != null && data.lengthInBytes != expectedBytes)) {
      throw const FormatException('Asset size does not match the snapshot.');
    }
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}
