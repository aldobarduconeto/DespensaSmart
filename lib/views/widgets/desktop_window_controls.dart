import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../../services/app_settings_service.dart';
import '../../services/platform_utils.dart';

/// Adapted TitleBar for desktop that exclusively contains the macOS-style
/// traffic light buttons ("farol") on the left and a draggable surface.
class AdaptedTitleBar extends StatelessWidget implements PreferredSizeWidget {
  final double height;
  final Brightness? brightness;

  const AdaptedTitleBar({
    super.key,
    this.height = 34.0,
    this.brightness,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    if (!isDesktopPlatform) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = (brightness ?? theme.brightness) == Brightness.dark;
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: AppSettingsService.instance,
      builder: (context, _) {
        final liquidEnabled = AppSettingsService.instance.liquidGlassEnabled;
        final bg = liquidEnabled
            ? (isDark
                ? const Color(0xFF0C1612).withValues(alpha: 0.92)
                : Colors.white.withValues(alpha: 0.90))
            : (isDark
                ? scheme.surfaceContainer
                : scheme.surface);

        final borderColor = isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.06);

        return ClipRect(
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: bg,
              border: Border(
                bottom: BorderSide(color: borderColor, width: 0.8),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // macOS Traffic light buttons (farol) on the left
                const Padding(
                  padding: EdgeInsets.only(left: 14),
                  child: MacOsTrafficLights(),
                ),
                // Remaining titlebar area is exclusively a drag-to-move surface
                // with double-click maximize/unmaximize
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onDoubleTap: () async {
                      try {
                        if (await windowManager.isMaximized()) {
                          await windowManager.unmaximize();
                        } else {
                          await windowManager.maximize();
                        }
                      } catch (_) {}
                    },
                    child: const DragToMoveArea(
                      child: SizedBox.expand(),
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

/// Native macOS-style traffic light buttons: Red (Close), Yellow (Minimize), Green (Maximize).
/// Hovering over the button group displays the glyphs inside each button.
class MacOsTrafficLights extends StatefulWidget {
  final double size;
  final double spacing;

  const MacOsTrafficLights({
    super.key,
    this.size = 12.0,
    this.spacing = 8.0,
  });

  @override
  State<MacOsTrafficLights> createState() => _MacOsTrafficLightsState();
}

class _MacOsTrafficLightsState extends State<MacOsTrafficLights>
    with WindowListener {
  bool _isHovered = false;
  bool _isMaximized = false;
  bool _isFocused = true;

  @override
  void initState() {
    super.initState();
    if (isDesktopPlatform) {
      windowManager.addListener(this);
      _checkState();
    }
  }

  Future<void> _checkState() async {
    try {
      final maximized = await windowManager.isMaximized();
      final focused = await windowManager.isFocused();
      if (mounted) {
        setState(() {
          _isMaximized = maximized;
          _isFocused = focused;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    if (isDesktopPlatform) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _isMaximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _isMaximized = false);
  }

  @override
  void onWindowFocus() {
    if (mounted) setState(() => _isFocused = true);
  }

  @override
  void onWindowBlur() {
    if (mounted) setState(() => _isFocused = false);
  }

  Future<void> _close() async {
    try {
      await windowManager.close();
    } catch (_) {}
  }

  Future<void> _minimize() async {
    try {
      final isMinimized = await windowManager.isMinimized();
      if (isMinimized) {
        await windowManager.restore();
      } else {
        await windowManager.minimize();
      }
    } catch (_) {}
  }

  Future<void> _toggleMaximize() async {
    try {
      if (await windowManager.isMaximized()) {
        await windowManager.unmaximize();
      } else {
        await windowManager.maximize();
      }
    } catch (_) {}
  }

  Widget _buildTrafficLightButton({
    required Color activeColor,
    required Color activeBorderColor,
    required Color inactiveColor,
    required Color inactiveBorderColor,
    required Widget glyph,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final active = _isHovered || _isFocused;
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 600),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: active ? activeColor : inactiveColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: active ? activeBorderColor : inactiveBorderColor,
              width: 0.5,
            ),
            boxShadow: [
              if (active)
                BoxShadow(
                  color: activeColor.withValues(alpha: 0.25),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
            ],
          ),
          child: Center(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 140),
              opacity: _isHovered ? 1.0 : 0.0,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: glyph,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isDesktopPlatform) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final inactiveColor =
        isDark ? const Color(0xFF4C4F52) : const Color(0xFFD1D1D6);
    final inactiveBorderColor =
        isDark ? const Color(0xFF3C3F42) : const Color(0xFFC0C0C4);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 🔴 Close button
          _buildTrafficLightButton(
            activeColor: const Color(0xFFFF5F56),
            activeBorderColor: const Color(0xFFE0443E),
            inactiveColor: inactiveColor,
            inactiveBorderColor: inactiveBorderColor,
            glyph: CustomPaint(
              painter: _MacOsCloseGlyphPainter(
                const Color(0xFF4A0002).withValues(alpha: 0.85),
              ),
            ),
            tooltip: 'Fechar',
            onTap: _close,
          ),
          SizedBox(width: widget.spacing),
          // 🟡 Minimize button
          _buildTrafficLightButton(
            activeColor: const Color(0xFFFFBD2E),
            activeBorderColor: const Color(0xFFDEA123),
            inactiveColor: inactiveColor,
            inactiveBorderColor: inactiveBorderColor,
            glyph: CustomPaint(
              painter: _MacOsMinimizeGlyphPainter(
                const Color(0xFF5A3E00).withValues(alpha: 0.85),
              ),
            ),
            tooltip: 'Minimizar',
            onTap: _minimize,
          ),
          SizedBox(width: widget.spacing),
          // 🟢 Maximize / Restore button
          _buildTrafficLightButton(
            activeColor: const Color(0xFF27C93F),
            activeBorderColor: const Color(0xFF1AAB29),
            inactiveColor: inactiveColor,
            inactiveBorderColor: inactiveBorderColor,
            glyph: CustomPaint(
              painter: _MacOsExpandGlyphPainter(
                const Color(0xFF003E08).withValues(alpha: 0.85),
                _isMaximized,
              ),
            ),
            tooltip: _isMaximized ? 'Restaurar' : 'Maximizar',
            onTap: _toggleMaximize,
          ),
        ],
      ),
    );
  }
}

class _MacOsCloseGlyphPainter extends CustomPainter {
  final Color color;
  _MacOsCloseGlyphPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;

    final inset = size.width * 0.30;
    canvas.drawLine(
      Offset(inset, inset),
      Offset(size.width - inset, size.height - inset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _MacOsCloseGlyphPainter old) =>
      old.color != color;
}

class _MacOsMinimizeGlyphPainter extends CustomPainter {
  final Color color;
  _MacOsMinimizeGlyphPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    final inset = size.width * 0.25;
    final cy = size.height * 0.5;
    canvas.drawLine(
      Offset(inset, cy),
      Offset(size.width - inset, cy),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _MacOsMinimizeGlyphPainter old) =>
      old.color != color;
}

class _MacOsExpandGlyphPainter extends CustomPainter {
  final Color color;
  final bool isMaximized;
  _MacOsExpandGlyphPainter(this.color, this.isMaximized);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    if (!isMaximized) {
      // Top-right triangle pointing out
      final path1 = Path()
        ..moveTo(size.width * 0.42, size.height * 0.26)
        ..lineTo(size.width * 0.74, size.height * 0.26)
        ..lineTo(size.width * 0.74, size.height * 0.58)
        ..close();
      canvas.drawPath(path1, paint);

      // Bottom-left triangle pointing out
      final path2 = Path()
        ..moveTo(size.width * 0.58, size.height * 0.74)
        ..lineTo(size.width * 0.26, size.height * 0.74)
        ..lineTo(size.width * 0.26, size.height * 0.42)
        ..close();
      canvas.drawPath(path2, paint);
    } else {
      // Contraction triangles pointing toward center
      final path1 = Path()
        ..moveTo(size.width * 0.74, size.height * 0.42)
        ..lineTo(size.width * 0.42, size.height * 0.42)
        ..lineTo(size.width * 0.42, size.height * 0.74)
        ..close();
      canvas.drawPath(path1, paint);

      final path2 = Path()
        ..moveTo(size.width * 0.26, size.height * 0.58)
        ..lineTo(size.width * 0.58, size.height * 0.58)
        ..lineTo(size.width * 0.58, size.height * 0.26)
        ..close();
      canvas.drawPath(path2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MacOsExpandGlyphPainter old) =>
      old.color != color || old.isMaximized != isMaximized;
}

/// Backwards-compatible DesktopWindowControls widget.
class DesktopWindowControls extends StatelessWidget {
  final Brightness? brightness;
  final double height;

  const DesktopWindowControls({
    super.key,
    this.brightness,
    this.height = kToolbarHeight,
  });

  @override
  Widget build(BuildContext context) {
    return const MacOsTrafficLights();
  }
}

/// A cross-platform drag area: enables window dragging on desktop platforms.
class PlatformWindowDragArea extends StatelessWidget {
  final Widget child;
  const PlatformWindowDragArea({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (isDesktopPlatform) {
      return DragToMoveArea(child: child);
    }
    return child;
  }
}
