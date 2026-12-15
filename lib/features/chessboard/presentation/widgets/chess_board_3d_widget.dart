import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:three_js/three_js.dart' as three;

import '../../../../shared/models/board_style.dart';
import '../../data/chess_set_textures.dart';

/// Real-time 3D chessboard rendered with three_js.
///
/// Uses the CC0 "Chess Set" model from Poly Haven (polyhaven.com/a/chess_set):
/// a marble board with sculpted Staunton pieces. Every piece in the model is a
/// separate node, so one template per role/colour is cloned onto the squares of
/// the current dartchess [Position].
///
/// It is a drop-in alternative to the flat 2D [ChessBoardWidget]: same inputs,
/// and taps are reported back through [onSquareTap].
class ChessBoard3DWidget extends StatefulWidget {
  const ChessBoard3DWidget({
    super.key,
    required this.position,
    required this.orientation,
    required this.onSquareTap,
    this.selectedSquare,
    this.legalDestinations = const {},
    this.lastMove,
    this.showLegalMoves = true,
    this.interactive = true,
    this.boardStyle = BoardStyle.walnut,
    this.onLoadProgress,
  });

  /// Look of the board (texture and finish).
  final BoardStyle boardStyle;

  final Position position;
  final Side orientation;
  final ValueChanged<Square> onSquareTap;
  final Square? selectedSquare;
  final Set<Square> legalDestinations;
  final NormalMove? lastMove;
  final bool showLegalMoves;
  final bool interactive;

  /// Loading progress (0..1) of the 3D scene; 1 once the first frame showing
  /// the board has been drawn (or loading failed).
  final ValueChanged<double>? onLoadProgress;

  @override
  State<ChessBoard3DWidget> createState() => _ChessBoard3DWidgetState();
}

class _ChessBoard3DWidgetState extends State<ChessBoard3DWidget>
    with WidgetsBindingObserver {
  static const String _modelAsset = 'assets/models/chess_set.glb';

  /// Width of one square in model units (metres).
  static const double _sq = 0.058;

  /// Height of the playing surface in model units.
  static const double _boardTop = 0.01739;

  three.ThreeJS? _three;
  bool _ready = false;
  String? _error;
  Size _surfaceSize = Size.zero;

  three.Object3D? _board;
  final Map<String, three.Object3D> _templates = {};
  final three.Group _pieceGroup = three.Group();
  final three.Group _overlayGroup = three.Group();

  /// Holds the board, pieces and highlights. The camera and lights never
  /// move; flipping the board turns this group instead, so both sides get the
  /// same (best) lighting and reflections.
  final three.Group _world = three.Group();
  bool _turned = false;
  final List<three.Object3D> _pieces = [];

  /// Square of each piece clone, keyed by object identity. (three_js's clone()
  /// shares the userData map between all clones of a template, so it cannot be
  /// used to tag individual pieces.)
  final Map<three.Object3D, Square> _pieceSquares = Map.identity();
  final three.Raycaster _raycaster = three.Raycaster();

  // Last move: unlit (so scene exposure can't dim it) amber fill + bright rim.
  late final three.MeshBasicMaterial _lastFromMat = _unlitMat(0xffb43a, 0.38);
  late final three.MeshBasicMaterial _lastToMat = _unlitMat(0xffb43a, 0.55);
  late final three.MeshBasicMaterial _lastRimMat = _unlitMat(0xffe27a, 0.95);

  three.MeshBasicMaterial _unlitMat(int color, double opacity) {
    return three.MeshBasicMaterial.fromMap({
      'color': color,
      'transparent': true,
      'opacity': opacity,
      'depthWrite': false,
      'toneMapped': false,
    });
  }

  // Selected square: solid gold tile; legal moves: cream dots (unlit, so the
  // colours read exactly as designed whatever the lighting).
  late final three.MeshBasicMaterial _selectedMat = _unlitMat(0xf2c14e, 0.88);
  late final three.MeshStandardMaterial _checkMat = _overlayMat(0xd64541, 0.55);
  late final three.MeshBasicMaterial _legalMat = _unlitMat(0x7cc8ff, 0.55);
  late final three.MeshBasicMaterial _legalCaptureMat =
      _unlitMat(0x7cc8ff, 0.72);

  three.MeshStandardMaterial _overlayMat(int color, double opacity) {
    return three.MeshStandardMaterial.fromMap({
      'color': color,
      'roughness': 0.9,
      'metalness': 0.0,
      'transparent': true,
      'opacity': opacity,
      'depthWrite': false,
    });
  }

  /// Frames still to draw. The scene is static between moves, so it is only
  /// re-rendered after something changes instead of on every display frame
  /// (continuous rendering at full device resolution made the app janky).
  int _dirtyFrames = 4;
  int _idleFrames = 0;

  void _markDirty() => _dirtyFrames = 3;

  Future<void> _renderIfNeeded(
    three.Scene scene,
    three.Camera camera,
    dynamic texture, [
    double? dt,
  ]) async {
    final viewer = _three;
    if (viewer == null) return;
    // Low-rate refresh as a safety net in case the GL surface was recreated.
    if (_dirtyFrames <= 0 && ++_idleFrames < 45) return;
    _idleFrames = 0;
    if (_dirtyFrames > 0) _dirtyFrames--;
    await viewer.render(scene, camera, texture);
    if (_ready && !_reportedLoaded) {
      _reportedLoaded = true;
      _reportProgress(1.0);
    }
  }

  bool _reportedLoaded = false;

  void _reportProgress(double value) {
    final callback = widget.onLoadProgress;
    if (callback == null || !mounted) return;
    callback(value);
  }

  three.ThreeJS _createViewer(Size size, double devicePixelRatio) {
    final viewer = three.ThreeJS(
      size: size,
      // No spinner of its own: the game screen shows one full-screen loading
      // percentage until the board is drawn.
      loadingWidget: const SizedBox.shrink(),
      onSetupComplete: () {
        _markDirty();
        if (mounted) setState(() {});
      },
      setup: _setup,
      settings: three.Settings(
        // Cap the render resolution: at 3x device density with 4x MSAA the GPU
        // cost is huge and the difference is invisible on a phone.
        // Full device resolution: the scene is only redrawn when it changes,
        // so sharp pieces no longer cost smoothness.
        screenResolution: devicePixelRatio,
        // Transparent so the board sits on the screen's marble-table backdrop.
        // The clear colour matches that marble in case alpha is unsupported.
        alpha: true,
        clearAlpha: 0.0,
        clearColor: 0x231710,
        antialias: true,
        enableShadowMap: false,
        toneMapping: three.ACESFilmicToneMapping,
        // Calibrated against a device capture: at 1.0 the warm lighting
        // overexposed the board (colours washed out / turned neon).
        toneMappingExposure: 0.65,
      ),
    );
    viewer.customRenderer = _renderIfNeeded;
    return viewer;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _markDirty();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant ChessBoard3DWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ready) return;
    final orientationChanged = widget.orientation != oldWidget.orientation;
    final boardChanged = widget.position.board != oldWidget.position.board;
    if (orientationChanged) _placeCamera();
    if (orientationChanged || boardChanged) _buildPieces();
    // The parent rebuilds often (clock ticks); only redo the highlights when
    // something they depend on actually changed.
    if (boardChanged ||
        widget.selectedSquare != oldWidget.selectedSquare ||
        widget.lastMove != oldWidget.lastMove ||
        widget.showLegalMoves != oldWidget.showLegalMoves ||
        widget.position.isCheck != oldWidget.position.isCheck ||
        !setEquals(widget.legalDestinations, oldWidget.legalDestinations)) {
      _buildOverlays();
    }
    if (orientationChanged) _markDirty();
    if (widget.boardStyle != _appliedStyle) _switchBoardStyle();
  }

  /// Style whose texture is on the board (or being loaded onto it).
  BoardStyle? _appliedStyle;

  Future<void> _switchBoardStyle() async {
    final board = _board;
    if (board == null) return;
    final style = widget.boardStyle;
    _appliedStyle = style;
    await ChessSetTextures.applyBoardStyle(board, style);
    if (mounted) _markDirty();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    try {
      _three?.dispose();
    } catch (e) {
      // Leaving before the GL scene finished initialising leaves three_js's
      // late fields unset; there is nothing to release in that case.
      debugPrint('ChessBoard3DWidget: dispose before setup completed: $e');
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Scene setup
  // ---------------------------------------------------------------------------

  Future<void> _setup() async {
    final viewer = _three!;
    _reportProgress(0.15); // GL context ready
    final scene = three.Scene();
    viewer.scene = scene;
    // Long lens from 3 m at 57° (far edge ≈ 90% of the near edge's width).
    // Solved from the model's bounds so the whole board, frame included,
    // spans 96% of the width and the back-rank pieces stay in view.
    viewer.camera = three.PerspectiveCamera(_vFov, _aspect, 1.0, 6.0);
    _placeCamera();

    // Warm lamp-lit lighting. Shadows are intentionally off.
    scene.add(three.AmbientLight(0xfff0dd, 0.45));
    scene.add(three.HemisphereLight(0xffe9cc, 0x3a2414, 0.45));

    final key = three.DirectionalLight(0xffe2b8, 1.9);
    key.position.setValues(0.35, 0.9, -0.45);
    scene.add(key);

    // Fill from the player's side so the polished wood and pieces catch highlights.
    final fill = three.DirectionalLight(0xffd9a0, 0.7);
    fill.position.setValues(-0.5, 0.6, -0.3);
    scene.add(fill);

    // Rim light from the far side, low: puts a bright glowing edge on the
    // silhouettes of both the white and the black pieces.
    final rim = three.DirectionalLight(0xfff4e0, 2.2);
    rim.position.setValues(0, 0.35, -1.0);
    scene.add(rim);

    // Soft frontal light so the faces turned to the player catch a
    // specular sheen instead of sitting in shade.
    final front = three.DirectionalLight(0xfff0e0, 0.45);
    front.position.setValues(0.3, 0.8, 1.0);
    scene.add(front);

    try {
      final watch = Stopwatch()..start();
      final gltf = await three.GLTFLoader().fromAsset(_modelAsset);
      final root = gltf!.scene;
      final modelMs = watch.elapsedMilliseconds;
      _reportProgress(0.55); // model parsed
      // Textures are decoded natively (see ChessSetTextures) — not by the glTF
      // loader, whose pure-Dart decode froze the UI for seconds.
      await ChessSetTextures.apply(root, boardStyle: widget.boardStyle);
      _appliedStyle = widget.boardStyle;
      _reportProgress(0.85); // textures decoded
      debugPrint(
        'ChessBoard3D: model ${modelMs}ms, '
        'textures ${watch.elapsedMilliseconds - modelMs}ms',
      );

      final board = root.getObjectByName('board');
      if (board == null) throw StateError('board node missing from model');
      scene.add(_world);
      _world.add(board);
      _board = board;

      for (final side in Side.values) {
        for (final role in Role.values) {
          final node = root.getObjectByName(_nodeName(role, side));
          if (node == null) {
            throw StateError('${_nodeName(role, side)} missing from model');
          }
          _templates[_key(role, side)] = node;
        }
      }
    } catch (e) {
      _error = 'Could not load 3D model: $e';
      _reportProgress(1.0); // reveal the error instead of loading forever
      return;
    }

    _world.add(_pieceGroup);
    _world.add(_overlayGroup);
    _ready = true;
    _buildPieces();
    _buildOverlays();
  }

  /// Viewport width / height. From 57° the board is wider than it is tall, so
  /// the view is a matching rectangle rather than a square (no empty bands).
  /// Narrower than the board's true 1.2323 so the same vertical field of view
  /// zooms in ~20%: the playing squares fill the width and only the outer
  /// frame is trimmed at the sides.
  static const double _aspect = 1.03;

  /// Vertical field of view (degrees) for that viewport.
  static const double _vFov = 9.415;

  /// Positions the camera behind the player's side, looking down at the board
  /// at 57° from 3 m.
  void _placeCamera() {
    final viewer = _three;
    if (viewer == null) return;
    // White sits at -z in the model, so the board is turned 180° to bring
    // White's side to the camera.
    _turned = widget.orientation == Side.white;
    _world.rotation.y = _turned ? math.pi : 0;
    final camera = viewer.camera;
    camera.position.setValues(0, 2.5160, 1.6419);
    camera.lookAt(three.Vector3(0, 0, 0.008));
  }

  static String _nodeName(Role role, Side side) {
    final colour = side == Side.white ? 'white' : 'black';
    return switch (role) {
      Role.king => 'piece_king_$colour',
      Role.queen => 'piece_queen_$colour',
      Role.rook => 'piece_rook_${colour}_01',
      Role.bishop => 'piece_bishop_${colour}_01',
      Role.knight => 'piece_knight_${colour}_01',
      Role.pawn => 'piece_pawn_${colour}_01',
    };
  }

  static String _key(Role role, Side side) => '${side.name}_${role.name}';

  // ---------------------------------------------------------------------------
  // Coordinate mapping
  // ---------------------------------------------------------------------------

  /// World (x, z) of a square's centre. White sits at -z; a1 is the dark corner
  /// at +x, so the a-file is on White's left when viewed from White's camera.
  (double, double) _squareToWorld(Square square) {
    return ((3.5 - square.file.value) * _sq, (square.rank.value - 3.5) * _sq);
  }

  Square? _worldToSquare(double x, double z) {
    final file = (3.5 - x / _sq).round();
    final rank = (z / _sq + 3.5).round();
    if (file < 0 || file > 7 || rank < 0 || rank > 7) return null;
    return Square.fromCoords(File(file), Rank(rank));
  }

  // ---------------------------------------------------------------------------
  // Pieces
  // ---------------------------------------------------------------------------

  void _buildPieces() {
    _markDirty();
    // Clones share geometry/materials with the templates, so only detach them.
    _pieceGroup.clear();
    _pieces.clear();
    _pieceSquares.clear();

    final board = widget.position.board;
    for (final square in Square.values) {
      final piece = board.pieceAt(square);
      if (piece == null) continue;
      final template = _templates[_key(piece.role, piece.color)];
      if (template == null) continue;
      final clone = template.clone();
      final (x, z) = _squareToWorld(square);
      clone.position.setValues(x, _boardTop, z);
      _pieceSquares[clone] = square;
      _pieceGroup.add(clone);
      _pieces.add(clone);
    }
  }

  // ---------------------------------------------------------------------------
  // Highlights (selection, last move, legal targets, check)
  // ---------------------------------------------------------------------------

  void _buildOverlays() {
    _markDirty();
    for (final child in List<three.Object3D>.from(_overlayGroup.children)) {
      if (child is three.Mesh) child.geometry?.dispose();
    }
    _overlayGroup.clear();

    void addPlane(Square square, three.Material material) {
      final mesh = three.Mesh(
        three.PlaneGeometry(_sq * 0.96, _sq * 0.96),
        material,
      );
      final (x, z) = _squareToWorld(square);
      mesh.position.setValues(x, _boardTop + 0.0004, z);
      mesh.rotation.x = -math.pi / 2;
      _overlayGroup.add(mesh);
    }

    /// Bright frame just inside a square's edges.
    void addRim(Square square, three.Material material) {
      final (x, z) = _squareToWorld(square);
      const w = _sq * 0.94;
      const t = _sq * 0.075;
      for (final (dx, dz, sx, sz) in [
        (0.0, (w - t) / 2, w, t),
        (0.0, -(w - t) / 2, w, t),
        ((w - t) / 2, 0.0, t, w),
        (-(w - t) / 2, 0.0, t, w),
      ]) {
        final strip = three.Mesh(three.PlaneGeometry(sx, sz), material);
        strip.position.setValues(x + dx, _boardTop + 0.0006, z + dz);
        strip.rotation.x = -math.pi / 2;
        _overlayGroup.add(strip);
      }
    }

    final last = widget.lastMove;
    if (last != null) {
      addPlane(last.from, _lastFromMat);
      addPlane(last.to, _lastToMat);
      addRim(last.from, _lastRimMat);
      addRim(last.to, _lastRimMat);
    }
    if (widget.selectedSquare != null) {
      addPlane(widget.selectedSquare!, _selectedMat);
    }
    if (widget.position.isCheck) {
      final king = widget.position.board.kingOf(widget.position.turn);
      if (king != null) addPlane(king, _checkMat);
    }
    if (widget.showLegalMoves) {
      final board = widget.position.board;
      // Each reachable square is tinted light blue (stronger on captures).
      for (final target in widget.legalDestinations) {
        final capture = board.pieceAt(target) != null;
        addPlane(target, capture ? _legalCaptureMat : _legalMat);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Picking
  // ---------------------------------------------------------------------------

  void _handleTapUp(TapUpDetails details) {
    final viewer = _three;
    final board = _board;
    if (!_ready || viewer == null || board == null || !widget.interactive) {
      return;
    }
    if (_surfaceSize.isEmpty) return;

    final local = details.localPosition;
    final ndc = three.Vector2(
      (local.dx / _surfaceSize.width) * 2 - 1,
      -(local.dy / _surfaceSize.height) * 2 + 1,
    );
    _raycaster.setFromCamera(ndc, viewer.camera);

    // Taps select the square under the finger on the board surface, ignoring
    // the piece models: tall pieces visually overlap the square behind them
    // (e.g. the king covering e2), and hitting them would steal the tap.
    final ray = _raycaster.ray;
    final origin = ray.origin, dir = ray.direction;
    if (dir.y.abs() < 1e-9) return;
    final t = (_boardTop - origin.y) / dir.y;
    if (t <= 0) return;
    final x = origin.x + dir.x * t, z = origin.z + dir.z * t;
    // Undo the board's 180° turn to get model coordinates.
    final square = _turned ? _worldToSquare(-x, -z) : _worldToSquare(x, z);
    if (square != null) widget.onSquareTap(square);
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : constraints.maxHeight;
        final maxH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : constraints.maxWidth;
        final width = math.min(maxW, maxH * _aspect).floorToDouble();
        final height = (width / _aspect).floorToDouble();
        if (width <= 0 || height <= 0) return const SizedBox.shrink();

        // The viewer must be told its size; otherwise it renders at full-screen
        // size and only the middle of the image shows inside this box.
        _three ??= _createViewer(
          Size(width, height),
          MediaQuery.devicePixelRatioOf(context),
        );
        _surfaceSize = Size(width, height);

        return Center(
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: _handleTapUp,
                  child: _three!.build(),
                ),
                if (_error != null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
