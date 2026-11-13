import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_section.dart';
import '../../data/models/asset.dart';
import '../../data/repositories/service_repository.dart';

/// Look of each asset type, shared by the asset and service forms.
class AssetGroupStyle {
  final String label;
  final IconData icon;
  final Color color;
  final String examples;

  const AssetGroupStyle(this.label, this.icon, this.color, this.examples);

  static AssetGroupStyle of(AssetGroup group) {
    switch (group) {
      case AssetGroup.home:
        return const AssetGroupStyle(
          'Home',
          Icons.home_rounded,
          Color(0xFF3B82F6),
          'AC, washing machine, fridge',
        );
      case AssetGroup.office:
        return const AssetGroupStyle(
          'Office',
          Icons.business_rounded,
          Color(0xFF8B5CF6),
          'Printer, coffee machine',
        );
      case AssetGroup.vehicle:
        return const AssetGroupStyle(
          'Vehicle',
          Icons.directions_car_rounded,
          Color(0xFFF59E0B),
          'Car, motorbike, bicycle',
        );
      case AssetGroup.other:
        return const AssetGroupStyle(
          'Other',
          Icons.category_rounded,
          Color(0xFF14B8A6),
          'Generator, water pump',
        );
    }
  }
}

/// A round icon badge in the asset type's colour.
class AssetBadge extends StatelessWidget {
  final AssetGroup group;
  final double size;

  const AssetBadge({super.key, required this.group, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final style = AssetGroupStyle.of(group);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(style.color, Colors.white, 0.15)!,
            Color.lerp(style.color, Colors.black, 0.20)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: style.color.withValues(alpha: 0.35),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.09),
          ),
        ],
      ),
      child: Icon(style.icon, color: Colors.white, size: size * 0.48),
    );
  }
}

class AddEditAssetScreen extends ConsumerStatefulWidget {
  final Asset? asset;

  const AddEditAssetScreen({super.key, this.asset});

  @override
  ConsumerState<AddEditAssetScreen> createState() => _AddEditAssetScreenState();
}

class _AddEditAssetScreenState extends ConsumerState<AddEditAssetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  AssetGroup _group = AssetGroup.home;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.asset != null) {
      _nameController.text = widget.asset!.name;
      _group = widget.asset!.group;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveAsset() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final asset = widget.asset ?? Asset();
      asset
        ..name = _nameController.text.trim()
        ..group = _group;

      if (widget.asset == null) {
        await AssetRepository().create(asset);
      } else {
        await AssetRepository().update(asset);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddEditAsset._save', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.asset != null;
    final colors = LifeFlowScreenTheme.services(context);
    final theme = Theme.of(context);
    final style = AssetGroupStyle.of(_group);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Asset' : 'Add Asset'),
      ),
      bottomNavigationBar: FormSaveBar(
        colors: colors,
        loading: _loading,
        onPressed: _saveAsset,
        label: isEdit ? 'Update Asset' : 'Save Asset',
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // ── Live preview ──
            Center(
              child: Column(
                children: [
                  AssetBadge(group: _group, size: 80),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _nameController,
                    builder: (context, value, _) {
                      final name = value.text.trim();
                      return Text(
                        name.isEmpty ? 'Asset name' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: name.isEmpty
                              ? theme.textTheme.bodySmall?.color
                              : null,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 2),
                  Text(style.label, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FormSection(
              colors: colors,
              title: 'Asset',
              icon: Icons.inventory_2_outlined,
              accent: style.color,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Asset Name',
                    hintText: 'e.g., My Car, Office AC, Laptop',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.serviceName,
                  autofocus: !isEdit,
                ),
              ],
            ),
            FormSection(
              colors: colors,
              title: 'Type',
              icon: Icons.category_outlined,
              accent: style.color,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 10.0;
                    final width = (constraints.maxWidth - gap) / 2;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final g in AssetGroup.values)
                          SizedBox(
                            width: width,
                            child: _GroupTile(
                              group: g,
                              selected: g == _group,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _group = g);
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  final AssetGroup group;
  final bool selected;
  final VoidCallback onTap;

  const _GroupTile({
    required this.group,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final style = AssetGroupStyle.of(group);

    return Semantics(
      button: true,
      selected: selected,
      label: '${style.label}. For example ${style.examples}',
      excludeSemantics: true,
      child: Material(
        color: selected
            ? style.color.withValues(alpha: isDark ? 0.22 : 0.12)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? style.color : theme.dividerColor,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AssetBadge(group: group, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        style.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        style.examples,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.2),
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
