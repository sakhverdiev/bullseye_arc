import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../components/dart_skins.dart';
import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../game/dart_game.dart';
import '../services/cosmetics_store.dart';

/// Minimalist dart & trail cosmetics shop backed by local gold storage.
class ShopOverlay extends StatefulWidget {
  const ShopOverlay({super.key, required this.game});

  final DartGame game;

  @override
  State<ShopOverlay> createState() => _ShopOverlayState();
}

class _ShopOverlayState extends State<ShopOverlay> {
  String? _message;
  Timer? _msgTimer;

  @override
  void dispose() {
    _msgTimer?.cancel();
    super.dispose();
  }

  void _showMessage(String text) {
    _msgTimer?.cancel();
    setState(() => _message = text);
    _msgTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _message = null);
    });
  }

  Future<void> _onDartAction(DartStyle style, bool owned) async {
    if (owned) {
      await widget.game.equipDart(style);
      if (mounted) setState(() {});
      return;
    }
    final ok = await widget.game.purchaseDart(style);
    if (!mounted) return;
    if (!ok) {
      _showMessage('NOT ENOUGH GOLD');
    } else {
      setState(() {});
    }
  }

  Future<void> _onTrailAction(TrailStyle style, bool owned) async {
    if (owned) {
      await widget.game.equipTrail(style);
      if (mounted) setState(() {});
      return;
    }
    final ok = await widget.game.purchaseTrail(style);
    if (!mounted) return;
    if (!ok) {
      _showMessage('NOT ENOUGH GOLD');
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final ownedDarts = CosmeticsStore.ownedDarts();
    final selectedDart = widget.game.dartStyle.value;
    final ownedTrails = CosmeticsStore.ownedTrails();
    final selectedTrail = widget.game.trailStyle.value;

    return Container(
      color: GC.bgColor.withValues(alpha: 0.92),
      child: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: widget.game.gold,
          builder: (_, goldVal, _) => Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: widget.game.closeShop,
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'SHOP',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: GC.goldColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 11,
                            height: 11,
                            decoration: const BoxDecoration(
                              color: GC.goldColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$goldVal GOLD',
                            style: const TextStyle(
                              color: GC.goldColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    _message!,
                    style: const TextStyle(
                      color: GC.bullColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),

              // Scrollable grids
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle('DARTS'),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.15,
                        children: DartStyle.values.map((style) {
                          final owned = ownedDarts.contains(style);
                          final equipped = selectedDart == style;
                          final canAfford = goldVal >= style.price;
                          return _ShopTile(
                            title: style.displayName,
                            equipped: equipped,
                            owned: owned,
                            price: style.price,
                            canAfford: canAfford,
                            onPressed: () => _onDartAction(style, owned),
                            preview: SizedBox(
                              width: 110,
                              height: 28,
                              child: CustomPaint(
                                painter: _DartPreviewPainter(style),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 22),
                      const _SectionTitle('TRAILS'),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.35,
                        children: TrailStyle.values.map((style) {
                          final owned = ownedTrails.contains(style);
                          final equipped = selectedTrail == style;
                          final canAfford = goldVal >= style.price;
                          return _ShopTile(
                            title: style.displayName,
                            equipped: equipped,
                            owned: owned,
                            price: style.price,
                            canAfford: canAfford,
                            onPressed: () => _onTrailAction(style, owned),
                            preview: _TrailPreview(style: style),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.75),
        fontSize: 13,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.8,
      ),
    );
  }
}

class _ShopTile extends StatelessWidget {
  const _ShopTile({
    required this.title,
    required this.preview,
    required this.equipped,
    required this.owned,
    required this.price,
    required this.canAfford,
    required this.onPressed,
  });

  final String title;
  final Widget preview;
  final bool equipped;
  final bool owned;
  final int price;
  final bool canAfford;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final String buttonText;
    final bool enabled;
    final Color btnBg;
    final Color btnFg;

    if (equipped) {
      buttonText = 'EQUIPPED';
      enabled = false;
      btnBg = GC.dartColor.withValues(alpha: 0.22);
      btnFg = GC.dartColor;
    } else if (owned) {
      buttonText = 'EQUIP';
      enabled = true;
      btnBg = GC.dartColor;
      btnFg = GC.bgColor;
    } else {
      buttonText = 'BUY $price';
      enabled = canAfford;
      btnBg = GC.goldColor;
      btnFg = GC.bgColor;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: equipped
              ? GC.dartColor
              : Colors.white.withValues(alpha: 0.14),
          width: equipped ? 2.0 : 1.0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(height: 4),
          preview,
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: ElevatedButton(
              onPressed: enabled ? onPressed : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: btnBg,
                foregroundColor: btnFg,
                disabledBackgroundColor: equipped
                    ? GC.dartColor.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.08),
                disabledForegroundColor: equipped
                    ? GC.dartColor
                    : Colors.white.withValues(alpha: 0.35),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                buttonText,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrailPreview extends StatelessWidget {
  const _TrailPreview({required this.style});

  final TrailStyle style;

  @override
  Widget build(BuildContext context) {
    if (style == TrailStyle.electric) {
      return SizedBox(
        width: 96,
        height: 20,
        child: CustomPaint(painter: _ElectricPreviewPainter()),
      );
    }
    if (style == TrailStyle.flame) {
      return Container(
        width: 96,
        height: 10,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          gradient: const LinearGradient(
            colors: [
              Color(0x11EF4444),
              Color(0xFFEF4444),
              Color(0xFFF97316),
              Color(0xFFFACC15),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF97316).withValues(alpha: 0.55),
              blurRadius: 8,
            ),
          ],
        ),
      );
    }
    return Container(
      width: 96,
      height: 10,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        gradient: style.isRainbow
            ? const LinearGradient(
                colors: [
                  Color(0xFFF43F5E),
                  Color(0xFFFACC15),
                  Color(0xFF4ADE80),
                  Color(0xFF38BDF8),
                  Color(0xFFC084FC),
                ],
              )
            : LinearGradient(
                colors: [
                  style.color.withValues(alpha: 0.05),
                  style.color,
                ],
              ),
      ),
    );
  }
}

class _ElectricPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2.0;
    final path = Path()
      ..moveTo(4, cy)
      ..lineTo(size.width * 0.22, cy - 5)
      ..lineTo(size.width * 0.42, cy + 5)
      ..lineTo(size.width * 0.62, cy - 6)
      ..lineTo(size.width * 0.80, cy + 4)
      ..lineTo(size.width - 4, cy);

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFA855F7).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DartPreviewPainter extends CustomPainter {
  const _DartPreviewPainter(this.style);

  final DartStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scaleX = size.width / GC.dartLength;
    final scaleY = size.height / 18.0;
    final s = scaleX < scaleY ? scaleX : scaleY;
    final dx = (size.width - GC.dartLength * s) / 2.0;
    final dy = (size.height - 16.0 * s) / 2.0;
    canvas.translate(dx, dy);
    canvas.scale(s, s);
    DartSkinPainter.paint(
      canvas,
      style,
      length: GC.dartLength,
      height: 16.0,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DartPreviewPainter oldDelegate) =>
      oldDelegate.style != style;
}
