import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../core/utils/category_colors.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/lifeflow_fab.dart';
import '../../core/widgets/motion.dart';
import '../../data/models/category.dart';
import '../../data/repositories/category_repository.dart';
import '../../providers/premium_status_provider.dart';
import '../accounts/widgets/account_card.dart';

/// The colour a category is shown in — the same one Reports uses.
Color categoryDisplayColor(BuildContext context, Category category) =>
    categoryColorFor(id: category.id, colorValue: category.colorValue);

/// Settings → Manage Categories: every money category as a colourful grid,
/// grouped into Starred / Your categories / Built-in, with search. Tap a
/// category for its actions (star, colour, edit, delete).
class CategoriesScreen extends ConsumerStatefulWidget {
  /// Replaces the database read — for tests only.
  @visibleForTesting
  final Future<List<Category>> Function()? loadCategories;

  const CategoriesScreen({super.key, this.loadCategories});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  final _categoryRepo = CategoryRepository();
  final _searchController = TextEditingController();
  List<Category> _categories = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _loading = true);
    try {
      final List<Category> all;
      if (widget.loadCategories != null) {
        all = await widget.loadCategories!();
      } else {
        all = [
          ...await _categoryRepo.getDefaultCategories(CategoryType.money),
          ...await _categoryRepo.getCustomCategories(CategoryType.money),
        ];
      }
      if (!mounted) return;
      setState(() {
        _categories = all;
        _loading = false;
      });
    } catch (e) {
      ErrorHandler.logError('CategoriesScreen._loadCategories', e);
      if (!mounted) return;
      setState(() => _loading = false);
      context.showError(e);
    }
  }

  // ─── Actions ──────────────────────────────────────────────────────────────

  Future<void> _addCategory() async {
    final status = await ref.read(premiumStatusProvider.future);
    if (!status.hasFullAccess) {
      if (!mounted) return;
      Navigator.pushNamed(context, '/upgrade');
      return;
    }
    if (!mounted) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddEditCategoryScreen()),
    );
    if (result == true) _loadCategories();
  }

  Future<void> _editCategory(Category category) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditCategoryScreen(category: category),
      ),
    );
    if (result == true) _loadCategories();
  }

  Future<void> _toggleStar(Category category) async {
    HapticFeedback.selectionClick();
    try {
      await _categoryRepo.toggleFavorite(category.id);
      _loadCategories();
    } catch (e) {
      ErrorHandler.logError('Categories._toggleStar', e);
      if (mounted) context.showError(e);
    }
  }

  Future<void> _setColour(Category category, int? colour) async {
    HapticFeedback.selectionClick();
    try {
      category.colorValue = colour;
      await _categoryRepo.updateCategory(category);
      _loadCategories();
    } catch (e) {
      ErrorHandler.logError('Categories._setColour', e);
      if (mounted) context.showError(e);
    }
  }

  Future<void> _deleteCategory(Category category) async {
    Map<String, int>? usage;
    try {
      usage = await _categoryRepo.getCategoryUsage(category.id);
    } catch (_) {
      // Usage is only extra detail for the dialog.
    }
    if (!mounted) return;

    final used = usage?['total'] ?? 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          used > 0
              ? '"${category.name}" is used by ${_usageText(usage!)}. '
                    'They will be moved to "Other".'
              : 'Delete "${category.name}"? It is not used anywhere yet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _categoryRepo.deleteCategory(category.id);
      _loadCategories();
      if (!mounted) return;
      context.showSuccess('Category deleted');
    } catch (e) {
      ErrorHandler.logError('Categories._deleteCategory', e);
      if (!mounted) return;
      context.showError(e);
    }
  }

  static String _usageText(Map<String, int> usage) {
    final t = usage['transactions'] ?? 0;
    final b = usage['bills'] ?? 0;
    final parts = [
      if (t > 0) '$t transaction${t == 1 ? '' : 's'}',
      if (b > 0) '$b bill${b == 1 ? '' : 's'}',
    ];
    return parts.isEmpty ? 'nothing yet' : parts.join(' and ');
  }

  Future<void> _openActions(Category category) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _CategoryActionsSheet(
        category: category,
        usage: widget.loadCategories != null
            ? null
            : _categoryRepo.getCategoryUsage(category.id),
        usageText: _usageText,
        onStar: () {
          Navigator.pop(sheetContext);
          _toggleStar(category);
        },
        onColour: (c) {
          Navigator.pop(sheetContext);
          _setColour(category, c);
        },
        onEdit: category.isCustom
            ? () {
                Navigator.pop(sheetContext);
                _editCategory(category);
              }
            : null,
        onDelete: category.isCustom
            ? () {
                Navigator.pop(sheetContext);
                _deleteCategory(category);
              }
            : null,
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final theme = Theme.of(context);

    final q = _query.trim().toLowerCase();
    bool match(Category c) => q.isEmpty || c.name.toLowerCase().contains(q);
    int byName(Category a, Category b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());

    final starred = _categories.where((c) => c.isFavorite && match(c)).toList()
      ..sort(byName);
    final custom =
        _categories
            .where((c) => c.isCustom && !c.isFavorite && match(c))
            .toList()
          ..sort(byName);
    final builtIn =
        _categories
            .where((c) => !c.isCustom && !c.isFavorite && match(c))
            .toList()
          ..sort(byName);
    final customTotal = _categories.where((c) => c.isCustom).length;
    final nothingFound =
        q.isNotEmpty && starred.isEmpty && custom.isEmpty && builtIn.isEmpty;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Manage Categories'),
      ),
      floatingActionButton: LifeFlowFab(
        icon: Icons.add,
        label: 'Add Category',
        onPressed: _addCategory,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
              children: [
                EntranceMotion(
                  style: EntranceStyle.flip,
                  child: _SummaryCard(
                    total: _categories.length,
                    custom: customTotal,
                    starred: _categories.where((c) => c.isFavorite).length,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search categories',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap a category to star it, change its colour, or edit it. '
                  'Starred categories show first when adding a transaction.',
                  style: theme.textTheme.bodySmall,
                ),
                if (starred.isNotEmpty)
                  _Section(
                    title: 'Starred',
                    icon: Icons.star_rounded,
                    count: starred.length,
                    categories: starred,
                    onTap: _openActions,
                  ),
                if (custom.isNotEmpty)
                  _Section(
                    title: 'Your categories',
                    icon: Icons.person_outline_rounded,
                    count: custom.length,
                    categories: custom,
                    onTap: _openActions,
                  )
                else if (q.isEmpty && customTotal == 0)
                  _EmptyCustom(colors: colors, onAdd: _addCategory),
                if (builtIn.isNotEmpty)
                  _Section(
                    title: 'Built-in',
                    icon: Icons.inventory_2_outlined,
                    count: builtIn.length,
                    categories: builtIn,
                    onTap: _openActions,
                  ),
                if (nothingFound)
                  Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: Center(
                      child: Text(
                        'No category matches "${_query.trim()}"',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

// ─── Summary card ───────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final int total;
  final int custom;
  final int starred;

  const _SummaryCard({
    required this.total,
    required this.custom,
    required this.starred,
  });

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: BankCardSurface(
        colors: [
          LifeFlowPalette.brandStartOf(context),
          LifeFlowPalette.brandEndOf(context),
        ],
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CATEGORIES',
                    style: TextStyle(
                      color: white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  CountUp(
                    value: total.toDouble(),
                    builder: (context, v) => Text(
                      '${v.round()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _Stat(
              icon: Icons.person_outline_rounded,
              value: custom,
              label: 'Yours',
            ),
            const SizedBox(width: 18),
            _Stat(icon: Icons.star_rounded, value: starred, label: 'Starred'),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final int value;
  final String label;

  const _Stat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(
          '$value $label',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ─── Sections + grid ────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final int count;
  final List<Category> categories;
  final ValueChanged<Category> onTap;

  const _Section({
    required this.title,
    required this.icon,
    required this.count,
    required this.categories,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: theme.textTheme.bodySmall?.color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text('$count', style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 520 ? 4 : 3;
              const gap = 10.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < categories.length; i++)
                    SizedBox(
                      width: width,
                      child: EntranceMotion(
                        index: i,
                        style: EntranceStyle.pop,
                        child: _CategoryTile(
                          category: categories[i],
                          onTap: () => onTap(categories[i]),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final Category category;
  final VoidCallback onTap;

  const _CategoryTile({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = categoryDisplayColor(context, category);
    final starColor = isDark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;

    return Semantics(
      button: true,
      label:
          '${category.name}${category.isFavorite ? ', starred' : ''}. '
          'Tap for options.',
      excludeSemantics: true,
      child: Material(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: color.withValues(alpha: isDark ? 0.30 : 0.18),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.lerp(color, Colors.white, 0.15)!,
                            Color.lerp(color, Colors.black, 0.20)!,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.30),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        IconPicker.getIcon(category.iconKey),
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 32,
                      child: Center(
                        child: Text(
                          category.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.15),
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (category.isFavorite)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(Icons.star_rounded, size: 16, color: starColor),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCustom extends StatelessWidget {
  final LifeFlowScreenColors colors;
  final VoidCallback onAdd;

  const _EmptyCustom({required this.colors, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = LifeFlowPalette.brandEndOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          side: BorderSide(color: accent.withValues(alpha: 0.35)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          onTap: onAdd,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.add_rounded, color: accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No custom categories yet',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Create your own — with its own icon and colour.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Actions sheet ──────────────────────────────────────────────────────────

class _CategoryActionsSheet extends StatelessWidget {
  final Category category;
  final Future<Map<String, int>>? usage;
  final String Function(Map<String, int>) usageText;
  final VoidCallback onStar;
  final ValueChanged<int?> onColour;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _CategoryActionsSheet({
    required this.category,
    required this.usage,
    required this.usageText,
    required this.onStar,
    required this.onColour,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = categoryDisplayColor(context, category);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                  child: Icon(
                    IconPicker.getIcon(category.iconKey),
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (usage == null)
                        Text(
                          category.isCustom ? 'Your category' : 'Built-in',
                          style: theme.textTheme.bodySmall,
                        )
                      else
                        FutureBuilder<Map<String, int>>(
                          future: usage,
                          builder: (context, snap) {
                            final kind = category.isCustom
                                ? 'Your category'
                                : 'Built-in';
                            final used = snap.hasData
                                ? ' · Used by ${usageText(snap.data!)}'
                                : '';
                            return Text(
                              '$kind$used',
                              style: theme.textTheme.bodySmall,
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const FormFieldLabel('Colour'),
            ColourChoices(selected: category.colorValue, onSelected: onColour),
            const SizedBox(height: 14),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                category.isFavorite
                    ? Icons.star_outline_rounded
                    : Icons.star_rounded,
              ),
              title: Text(category.isFavorite ? 'Remove star' : 'Star'),
              subtitle: const Text('Starred categories show first'),
              onTap: onStar,
            ),
            if (onEdit != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit name and icon'),
                onTap: onEdit,
              ),
            if (onDelete != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  'Delete',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                subtitle: const Text('Its entries move to "Other"'),
                onTap: onDelete,
              ),
            if (onEdit == null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Built-in categories can\'t be renamed or deleted.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Auto" plus the palette, as tappable dots. Used in the actions sheet
/// and the Add/Edit form.
class ColourChoices extends StatelessWidget {
  final int? selected;
  final ValueChanged<int?> onSelected;

  const ColourChoices({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget dot({
      required Color color,
      required bool isSelected,
      required VoidCallback onTap,
      required String label,
      Widget? child,
    }) {
      return Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(color: theme.colorScheme.onSurface, width: 2.5)
                  : null,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.5),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child:
                child ??
                (isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: Colors.white,
                      )
                    : null),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        dot(
          color: theme.dividerColor,
          isSelected: selected == null,
          onTap: () => onSelected(null),
          label: 'Automatic colour',
          child: Center(
            child: Text(
              'Auto',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
        for (final c in kCategoryPalette)
          dot(
            color: c,
            isSelected: selected == c.toARGB32(),
            onTap: () => onSelected(c.toARGB32()),
            label: 'Colour',
          ),
      ],
    );
  }
}

// ─── Add / Edit ─────────────────────────────────────────────────────────────

class AddEditCategoryScreen extends StatefulWidget {
  final Category? category;

  const AddEditCategoryScreen({super.key, this.category});

  @override
  State<AddEditCategoryScreen> createState() => _AddEditCategoryScreenState();
}

class _AddEditCategoryScreenState extends State<AddEditCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _categoryRepo = CategoryRepository();

  String _selectedIcon = 'category';
  int? _colour;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    if (c != null) {
      _nameController.text = c.name;
      _selectedIcon = c.iconKey;
      _colour = c.colorValue;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      if (widget.category == null) {
        final category = Category()
          ..name = _nameController.text.trim()
          ..iconKey = _selectedIcon
          ..colorValue = _colour
          ..type = CategoryType.money
          ..isCustom = true
          ..isFavorite = false
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now();
        await _categoryRepo.createCustomCategory(category);
        if (!mounted) return;
        context.showSuccess('Category created successfully');
      } else {
        widget.category!
          ..name = _nameController.text.trim()
          ..iconKey = _selectedIcon
          ..colorValue = _colour;
        await _categoryRepo.updateCategory(widget.category!);
        if (!mounted) return;
        context.showSuccess('Category updated successfully');
      }
      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('Categories._save', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pickIcon() {
    showDialog(
      context: context,
      builder: (context) => IconPicker(
        selectedIcon: _selectedIcon,
        onIconSelected: (iconKey) => setState(() => _selectedIcon = iconKey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.category != null;
    final colors = LifeFlowScreenTheme.services(context);
    final theme = Theme.of(context);
    final accent = widget.category != null
        ? categoryColorFor(id: widget.category!.id, colorValue: _colour)
        : (_colour != null
              ? Color(_colour!)
              : LifeFlowPalette.brandEndOf(context));

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Category' : 'Add Category'),
      ),
      bottomNavigationBar: FormSaveBar(
        colors: colors,
        loading: _loading,
        onPressed: _save,
        label: isEdit ? 'Update Category' : 'Create Category',
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // ── Live preview ──
            Center(
              child: InkWell(
                onTap: _pickIcon,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color.lerp(accent, Colors.white, 0.15)!,
                              Color.lerp(accent, Colors.black, 0.20)!,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.35),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Icon(
                          IconPicker.getIcon(_selectedIcon),
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _nameController,
                        builder: (context, value, _) => Text(
                          value.text.trim().isEmpty
                              ? 'Category name'
                              : value.text.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: value.text.trim().isEmpty
                                ? theme.textTheme.bodySmall?.color
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tap to change icon',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FormSection(
              colors: colors,
              title: 'Category',
              icon: Icons.label_outline_rounded,
              accent: accent,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Category Name',
                    hintText: 'e.g., Groceries, Gym, School fees',
                    prefixIcon: Icon(Icons.label_outline),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.categoryName,
                  autofocus: !isEdit,
                ),
              ],
            ),
            FormSection(
              colors: colors,
              title: 'Colour',
              icon: Icons.palette_outlined,
              accent: accent,
              children: [
                ColourChoices(
                  selected: _colour,
                  onSelected: (c) => setState(() => _colour = c),
                ),
                const SizedBox(height: 10),
                Text(
                  'Used in Reports and wherever this category is shown. '
                  '"Auto" lets the app choose.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
