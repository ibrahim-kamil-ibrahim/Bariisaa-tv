import 'dart:async';
import 'dart:math' as math;
import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/widgets/content_cards.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/models/models.dart';

// ═══════════════════════════════════════════════════════════════
//  BooksScreen supporting widgets
// ═══════════════════════════════════════════════════════════════

/// Horizontally scrollable genre filter chips ("All" + categories).
class GenreFilterChips extends StatelessWidget {
  final List<CategoryModel> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelected;

  const GenreFilterChips({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  /// Only categories that actually contain books are useful as filters.
  /// The CMS also returns content-type categories (Music, Habits, ?) with
  /// zero books; listing them made every selection produce an empty list.
  List<CategoryModel> get _bookCategories =>
      categories.where((c) => c.bookCount > 0).toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final options = _bookCategories;
    if (options.isEmpty && selectedId == null) {
      // No genre data yet: keep the section label, drop the dead filter.
      return Text(
        'Books',
        style: AppStyles.baloo2(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: CalmTokens.ink,
        ),
      );
    }

    var selectedName = 'All genres';
    if (selectedId != null) {
      for (final c in categories) {
        if (c.id == selectedId) {
          selectedName = c.name;
          break;
        }
      }
    }

    return Row(
      children: [
        Text(
          'Books',
          style: AppStyles.baloo2(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: CalmTokens.ink,
          ),
        ),
        const Spacer(),
        Semantics(
          container: true,
          button: true,
          label: 'Filter books, $selectedName',
          onTap: () => _openFilter(context),
          child: ExcludeSemantics(
            child: AnimatedPressable(
              onTap: () => _openFilter(context),
              pressedScale: 0.96,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: CalmTokens.surfaceCard,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: CalmTokens.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const KidIcon(KidIcons.tune_rounded,
                      size: 18,
                      color: CalmTokens.inkMuted,
                    ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 150),
                      child: Text(
                        selectedName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: CalmTokens.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const KidIcon(KidIcons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: CalmTokens.inkMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openFilter(BuildContext context) {
    showBariisaaSheet(
      context: context,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: CalmTokens.surfaceCard,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(CalmTokens.radiusSheet),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: CalmTokens.lineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
                child: Row(
                  children: [
                    Text(
                      'Filter books',
                      style: AppStyles.baloo2(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: CalmTokens.ink,
                      ),
                    ),
                    const Spacer(),
                    if (selectedId != null)
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onSelected(null);
                        },
                        child: Text(
                          'Clear',
                          style: AppStyles.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: CalmTokens.sky,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.5,
                ),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 12),
                  children: [
                    _option(ctx, null, 'All genres'),
                    for (final c in _bookCategories)
                      _option(ctx, c.id, c.name),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(BuildContext ctx, String? id, String label) {
    final selected = selectedId == id;
    return ListTile(
      onTap: () {
        Navigator.pop(ctx);
        onSelected(id);
      },
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: Text(
        label,
        style: AppStyles.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: selected ? CalmTokens.ink : CalmTokens.inkMuted,
        ),
      ),
      trailing: selected
          ? const KidIcon(KidIcons.check_rounded, color: CalmTokens.mint)
          : null,
    );
  }
}

/// Compact hub of every content destination, shown at the top of Library.
class LibraryContentGrid extends StatelessWidget {
  const LibraryContentGrid({super.key});

  static const _items = <_LibraryDestination>[
    _LibraryDestination(
      kind: _HubTileKind.books,
      label: 'Books',
      icon: KidIcons.menu_book_rounded,
      route: null,
      gradient: [Color(0xFFFFD54F), Color(0xFFFF9800)],
      shadowColor: Color(0xFFFF9800),
      labelColor: CalmTokens.ink,
    ),
    _LibraryDestination(
      kind: _HubTileKind.anasheed,
      label: 'Anasheed',
      icon: KidIcons.music_note_rounded,
      route: AppRoutes.music,
      gradient: [Color(0xFFFF7EB3), Color(0xFFFF4D8D)],
      shadowColor: Color(0xFFFF4D8D),
      labelColor: Colors.white,
    ),
    _LibraryDestination(
      kind: _HubTileKind.storytelling,
      label: 'Storytelling',
      icon: KidIcons.auto_stories_rounded,
      route: AppRoutes.storytelling,
      gradient: [Color(0xFFB388FF), Color(0xFF7C4DFF)],
      shadowColor: Color(0xFF7C4DFF),
      labelColor: Colors.white,
    ),
    _LibraryDestination(
      kind: _HubTileKind.doctor,
      label: 'My Doctor',
      icon: KidIcons.medical_services_rounded,
      route: AppRoutes.myDoctor,
      gradient: [Color(0xFF56E39F), CalmTokens.mint],
      shadowColor: CalmTokens.mint,
      labelColor: Colors.white,
    ),
    _LibraryDestination(
      kind: _HubTileKind.captain,
      label: 'My Captain',
      icon: KidIcons.shield_rounded,
      route: AppRoutes.myCaptain,
      gradient: [Color(0xFF5AC8FA), CalmTokens.sky],
      shadowColor: CalmTokens.sky,
      labelColor: Colors.white,
    ),
    _LibraryDestination(
      kind: _HubTileKind.habits,
      label: 'Habits',
      icon: KidIcons.task_alt_rounded,
      route: AppRoutes.habits,
      gradient: [Color(0xFFFF8A7A), CalmTokens.coral],
      shadowColor: CalmTokens.coral,
      labelColor: Colors.white,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: _items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, i) => _AnimatedHubTile(
        item: _items[i],
        index: i,
      ),
    );
  }
}

enum _HubTileKind { books, anasheed, storytelling, doctor, captain, habits }

class _LibraryDestination {
  final _HubTileKind kind;
  final String label;
  final IconData icon;
  final String? route;
  final List<Color> gradient;
  final Color shadowColor;
  final Color labelColor;

  const _LibraryDestination({
    required this.kind,
    required this.label,
    required this.icon,
    required this.route,
    required this.gradient,
    required this.shadowColor,
    required this.labelColor,
  });
}

class _AnimatedHubTile extends StatefulWidget {
  final _LibraryDestination item;
  final int index;

  const _AnimatedHubTile({
    required this.item,
    required this.index,
  });

  @override
  State<_AnimatedHubTile> createState() => _AnimatedHubTileState();
}

class _AnimatedHubTileState extends State<_AnimatedHubTile>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final Animation<double> _entranceScale;
  late final Animation<double> _entranceOpacity;

  late final AnimationController _idleCtrl;
  Timer? _entranceTimer;
  bool _pressed = false;
  bool _entering = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _entranceScale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl, curve: Curves.elasticOut),
    );
    _entranceOpacity = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );

    // Subtle, staggered-phase loop per tile (pauses when off-screen via TickerMode).
    _idleCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 2400 + (widget.index % 3) * 280),
      value: (widget.index * 0.17) % 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _entranceTimer?.cancel();
      _entranceCtrl.value = 1.0;
      _idleCtrl.stop();
    } else {
      if (!_entranceCtrl.isCompleted && _entranceTimer == null) {
        _entranceTimer = Timer(
          Duration(milliseconds: widget.index * 65),
          () {
            if (mounted) _entranceCtrl.forward();
          },
        );
      }
      if (!_idleCtrl.isAnimating) {
        _idleCtrl.repeat();
      }
    }
  }

  @override
  void dispose() {
    _entranceTimer?.cancel();
    _entranceCtrl.dispose();
    _idleCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    final route = widget.item.route;
    if (route == null || _entering) return;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    unawaited(HapticFeedback.lightImpact());

    if (reduceMotion) {
      context.push(route);
      return;
    }

    setState(() {
      _pressed = false;
      _entering = true;
    });

    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null
        ? box.localToGlobal(box.size.center(Offset.zero))
        : MediaQuery.sizeOf(context).center(Offset.zero);

    final overlay = Overlay.maybeOf(context);
    OverlayEntry? entry;
    if (overlay != null) {
      entry = OverlayEntry(
        builder: (_) => _WorldEntryBurst(
          origin: origin,
          colors: widget.item.gradient,
        ),
      );
      overlay.insert(entry);
    }

    await Future.delayed(const Duration(milliseconds: 170));
    if (mounted) {
      setState(() => _entering = false);
      unawaited(context.push(route));
    }

    await Future.delayed(const Duration(milliseconds: 260));
    entry?.remove();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final current = item.route == null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final tileScale = _entering
        ? 1.06
        : (_pressed && !reduceMotion ? 0.90 : 1.0);

    return Semantics(
      selected: current,
      button: !current,
      label: item.label,
      child: FadeTransition(
        opacity: _entranceOpacity,
        child: ScaleTransition(
          scale: _entranceScale,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: !current && !reduceMotion
                ? (_) => setState(() => _pressed = true)
                : null,
            onTapUp: !current && !reduceMotion
                ? (_) => setState(() => _pressed = false)
                : null,
            onTapCancel: !current && !reduceMotion
                ? () => setState(() => _pressed = false)
                : null,
            onTap: current ? null : _handleTap,
            child: AnimatedScale(
              scale: tileScale,
              duration: Duration(milliseconds: _pressed ? 110 : 280),
              curve: _pressed ? Curves.easeOut : Curves.elasticOut,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: item.gradient,
                  ),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: current ? CalmTokens.ink.withValues(alpha: 0.35) : Colors.white,
                    width: current ? 3.5 : 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: item.shadowColor.withValues(alpha: 0.32),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Soft highlight gloss in top-left corner
                    Positioned(
                      top: -12,
                      left: -12,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                    ),
                    if (current)
                      Positioned(
                        top: -4,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: const KidIcon(
                            KidIcons.star_rounded,
                            size: 14,
                            color: Color(0xFFFF9800),
                          ),
                        ),
                      ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Center(
                            child: AnimatedScale(
                              scale: _entering ? 1.28 : 1.0,
                              duration: const Duration(milliseconds: 170),
                              curve: Curves.easeOutBack,
                              child: _IdleHeroIcon(
                                item: item,
                                animation: _idleCtrl,
                                reduceMotion: reduceMotion,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyles.nunito(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: item.labelColor,
                            shadows: item.labelColor == Colors.white
                                ? [
                                    Shadow(
                                      color: Colors.black.withValues(alpha: 0.18),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IdleHeroIcon extends StatelessWidget {
  final _LibraryDestination item;
  final Animation<double> animation;
  final bool reduceMotion;

  const _IdleHeroIcon({
    required this.item,
    required this.animation,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) {
      return RepaintBoundary(
        child: CustomPaint(
          size: const Size.square(56),
          painter: _Hub3DPainter(kind: item.kind, progress: 0),
        ),
      );
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          return CustomPaint(
            size: const Size.square(56),
            painter: _Hub3DPainter(
              kind: item.kind,
              progress: animation.value,
            ),
          );
        },
      ),
    );
  }
}

/// 3D multi-part painter in the same 200×200 style as [Nav3DPainter]:
/// each icon's parts separate / pop open and smoothly come back together.
class _Hub3DPainter extends CustomPainter {
  final _HubTileKind kind;
  final double progress;

  _Hub3DPainter({required this.kind, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 200;
    canvas.save();
    canvas.scale(scale);
    final p = progress.clamp(0.0, 1.0).toDouble();

    switch (kind) {
      case _HubTileKind.books:
        _books(canvas, p);
      case _HubTileKind.anasheed:
        _anasheed(canvas, p);
      case _HubTileKind.storytelling:
        _storytelling(canvas, p);
      case _HubTileKind.doctor:
        _doctor(canvas, p);
      case _HubTileKind.captain:
        _captain(canvas, p);
      case _HubTileKind.habits:
        _habits(canvas, p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Hub3DPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.progress != progress;

  Paint _fill(int color, [double opacity = 1]) =>
      Paint()..color = Color(color).withValues(alpha: opacity);

  Paint _stroke(int color, double width, [double opacity = 1]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = Color(color).withValues(alpha: opacity);

  void _roundedRect(
    Canvas canvas,
    Rect rect,
    double radius,
    Paint paint, {
    bool stroke = false,
  }) {
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    if (stroke) {
      canvas.drawRRect(rrect, paint..style = PaintingStyle.stroke);
    } else {
      canvas.drawRRect(rrect, paint);
    }
  }

  double _frames(double p, List<Offset> frames) {
    if (p <= frames.first.dx) return frames.first.dy;
    for (var i = 1; i < frames.length; i++) {
      if (p <= frames[i].dx) {
        final span = frames[i].dx - frames[i - 1].dx;
        final t = span <= 0 ? 1.0 : (p - frames[i - 1].dx) / span;
        return frames[i - 1].dy +
            (frames[i].dy - frames[i - 1].dy) *
                Curves.easeInOut.transform(t.clamp(0.0, 1.0));
      }
    }
    return frames.last.dy;
  }

  double _split(double p) => _frames(p, const [
        Offset(0.0, 0.0),
        Offset(0.28, 1.0),
        Offset(0.55, 1.0),
        Offset(0.85, 0.0),
        Offset(1.0, 0.0),
      ]);

  void _starPath(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  // ── 1. Books: left/right pages split open outward + bookmark pops up ─────
  void _books(Canvas canvas, double p) {
    final s = _split(p);

    // Soft shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 174), width: 132, height: 16),
      _fill(0xFF1F2A4A, 0.14),
    );

    // Back cover
    _roundedRect(
      canvas,
      const Rect.fromLTWH(24, 54, 152, 108),
      14,
      _fill(0xFF1E3A8A),
    );

    // Left page (slides & tilts left on split)
    canvas.save();
    canvas.translate(-14 * s, -8 * s);
    canvas.translate(62, 104);
    canvas.rotate(-0.10 * s);
    canvas.translate(-62, -104);
    _roundedRect(
      canvas,
      const Rect.fromLTWH(32, 46, 66, 106),
      10,
      _fill(0xFFFFFFFF),
    );
    canvas.drawLine(const Offset(44, 72), const Offset(82, 72), _stroke(0xFFCBD5E1, 5));
    canvas.drawLine(const Offset(44, 92), const Offset(82, 92), _stroke(0xFFCBD5E1, 5));
    canvas.drawLine(const Offset(44, 112), const Offset(72, 112), _stroke(0xFFCBD5E1, 5));
    canvas.restore();

    // Right page (slides & tilts right on split)
    canvas.save();
    canvas.translate(14 * s, -8 * s);
    canvas.translate(138, 104);
    canvas.rotate(0.10 * s);
    canvas.translate(-138, -104);
    _roundedRect(
      canvas,
      const Rect.fromLTWH(102, 46, 66, 106),
      10,
      _fill(0xFFFFF8E1),
    );
    canvas.drawLine(const Offset(118, 72), const Offset(154, 72), _stroke(0xFFF59E0B, 5, 0.55));
    canvas.drawLine(const Offset(118, 92), const Offset(154, 92), _stroke(0xFFF59E0B, 5, 0.55));
    canvas.drawLine(const Offset(118, 112), const Offset(144, 112), _stroke(0xFFF59E0B, 5, 0.55));
    canvas.restore();

    // Center spine + popping bookmark ribbon
    canvas.save();
    canvas.translate(0, -18 * s);
    final ribbon = Path()
      ..moveTo(92, 34)
      ..lineTo(108, 34)
      ..lineTo(108, 78)
      ..lineTo(100, 68)
      ..lineTo(92, 78)
      ..close();
    canvas.drawPath(ribbon, _fill(0xFFEF4444));
    canvas.restore();

    _roundedRect(
      canvas,
      const Rect.fromLTWH(94, 48, 12, 112),
      6,
      _fill(0xFF1D4ED8),
    );
  }

  // ── 2. Anasheed: 3D double music note whose heads & beam split apart ──────
  void _anasheed(Canvas canvas, double p) {
    final s = _split(p);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 174), width: 120, height: 16),
      _fill(0xFF1F2A4A, 0.14),
    );

    // Top beam (lifts up)
    canvas.save();
    canvas.translate(0, -16 * s);
    final beam = Path()
      ..moveTo(76, 52)
      ..lineTo(154, 38)
      ..lineTo(154, 62)
      ..lineTo(76, 76)
      ..close();
    canvas.drawPath(beam, _fill(0xFFFFFFFF));
    canvas.drawPath(beam, _stroke(0xFFFDE68A, 3));
    canvas.restore();

    // Left note stem + head (moves down-left)
    canvas.save();
    canvas.translate(-14 * s, 8 * s);
    _roundedRect(canvas, const Rect.fromLTWH(76, 56, 14, 86), 7, _fill(0xFFFFFFFF));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(66, 142), width: 46, height: 34),
      _fill(0xFFFFD54F),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(60, 136), width: 16, height: 10),
      _fill(0xFFFFFFFF, 0.7),
    );
    canvas.restore();

    // Right note stem + head (moves down-right)
    canvas.save();
    canvas.translate(14 * s, 8 * s);
    _roundedRect(canvas, const Rect.fromLTWH(140, 44, 14, 86), 7, _fill(0xFFFFFFFF));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(130, 130), width: 46, height: 34),
      _fill(0xFFFFD54F),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(124, 124), width: 16, height: 10),
      _fill(0xFFFFFFFF, 0.7),
    );
    canvas.restore();

    // Small floating note pops out on split
    if (s > 0.05) {
      canvas.save();
      canvas.translate(16 * s, -22 * s);
      canvas.drawCircle(const Offset(164, 42), 8 * s, _fill(0xFFFFF59D));
      canvas.restore();
    }
  }

  // ── 3. Storytelling: open book + 3 magic stars burst out & return ────────
  void _storytelling(Canvas canvas, double p) {
    final s = _split(p);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 174), width: 126, height: 16),
      _fill(0xFF1F2A4A, 0.14),
    );

    // Book base
    _roundedRect(canvas, const Rect.fromLTWH(28, 86, 144, 76), 14, _fill(0xFF4C1D95));

    // Left & right pages fan open
    canvas.save();
    canvas.translate(-10 * s, 0);
    _roundedRect(canvas, const Rect.fromLTWH(34, 80, 64, 72), 10, _fill(0xFFFFFFFF));
    canvas.restore();

    canvas.save();
    canvas.translate(10 * s, 0);
    _roundedRect(canvas, const Rect.fromLTWH(102, 80, 64, 72), 10, _fill(0xFFFEF3C7));
    canvas.restore();

    // Center star bursts upward
    canvas.save();
    canvas.translate(0, -24 * s);
    _starPath(canvas, const Offset(100, 56), 24 + 5 * s, _fill(0xFFFFD54F));
    canvas.restore();

    // Left & right stars fan outward & return
    canvas.save();
    canvas.translate(-22 * s, -16 * s);
    _starPath(canvas, const Offset(60, 64), 15 + 3 * s, _fill(0xFFFFFFFF));
    canvas.restore();

    canvas.save();
    canvas.translate(22 * s, -16 * s);
    _starPath(canvas, const Offset(140, 64), 15 + 3 * s, _fill(0xFFFFFFFF));
    canvas.restore();
  }

  // ── 4. My Doctor: medical kit whose handle, cross & heart pop apart ──────
  void _doctor(Canvas canvas, double p) {
    final s = _split(p);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 174), width: 128, height: 16),
      _fill(0xFF1F2A4A, 0.14),
    );

    // Handle lifts up
    canvas.save();
    canvas.translate(0, -16 * s);
    _roundedRect(
      canvas,
      const Rect.fromLTWH(70, 36, 60, 32),
      12,
      _stroke(0xFFFFFFFF, 12),
      stroke: true,
    );
    canvas.restore();

    // Kit body
    _roundedRect(canvas, const Rect.fromLTWH(28, 62, 144, 100), 22, _fill(0xFFFFFFFF));
    _roundedRect(canvas, const Rect.fromLTWH(28, 62, 144, 24), 16, _fill(0xFFE2E8F0));

    // Red/coral cross pops forward & rotates slightly
    canvas.save();
    canvas.translate(100, 118);
    canvas.scale(1 + 0.16 * s);
    canvas.translate(-100, -118);
    _roundedRect(canvas, const Rect.fromLTWH(88, 90, 24, 56), 6, _fill(0xFFEF4444));
    _roundedRect(canvas, const Rect.fromLTWH(72, 106, 56, 24), 6, _fill(0xFFEF4444));
    canvas.restore();

    // Heart badge pops out top-right
    canvas.save();
    canvas.translate(14 * s, -16 * s);
    final heart = Path()
      ..moveTo(154, 68)
      ..cubicTo(154, 56, 138, 56, 138, 68)
      ..cubicTo(138, 80, 154, 90, 154, 94)
      ..cubicTo(154, 90, 170, 80, 170, 68)
      ..cubicTo(170, 56, 154, 56, 154, 68)
      ..close();
    canvas.drawPath(heart, _fill(0xFFFF4D8D));
    canvas.restore();
  }

  // ── 5. My Captain: layered 3D shield + rings + center star split apart ───
  void _captain(Canvas canvas, double p) {
    final s = _split(p);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 176), width: 112, height: 16),
      _fill(0xFF1F2A4A, 0.14),
    );

    // Outer shield shell
    final shield = Path()
      ..moveTo(100, 24)
      ..lineTo(166, 50)
      ..quadraticBezierTo(166, 130, 100, 168)
      ..quadraticBezierTo(34, 130, 34, 50)
      ..close();
    canvas.drawPath(shield, _fill(0xFFFFFFFF));

    // Inner blue/gold ring expands slightly
    canvas.save();
    canvas.translate(100, 98);
    canvas.scale(1 + 0.08 * s);
    canvas.translate(-100, -98);
    canvas.drawCircle(const Offset(100, 98), 44, _fill(0xFF1D4ED8));
    canvas.drawCircle(const Offset(100, 98), 32, _fill(0xFF60A5FA));
    canvas.restore();

    // Center star pops forward & rotates
    canvas.save();
    canvas.translate(100, 98 - 10 * s);
    canvas.scale(1 + 0.22 * s);
    canvas.rotate(0.25 * s);
    canvas.translate(-100, -98);
    _starPath(canvas, const Offset(100, 98), 22, _fill(0xFFFFD54F));
    canvas.restore();
  }

  // ── 6. Habits: checklist card + checkmark + star pop apart & rejoin ──────
  void _habits(Canvas canvas, double p) {
    final s = _split(p);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 174), width: 120, height: 16),
      _fill(0xFF1F2A4A, 0.14),
    );

    // Back card tilts left
    canvas.save();
    canvas.translate(-10 * s, 4 * s);
    canvas.translate(100, 102);
    canvas.rotate(-0.08 * s);
    canvas.translate(-100, -102);
    _roundedRect(canvas, const Rect.fromLTWH(40, 34, 120, 128), 22, _fill(0xFFFDE68A));
    canvas.restore();

    // Front white card tilts right
    canvas.save();
    canvas.translate(6 * s, -4 * s);
    _roundedRect(canvas, const Rect.fromLTWH(40, 34, 120, 128), 22, _fill(0xFFFFFFFF));
    // Checkmark pops forward
    final check = Path()
      ..moveTo(70, 102)
      ..lineTo(92, 124)
      ..lineTo(132, 78);
    canvas.drawPath(check, _stroke(0xFF10B981, 16 + 3 * s));
    canvas.restore();

    // Golden star pops up-right
    canvas.save();
    canvas.translate(16 * s, -18 * s);
    _starPath(canvas, const Offset(152, 46), 18 + 4 * s, _fill(0xFFFFD54F));
    canvas.restore();
  }
}

class _WorldEntryBurst extends StatefulWidget {
  final Offset origin;
  final List<Color> colors;

  const _WorldEntryBurst({
    required this.origin,
    required this.colors,
  });

  @override
  State<_WorldEntryBurst> createState() => _WorldEntryBurstState();
}

class _WorldEntryBurstState extends State<_WorldEntryBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _expand;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..forward();
    _expand = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _fade = Tween<double>(begin: 0.92, end: 0.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final maxRadius = math.sqrt(screen.width * screen.width + screen.height * screen.height);

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final radius = 28 + (_expand.value * maxRadius);
          return Opacity(
            opacity: _fade.value,
            child: Stack(
              children: [
                Positioned(
                  left: widget.origin.dx - radius,
                  top: widget.origin.dy - radius,
                  width: radius * 2,
                  height: radius * 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: widget.colors),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// "Continue Reading/Listening" horizontal shelf.
class ContinueReadingRow extends StatelessWidget {
  final List<BookModel> books;
  final void Function(BookModel) onTap;
  const ContinueReadingRow({
    super.key,
    required this.books,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (books.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CalmSectionHeader(
          title: 'Continue',
          padding: EdgeInsets.zero,
        ),
        SizedBox(
          height: 250,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: books.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final book = books[index];
              final resolvedCover = book.coverUrl != null
                  ? AppConstants.resolveUrl(book.coverUrl!)
                  : null;
              return SizedBox(
                width: 168,
                child: book.audioFile != null
                    ? AudioBookCard(
                        title: book.title,
                        coverUrl: resolvedCover,
                        author: book.authors.isNotEmpty
                            ? book.authors.first.name
                            : null,
                        rating: book.avgRating,
                        durationSeconds: book.audioFile?.durationSeconds,
                        isPremium: book.isPremium,
                        isLocked: book.isLocked ?? false,
                        onTap: () => onTap(book),
                      )
                    : EbookCard(
                        title: book.title,
                        coverUrl: resolvedCover,
                        author: book.authors.isNotEmpty
                            ? book.authors.first.name
                            : null,
                        rating: book.avgRating,
                        isPremium: book.isPremium,
                        isLocked: book.isLocked ?? false,
                        onTap: () => onTap(book),
                      ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

/// "Author Spotlight" horizontal shelf.
class AuthorSpotlightRow extends StatelessWidget {  final List<AuthorModel> authors;
  final void Function(AuthorModel) onTap;
  const AuthorSpotlightRow({
    super.key,
    required this.authors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (authors.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CalmSectionHeader(
          title: 'Author Spotlight',
          padding: EdgeInsets.zero,
        ),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: authors.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final author = authors[index];
              final hasPhoto = author.photoUrl != null &&
                  author.photoUrl!.trim().isNotEmpty;
              final resolvedPhoto = hasPhoto
                  ? AppConstants.resolveUrl(author.photoUrl!)
                  : null;
              final initial =
                  author.name.isNotEmpty ? author.name[0].toUpperCase() : '?';
              return _SpotlightTile(
                index: index,
                onTap: () => onTap(author),
                child: Container(
                  width: 130,
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(CalmTokens.radiusCard),
                    boxShadow: CalmTokens.cardShadow,
                  ),
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(CalmTokens.radiusCard),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasPhoto)
                          CachedNetworkImage(
                            imageUrl: resolvedPhoto!,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => Container(
                              color: CalmTokens.surfaceMuted,
                            ),
                            errorWidget: (_, _, _) =>
                                _buildFallback(initial),
                          )
                        else
                          _buildFallback(initial),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Color(0xCC1F2A4A),
                              ],
                              stops: [0.35, 1.0],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                author.name,
                                style: AppStyles.baloo2(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.white,
                                  height: 1.1,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'View Profile',
                                style: AppStyles.nunito(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildFallback(String initial) {
    return Container(
      color: CalmTokens.surfaceMuted,
      child: Center(
        child: Text(
          initial,
          style: AppStyles.baloo2(
            fontSize: 40,
            fontWeight: FontWeight.w800,
            color: CalmTokens.inkFaint,
          ),
        ),
      ),
    );
  }
}

/// Author Spotlight card with the same animation language as the Library
/// "Content" tiles: a staggered elastic pop-in, a gentle looping 3D sway,
/// and springy press feedback. Honours the OS "reduce motion" setting.
class _SpotlightTile extends StatefulWidget {
  final int index;
  final VoidCallback onTap;
  final Widget child;

  const _SpotlightTile({
    required this.index,
    required this.onTap,
    required this.child,
  });

  @override
  State<_SpotlightTile> createState() => _SpotlightTileState();
}

class _SpotlightTileState extends State<_SpotlightTile>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final Animation<double> _entranceScale;
  late final Animation<double> _entranceOpacity;
  late final AnimationController _idleCtrl;
  Timer? _entranceTimer;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _entranceScale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl, curve: Curves.elasticOut),
    );
    _entranceOpacity = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );

    // Staggered-phase idle loop per card (pauses off-screen via TickerMode).
    _idleCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 2600 + (widget.index % 3) * 300),
      value: (widget.index * 0.23) % 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _entranceTimer?.cancel();
      _entranceCtrl.value = 1.0;
      _idleCtrl.stop();
    } else {
      if (!_entranceCtrl.isCompleted && _entranceTimer == null) {
        _entranceTimer = Timer(
          Duration(milliseconds: widget.index * 65),
          () {
            if (mounted) _entranceCtrl.forward();
          },
        );
      }
      if (!_idleCtrl.isAnimating) {
        _idleCtrl.repeat();
      }
    }
  }

  @override
  void dispose() {
    _entranceTimer?.cancel();
    _entranceCtrl.dispose();
    _idleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final cardScale = _pressed && !reduceMotion ? 0.92 : 1.0;

    return FadeTransition(
      opacity: _entranceOpacity,
      child: ScaleTransition(
        scale: _entranceScale,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: !reduceMotion ? (_) => setState(() => _pressed = true) : null,
          onTapUp: !reduceMotion ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: !reduceMotion ? () => setState(() => _pressed = false) : null,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: cardScale,
            duration: Duration(milliseconds: _pressed ? 110 : 280),
            curve: _pressed ? Curves.easeOut : Curves.elasticOut,
            child: reduceMotion
                ? widget.child
                : AnimatedBuilder(
                    animation: _idleCtrl,
                    builder: (context, _) {
                      // Gentle 3D sway: pitch + yaw around the card centre
                      // with a small lift, like the Content tiles float.
                      final t = _idleCtrl.value * math.pi * 2;
                      final yaw = math.sin(t) * 0.07;
                      final pitch = math.cos(t) * 0.04;
                      final lift = math.sin(t) * 3.0;
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateY(yaw)
                          ..rotateX(pitch)
                          ..translateByDouble(0.0, lift, 0.0, 1.0),
                        child: widget.child,
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
