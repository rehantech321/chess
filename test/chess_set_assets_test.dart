import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:chess/features/chessboard/data/chess_set_textures.dart';
import 'package:chess/shared/models/board_style.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _glbJson(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  expect(bd.getUint32(0, Endian.little), 0x46546C67, reason: 'glTF magic');
  final jsonLength = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + jsonLength)))
      as Map<String, dynamic>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('model ships without embedded textures (they are decoded natively)', () {
    final json = _glbJson(File('assets/models/chess_set.glb').readAsBytesSync());
    expect(json['images'], isNull);
    expect(json['textures'], isNull);
    final names = [for (final m in json['materials'] as List) m['name']];
    expect(
      names,
      containsAll([
        'chess_set_board',
        'chess_set_pieces_white',
        'chess_set_pieces_black',
      ]),
    );
  });

  testWidgets('all chess-set textures decode natively, fast', (tester) async {
    await tester.runAsync(() async {
      final watch = Stopwatch()..start();
      final sizes = await Future.wait([
        for (final name in ChessSetTextures.assetNames)
          () async {
            final data = await rootBundle.load('assets/models/textures/$name.jpg');
            final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
            final image = (await codec.getNextFrame()).image;
            final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
            expect(rgba!.lengthInBytes, image.width * image.height * 4);
            final size = (image.width, image.height);
            image.dispose();
            return size;
          }(),
      ]);
      // ignore: avoid_print
      print('Native decode of ${sizes.length} textures: ${watch.elapsedMilliseconds}ms');
      expect(sizes, everyElement((1024, 1024)));

      // Every board style has a 2048² colour texture on the same atlas layout.
      for (final style in BoardStyle.values) {
        final data = await rootBundle.load(
          'assets/models/textures/${style.textureName}.jpg',
        );
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final image = (await codec.getNextFrame()).image;
        expect((image.width, image.height), (2048, 2048), reason: style.name);
        image.dispose();
      }

      // Studio reflection for the glazed white pieces: equirectangular 2:1.
      final env = await rootBundle.load(
        'assets/models/textures/${ChessSetTextures.environmentName}.jpg',
      );
      final codec = await ui.instantiateImageCodec(env.buffer.asUint8List());
      final image = (await codec.getNextFrame()).image;
      expect((image.width, image.height), (1024, 512));
      image.dispose();
    });
  });
}
