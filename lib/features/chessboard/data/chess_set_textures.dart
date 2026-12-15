import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:three_js/three_js.dart' as three;

import '../../../shared/models/board_style.dart';

/// Loads the chess-set textures with Flutter's native image decoder and
/// applies them to the model's materials.
///
/// three_js's glTF loader decodes embedded textures with the pure-Dart `image`
/// package on the UI thread (~2.6 s for this set even on a desktop), which
/// froze the screen for several seconds on phones. The model asset is therefore
/// shipped without textures and they are decoded here instead: natively, off the
/// UI thread, and all in parallel. Material setup mirrors three_js's glTF parser.
abstract final class ChessSetTextures {
  static const String _dir = 'assets/models/textures';

  /// Decodes all textures and assigns them to the materials found under [root],
  /// with the board in [boardStyle].
  static Future<void> apply(
    three.Object3D root, {
    BoardStyle boardStyle = BoardStyle.walnut,
  }) async {
    final materials = <String, three.MeshStandardMaterial>{};
    final whiteMeshes = <three.Mesh>[];
    root.traverse((object) {
      if (object is three.Mesh) {
        final material = object.material;
        if (material is three.MeshStandardMaterial) {
          materials[material.name] = material;
          if (material.name == 'chess_set_pieces_white') {
            whiteMeshes.add(object);
          }
        }
      }
    });

    const names = assetNames;
    final loaded = await Future.wait([
      for (final name in names) _load(name, srgb: name.endsWith('_diff')),
      _load(boardStyle.textureName, srgb: true),
      _load(environmentName, srgb: true),
    ]);
    final t = {for (var i = 0; i < names.length; i++) names[i]: loaded[i]};
    t['board_diff'] = loaded[names.length];
    final environment = loaded.last
      ..mapping = three.EquirectangularReflectionMapping
      ..wrapS = three.ClampToEdgeWrapping
      ..wrapT = three.ClampToEdgeWrapping
      ..flipY = true
      ..minFilter = three.LinearFilter
      ..generateMipmaps = false
      ..needsUpdate = true;

    void setUp(String material, String prefix, {required bool normal}) {
      final m = materials[material];
      if (m == null) {
        throw StateError('material "$material" missing from model');
      }
      m.map = t['${prefix}_diff'];
      m.roughnessMap = t['${prefix}_arm']; // glTF ARM: roughness in G
      if (normal) {
        m.normalMap = t['${prefix}_nor'];
        // three_js's glTF parser flips Y for glTF (OpenGL) normal maps.
        m.normalScale = three.Vector2(1, -1);
      }
      m.needsUpdate = true;
    }

    // The board's original normal map was marble relief; it is not used for
    // the wood finish.
    setUp('chess_set_board', 'board', normal: false);
    final boardMaterial = materials['chess_set_board']!;
    _boardArm = t['board_arm'];
    // Always present (intensity 0 for matte styles) so switching styles never
    // needs a different shader.
    boardMaterial.envMap = environment;
    _applyBoardFinish(boardMaterial, boardStyle);
    setUp('chess_set_pieces_black', 'black', normal: true);
    // Black pieces: polished lacquered ebony. The texture's matte roughness is
    // replaced by a smooth finish so they reflect the studio lights.
    materials['chess_set_pieces_black']!
      ..roughnessMap = null
      // Mirror-smooth so the studio panels show as crisp highlight lines
      // along every curve and edge.
      ..roughness = 0.12
      ..metalness = 0.0
      ..envMap = environment
      ..envMapIntensity = 2.2
      ..needsUpdate = true;

    // White pieces: glossy warm cream with a gold rim around the base. A
    // smooth lacquered surface that reflects a studio environment (soft-light
    // panels above, the board below) for its highlights. The two colours are
    // painted per vertex, so the material colour itself stays neutral.
    final white = materials['chess_set_pieces_white'];
    if (white == null) {
      throw StateError('material "chess_set_pieces_white" missing from model');
    }
    for (final mesh in whiteMeshes) {
      _paintCreamAndGold(mesh);
    }
    white
      ..map = null
      ..vertexColors = true
      ..color = (three.Color()..setRGB(1, 1, 1))
      ..roughnessMap = null
      ..roughness = 0.09
      ..metalnessMap = null
      ..metalness = 0.0
      ..normalMap = t['white_nor']
      ..normalScale = three.Vector2(0.5, -0.5)
      ..envMap = environment
      ..envMapIntensity = 1.9
      ..needsUpdate = true;
  }

  /// The board's roughness map (wood grain), reused by matte styles.
  static three.Texture? _boardArm;

  /// Switches the board under [board] to [style]: loads its texture, swaps it
  /// in and disposes the previous one.
  static Future<void> applyBoardStyle(
    three.Object3D board,
    BoardStyle style,
  ) async {
    three.MeshStandardMaterial? material;
    board.traverse((object) {
      if (object is three.Mesh) {
        final m = object.material;
        if (m is three.MeshStandardMaterial && m.name == 'chess_set_board') {
          material = m;
        }
      }
    });
    final m = material;
    if (m == null) return;
    final texture = await _load(style.textureName, srgb: true);
    final previous = m.map;
    m.map = texture;
    _applyBoardFinish(m, style);
    previous?.dispose();
  }

  /// Wood and felt-like squares stay matte; marble and lacquer are polished
  /// and softly reflect the studio lights.
  static void _applyBoardFinish(
    three.MeshStandardMaterial m,
    BoardStyle style,
  ) {
    final polished =
        style == BoardStyle.marble || style == BoardStyle.midnight;
    m
      ..roughnessMap = polished ? null : _boardArm
      ..roughness = polished ? 0.24 : 1.0
      ..metalness = 0.0
      ..envMapIntensity = polished ? 0.55 : 0.0
      ..needsUpdate = true;
  }

  /// Linear-RGB cream for the body of the white pieces (≈ #EDD4AA).
  static const List<double> cream = [0.84, 0.66, 0.40];

  /// Linear-RGB gold for the base rim (≈ #E7B859).
  static const List<double> gold = [0.80, 0.48, 0.10];

  /// Height of the gold rim in model units (metres). Every piece's base sits
  /// at y = 0 in its own geometry (the bishop's mitre slit is a separate part
  /// starting high up, so measuring from each part's own bottom would gild it).
  static const double rimHeight = 0.0042;

  /// Adds a per-vertex colour attribute: gold for the bottom rim of the base,
  /// cream everywhere else.
  static void _paintCreamAndGold(three.Mesh mesh) {
    final geometry = mesh.geometry;
    if (geometry == null) return;
    final dynamic position = geometry.getAttributeFromString('position');
    if (position == null) return;
    final count = position.count as int;
    if (count == 0) return;

    const rimTop = rimHeight;
    final colours = Float32List(count * 3);
    for (var i = 0; i < count; i++) {
      final y = (position.getY(i) as num).toDouble();
      final c = y <= rimTop ? gold : cream;
      colours[i * 3] = c[0];
      colours[i * 3 + 1] = c[1];
      colours[i * 3 + 2] = c[2];
    }
    geometry.setAttributeFromString(
      'color',
      three.Float32BufferAttribute.fromList(colours, 3, false),
    );
  }

  /// Equirectangular studio image reflected by the white pieces.
  static const String environmentName = 'studio_env';

  static Future<three.Texture> _load(String name, {required bool srgb}) async {
    final bytes = await rootBundle.load('$_dir/$name.jpg');
    final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final width = image.width, height = image.height;
    image.dispose();
    codec.dispose();
    if (rgba == null) throw StateError('could not decode $name');

    return three.Texture(
        three.ImageElement(
          data: rgba.buffer.asUint8List(),
          width: width,
          height: height,
        ),
      )
      // glTF texture convention.
      ..flipY = false
      ..wrapS = three.RepeatWrapping
      ..wrapT = three.RepeatWrapping
      ..magFilter = three.LinearFilter
      ..minFilter = three.LinearMipmapLinearFilter
      // Keeps the grain sharp at the board's oblique viewing angle.
      ..anisotropy = 8
      ..colorSpace = srgb ? three.SRGBColorSpace : three.NoColorSpace
      ..needsUpdate = true;
  }

  /// Texture files under `assets/models/textures/` (without `.jpg`).
  /// (The board's colour texture depends on the [BoardStyle]; see
  /// [BoardStyle.textureName].)
  static const List<String> assetNames = [
    'board_arm',
    'white_nor',
    'black_diff',
    'black_arm',
    'black_nor',
  ];
}
