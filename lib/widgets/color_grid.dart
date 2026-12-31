import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Interactive Material 3 [ColorScheme] swatch inspector that copies hex values on tap.
class ColorGrid extends StatefulWidget {
  static const String route = '/colorGrid';
  const ColorGrid({super.key});

  @override
  State<ColorGrid> createState() => _ColorGridState();
}

class _ColorGridState extends State<ColorGrid> {
  bool isDark = false;

  @override
  Widget build(BuildContext context) {
    final seed = Theme.of(context).colorScheme.primary;
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: isDark ? Brightness.dark : Brightness.light,
      ),
    );

    final cs = theme.colorScheme;
    final columns = _adaptiveColumnCount(context);

    final items = <_ColorItem>[
      _ColorItem('primary', cs.primary, cs.onPrimary, 'AppBar, FAB, Buttons'),
      _ColorItem('onPrimary', cs.onPrimary, cs.primary, 'Text on primary'),
      _ColorItem('primaryContainer', cs.primaryContainer, cs.onPrimaryContainer, 'Highlighted surfaces'),
      _ColorItem('onPrimaryContainer', cs.onPrimaryContainer, cs.primaryContainer, 'Text on container'),
      _ColorItem('secondary', cs.secondary, cs.onSecondary, 'Chips, toggles'),
      _ColorItem('secondaryContainer', cs.secondaryContainer, cs.onSecondaryContainer, 'Secondary surfaces'),
      _ColorItem('tertiary', cs.tertiary, cs.onTertiary, 'Accents, badges'),
      _ColorItem('tertiaryContainer', cs.tertiaryContainer, cs.onTertiaryContainer, 'Accent surfaces'),
      _ColorItem('surface', cs.surface, cs.onSurface, 'Scaffold, cards, sheets'),
      _ColorItem('surfaceContainerHighest', cs.surfaceContainerHighest, cs.onSurfaceVariant, 'Lists'),
      _ColorItem('error', cs.error, cs.onError, 'Errors'),
      _ColorItem('errorContainer', cs.errorContainer, cs.onErrorContainer, 'Error surfaces'),
      _ColorItem('outline', cs.outline, cs.surface, 'Borders'),
      _ColorItem('outlineVariant', cs.outlineVariant, cs.surface, 'Subtle borders'),
      _ColorItem('inverseSurface', cs.inverseSurface, cs.onInverseSurface, 'SnackBar'),
      _ColorItem('inversePrimary', cs.inversePrimary, cs.onSurface, 'Emphasis'),
      _ColorItem('surfaceTint', cs.surfaceTint, cs.onSurface, 'Elevation tint'),
      _ColorItem('shadow', cs.shadow, cs.onSurface, 'Shadows'),
      _ColorItem('scrim', cs.scrim, cs.onSurface, 'Modal overlay'),
    ];

    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Material 3 ColorScheme'),
          actions: [
            Icon(isDark ? Icons.dark_mode : Icons.light_mode, size: 20),
            Switch(
              value: isDark,
              onChanged: (v) => setState(() => isDark = v),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.15,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) => _ColorTile(items[i]),
        ),
      ),
    );
  }

  int _adaptiveColumnCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 900) return 5;
    if (width >= 600) return 4;
    return 3;
  }
}

class _ColorItem {
  const _ColorItem(this.name, this.color, this.textColor, this.usage);

  final String name;
  final Color color;
  final Color textColor;
  final String usage;
}

class _ColorTile extends StatelessWidget {
  const _ColorTile(this.item);

  final _ColorItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Clipboard.setData(ClipboardData(text: _hex(item.color)));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_hex(item.color)} copied'),
            duration: const Duration(milliseconds: 800),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: item.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
          ),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: item.textColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.usage,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: item.textColor.withValues(alpha: 0.75),
                fontSize: 10,
              ),
            ),
            const Spacer(),
            Text(
              _hex(item.color),
              style: TextStyle(
                color: item.textColor.withValues(alpha: 0.8),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
}
