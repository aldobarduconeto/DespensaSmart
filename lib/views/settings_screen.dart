import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/categories.dart';
import '../data/pantry_database.dart';
import '../models/pantry_item.dart';
import '../services/app_settings_service.dart';
import '../services/expiry_notification_service.dart';
import '../services/pantry_background_service.dart';
import '../sync/lan_sync.dart';
import 'onboarding_screen.dart';
import 'purchase_history_screen.dart';
import 'widgets/lan_sync_settings.dart';
import 'widgets/liquid_glass.dart';
import 'local_ai_settings_screen.dart';
import 'family_consumption_screen.dart';
import 'savings_analysis_screen.dart';
import 'widgets/pantry_notification_settings.dart';
import '../services/theme_service.dart';

class SettingsScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final Color? accentColor;
  final ValueChanged<Color>? onAccentColorChanged;

  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    this.accentColor,
    this.onAccentColorChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _db = PantryDatabase.instance;
  final _appSettings = AppSettingsService.instance;
  final _expiryService = ExpiryNotificationService.instance;
  final _bgService = PantryBackgroundService.instance;
  final _lanSync = LanSync.instance;

  late ThemeMode _selectedMode;
  late Color _selectedAccentColor;
  StreamSubscription<void>? _dbSub;
  List<PantryItem> _items = [];
  int _eventsCount = 0;
  int _receiptsCount = 0;

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.themeMode;
    _selectedAccentColor =
        widget.accentColor ?? ThemeService.accentColorNotifier.value;
    _dbSub = _db.changes.listen((_) => _loadStats());
    _loadStats();
  }

  @override
  void dispose() {
    _dbSub?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final items = await _db.allItems();
      final events = await _db.exportChanges();
      final receipts = events
          .map((e) => (e as Map)['receipt'])
          .whereType<String>()
          .toSet()
          .length;
      if (mounted) {
        setState(() {
          _items = items;
          _eventsCount = events.length;
          _receiptsCount = receipts;
        });
      }
    } catch (_) {}
  }

  void _changeTheme(ThemeMode mode) {
    setState(() => _selectedMode = mode);
    widget.onThemeModeChanged(mode);
  }

  void _changeAccentColor(Color color) {
    setState(() => _selectedAccentColor = color);
    widget.onAccentColorChanged?.call(color);
    ThemeService.setAccentColor(color);
  }

  String _getAccentColorName(Color color) {
    for (final option in ThemeService.accentColorOptions) {
      if (option.color.toARGB32() == color.toARGB32()) {
        return option.name;
      }
    }
    final hex = color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .toUpperCase()
        .substring(2);
    return 'Personalizada (#$hex)';
  }

  Future<void> _openCustomColorPicker() async {
    final hexController = TextEditingController(
      text: _selectedAccentColor
          .toARGB32()
          .toRadixString(16)
          .padLeft(8, '0')
          .substring(2)
          .toUpperCase(),
    );
    Color currentColor = _selectedAccentColor;

    const extraShades = [
      Color(0xFFE91E63), // Pink
      Color(0xFF9C27B0), // Purple
      Color(0xFF673AB7), // Deep Violet
      Color(0xFF3F51B5), // Indigo
      Color(0xFF2196F3), // Blue
      Color(0xFF03A9F4), // Light Blue
      Color(0xFF00BCD4), // Cyan
      Color(0xFF009688), // Teal
      Color(0xFF4CAF50), // Green
      Color(0xFF8BC34A), // Light Green
      Color(0xFFCDDC39), // Lime
      Color(0xFFFFEB3B), // Yellow
      Color(0xFFFFC107), // Amber
      Color(0xFFFF9800), // Orange
      Color(0xFFFF5722), // Deep Orange
      Color(0xFF795548), // Brown
      Color(0xFF607D8B), // Blue Grey
      Color(0xFF263238), // Dark Slate
    ];

    Color? parseHex(String text) {
      var cleaned = text.replaceAll('#', '').trim();
      if (cleaned.length == 6) {
        final val = int.tryParse('FF$cleaned', radix: 16);
        if (val != null) return Color(val);
      } else if (cleaned.length == 8) {
        final val = int.tryParse(cleaned, radix: 16);
        if (val != null) return Color(val);
      }
      return null;
    }

    final confirmed = await showDialog<Color>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final contrastColor =
              ThemeData.estimateBrightnessForColor(currentColor) ==
                      Brightness.dark
                  ? Colors.white
                  : Colors.black87;

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.palette_outlined),
                SizedBox(width: 10),
                Text('Cor personalizada'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selecione uma tonalidade ou digite o código HEX:',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: currentColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: currentColor.withValues(alpha: 0.5),
                          width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: currentColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: currentColor.withValues(alpha: 0.4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '#${currentColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              Text(
                                'Prévia da cor de destaque',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(ctx)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tons sugeridos:',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: extraShades.map((shade) {
                      final selected =
                          shade.toARGB32() == currentColor.toARGB32();
                      return InkWell(
                        onTap: () {
                          setDialogState(() {
                            currentColor = shade;
                            hexController.text = shade
                                .toARGB32()
                                .toRadixString(16)
                                .padLeft(8, '0')
                                .substring(2)
                                .toUpperCase();
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: shade,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selected
                                  ? (isDark ? Colors.white : Colors.black87)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: selected
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: ThemeData.estimateBrightnessForColor(
                                              shade) ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black87,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: hexController,
                    maxLength: 8,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Código HEX da cor',
                      hintText: 'Ex: 14634A ou 2196F3',
                      prefixText: '# ',
                      prefixIcon: Icon(Icons.colorize_rounded),
                      counterText: '',
                    ),
                    onChanged: (val) {
                      final parsed = parseHex(val);
                      if (parsed != null) {
                        setDialogState(() => currentColor = parsed);
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: currentColor,
                  foregroundColor: contrastColor,
                ),
                onPressed: () => Navigator.pop(ctx, currentColor),
                child: const Text('Aplicar cor'),
              ),
            ],
          );
        },
      ),
    );

    hexController.dispose();
    if (confirmed != null && confirmed != _selectedAccentColor) {
      _changeAccentColor(confirmed);
    }
  }

  Widget _buildAccentColorSection(ThemeData theme) {
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isPresetSelected = ThemeService.accentColorOptions.any(
      (opt) => opt.color.toARGB32() == _selectedAccentColor.toARGB32(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cor de destaque',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tonalidade dos botões, ícones, orbes e realces visuais.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (_selectedAccentColor.toARGB32() !=
                ThemeService.defaultAccentColor.toARGB32())
              TextButton.icon(
                onPressed: () =>
                    _changeAccentColor(ThemeService.defaultAccentColor),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Restaurar padrão',
                    style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...ThemeService.accentColorOptions.map((option) {
              final isSelected =
                  option.color.toARGB32() == _selectedAccentColor.toARGB32();
              final contrast =
                  ThemeData.estimateBrightnessForColor(option.color) ==
                          Brightness.dark
                      ? Colors.white
                      : Colors.black87;

              return Tooltip(
                message: option.name,
                child: InkWell(
                  onTap: () => _changeAccentColor(option.color),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: option.color,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? (isDark ? Colors.white : Colors.black87)
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.15)
                                : Colors.black.withValues(alpha: 0.1)),
                        width: isSelected ? 2.5 : 1,
                      ),
                      boxShadow: [
                        if (isSelected)
                          BoxShadow(
                            color: option.color.withValues(alpha: 0.45),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                      ],
                    ),
                    child: isSelected
                        ? Icon(Icons.check_rounded, color: contrast, size: 20)
                        : null,
                  ),
                ),
              );
            }),
            Tooltip(
              message: isPresetSelected
                  ? 'Escolher cor personalizada'
                  : 'Cor personalizada ativa',
              child: InkWell(
                onTap: _openCustomColorPicker,
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: !isPresetSelected
                        ? _selectedAccentColor
                        : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: !isPresetSelected
                          ? (isDark ? Colors.white : Colors.black87)
                          : scheme.outlineVariant,
                      width: !isPresetSelected ? 2.5 : 1.2,
                    ),
                    boxShadow: [
                      if (!isPresetSelected)
                        BoxShadow(
                          color: _selectedAccentColor.withValues(alpha: 0.45),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                    ],
                  ),
                  child: Icon(
                    !isPresetSelected
                        ? Icons.check_rounded
                        : Icons.palette_outlined,
                    size: 20,
                    color: !isPresetSelected
                        ? (ThemeData.estimateBrightnessForColor(
                                    _selectedAccentColor) ==
                                Brightness.dark
                            ? Colors.white
                            : Colors.black87)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            LiquidGlassPill(
              icon: Icons.palette_rounded,
              label: 'Cor ativa: ${_getAccentColorName(_selectedAccentColor)}',
              color: _selectedAccentColor,
            ),
          ],
        ),
      ],
    );
  }

  void _openOnboarding() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (routeContext) => OnboardingScreen(
          isRevisit: true,
          onFinish: () => Navigator.of(routeContext).pop(),
        ),
      ),
    );
  }

  Future<void> _exportBackup() async {
    try {
      final json = await _db.exportBackupJson();
      await Clipboard.setData(ClipboardData(text: json));
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Backup exportado'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'O código JSON completo da sua despensa e histórico foi copiado para a área de transferência.',
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 160),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    json,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Concluído'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível exportar o backup.')),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    final controller = TextEditingController();
    var replace = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Importar backup (JSON)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cole abaixo o JSON exportado de outro backup do Despensa Smart:',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: '{"device": "...", "events": [...]}',
                    suffixIcon: IconButton(
                      tooltip: 'Colar da área de transferência',
                      icon: const Icon(Icons.paste_rounded),
                      onPressed: () async {
                        final data = await Clipboard.getData('text/plain');
                        if (data?.text != null) {
                          controller.text = data!.text!;
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Substituir dados atuais'),
                  subtitle: Text(
                    replace
                        ? 'Apaga os itens atuais antes de restaurar o backup.'
                        : 'Mescla o backup com os itens que já estão no aparelho.',
                  ),
                  value: replace,
                  onChanged: (v) => setDialogState(() => replace = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Importar'),
            ),
          ],
        ),
      ),
    );
    final raw = controller.text.trim();
    controller.dispose();
    if (confirmed != true || raw.isEmpty) return;
    try {
      await _db.importBackupJson(raw, replace: replace);
      await _loadStats();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup importado com sucesso!')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Formato de backup inválido. Verifique o JSON colado e tente novamente.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _clearOutOfStock() async {
    final emptyCount = _items.where((e) => e.quantity == 0).length;
    if (emptyCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não há itens esgotados na despensa.')),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover itens esgotados'),
        content: Text(
          'Deseja excluir os $emptyCount itens que estão com quantidade zero na despensa?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remover esgotados'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final removed = await _db.deleteOutOfStockItems();
    await _loadStats();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$removed item(ns) esgotado(s) removido(s).')),
      );
    }
  }

  Future<void> _clearShoppingList() async {
    final shoppingCount = _items.where((e) => e.inShoppingList).length;
    if (shoppingCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A lista de compras já está vazia.')),
      );
      return;
    }
    final cleared = await _db.clearShoppingList();
    await _loadStats();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$cleared item(ns) desmarcado(s) da lista de compras.'),
        ),
      );
    }
  }

  Future<void> _confirmClearAllData() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar toda a despensa?'),
        content: const Text(
          'Esta ação removerá todos os ingredientes cadastrados e o histórico de compras deste aparelho. Recomendamos exportar um backup antes de continuar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apagar tudo'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _db.clearAllData();
    await _bgService.clearRecipeInbox();
    await _expiryService.refresh();
    await _loadStats();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Todos os dados da despensa foram apagados.')),
      );
    }
  }

  Future<void> _resetDefaultSettings() async {
    await _appSettings.resetToDefaults();
    await _bgService.clearCustomThresholds();
    _changeAccentColor(ThemeService.defaultAccentColor);
    _changeTheme(ThemeMode.system);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configurações restauradas para o padrão de fábrica.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final stockedCount = _items.where((e) => e.quantity > 0).length;

    return ListenableBuilder(
      listenable:
          Listenable.merge([_appSettings, _expiryService, _bgService, _lanSync]),
      builder: (context, _) {
        final blurMode = _appSettings.glassBlurSigma <= 12
            ? 'soft'
            : _appSettings.glassBlurSigma >= 24
                ? 'high'
                : 'normal';

        return Scaffold(
          appBar: LiquidGlassAppBar(
            title: const Text('Configurações'),
            actions: [
              IconButton(
                tooltip: 'Apresentação e permissões',
                onPressed: _openOnboarding,
                icon: const Icon(Icons.auto_awesome_outlined),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: LiquidGlassBackground(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 900 : 640),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // HERO STATUS CARD
                    LiquidGlassCard(
                      prominent: true,
                      padding: const EdgeInsets.all(22),
                      borderRadius: 28,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Icon(
                                  Icons.kitchen_rounded,
                                  size: 30,
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Despensa Smart',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 20,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Controle completo da sua despensa, alertas, receitas e sincronização.',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              LiquidGlassPill(
                                icon: Icons.inventory_2_outlined,
                                label:
                                    '${_items.length} itens ($stockedCount em estoque)',
                                color: scheme.primary,
                              ),
                              LiquidGlassPill(
                                icon: Icons.notifications_active_outlined,
                                label: _expiryService.enabled ||
                                        _bgService.enabled
                                    ? 'Alertas ativos'
                                    : 'Alertas desativados',
                                color: _expiryService.enabled ||
                                        _bgService.enabled
                                    ? scheme.primary
                                    : scheme.outline,
                              ),
                              LiquidGlassPill(
                                icon: Icons.wifi_rounded,
                                label: _lanSync.enabled
                                    ? 'Rede local ativa'
                                    : 'Rede local inativa',
                                color: _lanSync.enabled
                                    ? scheme.primary
                                    : scheme.outline,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: _openOnboarding,
                                icon: const Icon(Icons.auto_awesome_outlined,
                                    size: 18),
                                label: const Text(
                                    'Apresentação e Permissões'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const PurchaseHistoryScreen(
                                        monthly: true),
                                  ),
                                ),
                                icon: const Icon(Icons.insights_rounded,
                                    size: 18),
                                label: const Text('Relatório mensal'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),

                    // 1. APARÊNCIA E LIQUID GLASS
                    Text(
                      'Aparência e Liquid Glass',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    LiquidGlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tema do aplicativo',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          SegmentedButton<ThemeMode>(
                            expandedInsets: EdgeInsets.zero,
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                icon: Icon(Icons.brightness_auto_outlined),
                                label: Text('Sistema'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                icon: Icon(Icons.light_mode_outlined),
                                label: Text('Claro'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                icon: Icon(Icons.dark_mode_outlined),
                                label: Text('Escuro'),
                              ),
                            ],
                            selected: {_selectedMode},
                            onSelectionChanged: (selection) =>
                                _changeTheme(selection.first),
                          ),
                          const SizedBox(height: 18),
                          _buildAccentColorSection(theme),
                          const SizedBox(height: 18),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Efeito translúcido Liquid Glass',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              _appSettings.liquidGlassEnabled
                                  ? 'Superfícies de vidro fosco com desfoque e reflexos de luz.'
                                  : 'Desativado: modo clássico sólido com maior contraste e desempenho.',
                            ),
                            value: _appSettings.liquidGlassEnabled,
                            onChanged: _appSettings.setLiquidGlassEnabled,
                          ),
                          if (_appSettings.liquidGlassEnabled) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Intensidade da refração Liquid Glass',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 10),
                            SegmentedButton<String>(
                              expandedInsets: EdgeInsets.zero,
                              segments: const [
                                ButtonSegment(
                                  value: 'soft',
                                  icon: Icon(Icons.blur_linear_rounded),
                                  label: Text('Suave'),
                                ),
                                ButtonSegment(
                                  value: 'normal',
                                  icon: Icon(Icons.blur_on_rounded),
                                  label: Text('Padrão'),
                                ),
                                ButtonSegment(
                                  value: 'high',
                                  icon: Icon(Icons.lens_blur_rounded),
                                  label: Text('Intenso'),
                                ),
                              ],
                              selected: {blurMode},
                              onSelectionChanged: (sel) {
                                final sigma = switch (sel.first) {
                                  'soft' => 10.0,
                                  'high' => 28.0,
                                  _ => 18.0,
                                };
                                _appSettings.setGlassBlurSigma(sigma);
                              },
                            ),
                            const SizedBox(height: 8),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Orbes luminosos de fundo',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: const Text(
                                'Exibe luzes ambientes suaves atrás das superfícies translúcidas.',
                              ),
                              value: _appSettings.ambientOrbsEnabled,
                              onChanged: _appSettings.setAmbientOrbsEnabled,
                            ),
                          ],
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Cartões compactos na despensa',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: const Text(
                              'Reduz o espaçamento vertical dos ingredientes para exibir mais itens na tela.',
                            ),
                            value: _appSettings.compactCards,
                            onChanged: _appSettings.setCompactCards,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),

                    // 2. PADRÕES DA DESPENSA E VALIDADE
                    Text(
                      'Despensa, Cadastro e Validade',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    LiquidGlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _appSettings.defaultCategory,
                                  decoration: const InputDecoration(
                                    labelText: 'Categoria padrão ao adicionar',
                                    prefixIcon: Icon(Icons.category_outlined),
                                  ),
                                  items: AppConstants.categories
                                      .map((c) => DropdownMenuItem(
                                          value: c, child: Text(c)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      _appSettings.setDefaultCategory(v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _appSettings.defaultUnit,
                                  decoration: const InputDecoration(
                                    labelText: 'Unidade de medida padrão',
                                    prefixIcon: Icon(Icons.straighten_rounded),
                                  ),
                                  items: AppConstants.units
                                      .map((u) => DropdownMenuItem(
                                          value: u, child: Text(u)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      _appSettings.setDefaultUnit(v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _appSettings.defaultSort,
                            decoration: const InputDecoration(
                              labelText: 'Ordenação padrão da despensa',
                              prefixIcon: Icon(Icons.sort_rounded),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'name',
                                child: Text('Ordem alfabética (A-Z)'),
                              ),
                              DropdownMenuItem(
                                value: 'expiry',
                                child: Text('Validade mais próxima'),
                              ),
                              DropdownMenuItem(
                                value: 'quantity',
                                child: Text('Menor quantidade em estoque'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) _appSettings.setDefaultSort(v);
                            },
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Alerta de "Vence em breve": ${_appSettings.expiryWarningDays} dias antes',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Define quantos dias antes da data de vencimento um produto ganha destaque na despensa e nos lembretes.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [3, 5, 7, 14, 30].map((days) {
                              final selected =
                                  _appSettings.expiryWarningDays == days;
                              return ChoiceChip(
                                label: Text('$days dias'),
                                selected: selected,
                                onSelected: (_) =>
                                    _appSettings.setExpiryWarningDays(days),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Enviar automaticamente para compras ao zerar',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: const Text(
                              'Quando você consome todo o estoque de um item, ele entra direto na lista de compras.',
                            ),
                            value: _appSettings.autoAddToShoppingListOnZero,
                            onChanged:
                                _appSettings.setAutoAddToShoppingListOnZero,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),

                    // 3. NOTIFICAÇÕES E SEGUNDO PLANO
                    const PantryNotificationSettings(),
                    const SizedBox(height: 26),

                    // 4. RECEITAS E SUGESTÕES
                    Text(
                      'Recomendações de Receitas',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    LiquidGlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: Icon(Icons.priority_high_rounded,
                                color: scheme.secondary),
                            title: const Text(
                              'Priorizar ingredientes perto de vencer',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: const Text(
                              'Dá preferência às receitas que utilizam itens com validade próxima.',
                            ),
                            value: _appSettings.prioritizeExpiringInRecipes,
                            onChanged:
                                _appSettings.setPrioritizeExpiringInRecipes,
                          ),
                          const SizedBox(height: 8),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.auto_awesome_rounded,
                              color: scheme.primary,
                            ),
                            title: const Text(
                              'IA local e modo família',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: const Text(
                              'Modelo local, pessoas da casa, preferências e relatórios de consumo.',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const LocalAiSettingsScreen(),
                              ),
                            ),
                          ),
                          const Divider(height: 16),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.bar_chart_rounded,
                              color: scheme.secondary,
                            ),
                            title: const Text(
                              'Consumo e gastos da casa',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: const Text(
                              'Consulte períodos de uma semana a um ano e gere análise com a IA local.',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const FamilyConsumptionScreen(),
                              ),
                            ),
                          ),
                          const Divider(height: 16),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.savings_rounded,
                              color: scheme.primary,
                            ),
                            title: const Text(
                              'Análise de economias da despensa',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: const Text(
                              'Descontos obtidos, valor em risco, desperdício evitado e consultor IA local.',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const SavingsAnalysisScreen(),
                              ),
                            ),
                          ),
                          const Divider(height: 20),
                          const Text(
                            'Limite de receitas exibidas por consulta',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          SegmentedButton<int>(
                            expandedInsets: EdgeInsets.zero,
                            segments: const [
                              ButtonSegment(
                                value: 10,
                                label: Text('Até 10'),
                              ),
                              ButtonSegment(
                                value: 15,
                                label: Text('Até 15'),
                              ),
                              ButtonSegment(
                                value: 20,
                                label: Text('Até 20'),
                              ),
                            ],
                            selected: {
                              [10, 15, 20]
                                      .contains(_appSettings.maxRecipesResults)
                                  ? _appSettings.maxRecipesResults
                                  : 20
                            },
                            onSelectionChanged: (s) =>
                                _appSettings.setMaxRecipesResults(s.first),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await _bgService.clearRecipeInbox();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Cache e histórico de sugestões de receitas limpos.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.cleaning_services_outlined,
                                size: 18),
                            label:
                                const Text('Limpar cache de receitas sugeridas'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),

                    // 5. SINCRONIZAÇÃO NA REDE LOCAL
                    const LanSyncSettings(),
                    const SizedBox(height: 26),

                    // 6. DADOS, BACKUP E PRIVACIDADE
                    Text(
                      'Backup, Dados e Privacidade',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    LiquidGlassCard(
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(Icons.storage_rounded,
                                color: scheme.primary),
                            title: const Text(
                              'Armazenamento 100% local',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${_items.length} produtos • $_receiptsCount compras registradas • $_eventsCount operações no histórico.',
                            ),
                          ),
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.upload_file_rounded),
                            title: const Text('Exportar backup (JSON)'),
                            subtitle: const Text(
                              'Copia todos os seus produtos e histórico de compras para guardar ou transferir.',
                            ),
                            trailing: const Icon(Icons.copy_rounded, size: 20),
                            onTap: _exportBackup,
                          ),
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading:
                                const Icon(Icons.settings_backup_restore_rounded),
                            title: const Text('Importar / Restaurar backup'),
                            subtitle: const Text(
                              'Restaure ou mescle dados a partir de um JSON exportado.',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: _importBackup,
                          ),
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(
                                Icons.remove_shopping_cart_outlined),
                            title: const Text('Desmarcar toda a lista de compras'),
                            subtitle: const Text(
                              'Mantém os produtos na despensa, mas limpa os itens marcados para compra.',
                            ),
                            onTap: _clearShoppingList,
                          ),
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(
                                Icons.production_quantity_limits_rounded),
                            title: const Text('Excluir itens esgotados'),
                            subtitle: const Text(
                              'Remove da despensa todos os produtos com quantidade igual a zero.',
                            ),
                            onTap: _clearOutOfStock,
                          ),
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.restart_alt_rounded),
                            title:
                                const Text('Restaurar preferências originais'),
                            subtitle: const Text(
                              'Volta tema, unidades padrão e limites ao estado inicial sem apagar seus produtos.',
                            ),
                            onTap: _resetDefaultSettings,
                          ),
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: Icon(Icons.delete_forever_outlined,
                                color: scheme.error),
                            title: Text(
                              'Apagar todos os dados da despensa',
                              style: TextStyle(
                                color: scheme.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: const Text(
                              'Remove permanentemente todos os produtos e o histórico deste aparelho.',
                            ),
                            onTap: _confirmClearAllData,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),

                    // 7. SOBRE O APLICATIVO
                    Text(
                      'Sobre o Aplicativo',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    LiquidGlassCard(
                      child: Column(
                        children: [
                          const ListTile(
                            leading: Icon(Icons.info_outline),
                            title: Text('Despensa Smart • Versão 1.0.0'),
                            subtitle: Text(
                              'Visual Liquid Glass • Recomendações de receitas integradas ao TheMealDB.',
                            ),
                          ),
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.slideshow_rounded),
                            title: const Text(
                                'Rever tela de apresentação e permissões'),
                            subtitle: const Text(
                              'Veja novamente os destaques do sistema e o assistente de permissões.',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: _openOnboarding,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Compartilhe os dados pela rede local ativando o mesmo código da casa em cada aparelho.',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
