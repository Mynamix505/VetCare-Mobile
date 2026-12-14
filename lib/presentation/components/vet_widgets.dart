import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/uk_strings.dart';
import '../../core/theme/palette.dart';
import '../state/theme_controller.dart';

/// Спільні елементи дизайн-системи релізу 2.0: картка з м’якою тінню, акцентна кнопка,
/// перемикач теми в шапці. Кольори – лише з VetPalette, тому обидві теми узгоджені.
class VetCard extends StatelessWidget {
  const VetCard(
      {super.key, required this.child, this.onTap, this.padding = 16});

  final Widget child;
  final VoidCallback? onTap;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(18);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: radius,
        border: Border.all(color: p.outline),
        boxShadow: [
          BoxShadow(
              color: p.shadow, blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: EdgeInsets.all(padding), child: child),
        ),
      ),
    );
  }
}

ButtonStyle accentButtonStyle(BuildContext context, {double height = 56}) {
  final p = context.palette;
  return FilledButton.styleFrom(
    backgroundColor: p.accent,
    foregroundColor: p.onAccent,
    disabledBackgroundColor: p.accent.withValues(alpha: 0.7),
    disabledForegroundColor: p.onAccent,
    minimumSize: Size.fromHeight(height),
    elevation: 0,
    textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );
}

/// Кнопка в шапці: сонце / місяць з анімованою зміною іконки.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ThemeController>();
    final dark = controller.isDark(context);
    final p = context.palette;
    return Tooltip(
      message: dark ? UkStrings.themeLight : UkStrings.themeDark,
      child: Material(
        color: p.surface,
        shape: CircleBorder(side: BorderSide(color: p.outline)),
        child: InkWell(
          key: const Key('theme-toggle'),
          customBorder: const CircleBorder(),
          onTap: () => controller.toggle(context),
          child: SizedBox.square(
            dimension: 48,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, a) =>
                  RotationTransition(turns: a, child: child),
              child: Icon(
                dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey(dark),
                color: dark ? p.accent : p.ink,
                semanticLabel:
                    dark ? UkStrings.themeLight : UkStrings.themeDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PetAvatar extends StatelessWidget {
  const PetAvatar({super.key, required this.name, this.size = 52});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Text(
        name.characters.first,
        style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w800,
            color: p.primary),
      ),
    );
  }
}

/// Шапка: бренд ліворуч, праворуч – перемикач теми і (після входу) кнопка «Вийти».
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: p.primary, borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.pets_rounded, color: p.background, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(UkStrings.appTitle,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: p.ink)),
        ),
        const ThemeToggleButton(),
        if (onLogout != null) ...[
          const SizedBox(width: 8),
          IconButton(
            key: const Key('logout'),
            tooltip: UkStrings.logout,
            onPressed: onLogout,
            icon: Icon(Icons.logout_rounded, color: p.muted),
          ),
        ],
      ],
    );
  }
}
