import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/asset.dart';
import '../../data/repositories/service_repository.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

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
        ..name = _nameController.text
        ..group = _group;

      if (widget.asset == null) {
        await AssetRepository().create(asset);
      } else {
        await AssetRepository().update(asset);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.asset != null;
    final colors = LifeFlowScreenTheme.services(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Asset' : 'Add Asset'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.10 : 0.03),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Asset Name',
                      hintText: 'e.g., My Car, Office AC, Laptop',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                    ),
                    validator: Validators.serviceName,
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Asset Type',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.elevatedCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(context).dividerColor,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        SegmentedButton<AssetGroup>(
                          segments: const [
                            ButtonSegment(
                              value: AssetGroup.home,
                              label: Text('Home'),
                              icon: Icon(Icons.home),
                            ),
                            ButtonSegment(
                              value: AssetGroup.office,
                              label: Text('Office'),
                              icon: Icon(Icons.business),
                            ),
                          ],
                          selected: {_group},
                          onSelectionChanged: (Set<AssetGroup> selection) {
                            setState(() => _group = selection.first);
                          },
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<AssetGroup>(
                          segments: const [
                            ButtonSegment(
                              value: AssetGroup.vehicle,
                              label: Text('Vehicle'),
                              icon: Icon(Icons.directions_car),
                            ),
                            ButtonSegment(
                              value: AssetGroup.other,
                              label: Text('Other'),
                              icon: Icon(Icons.category),
                            ),
                          ],
                          selected: {_group},
                          onSelectionChanged: (Set<AssetGroup> selection) {
                            setState(() => _group = selection.first);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Container(
                    decoration: BoxDecoration(
                      color:
                          (isDark
                                  ? LifeFlowPalette.darkPrimary
                                  : LifeFlowPalette.lightPrimary)
                              .withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color:
                            (isDark
                                    ? LifeFlowPalette.darkPrimary
                                    : LifeFlowPalette.lightPrimary)
                                .withOpacity(0.18),
                        width: 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.lightbulb_outline,
                                size: 20,
                                color: isDark
                                    ? LifeFlowPalette.darkPrimary
                                    : LifeFlowPalette.lightPrimary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Examples',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: isDark
                                          ? LifeFlowPalette.darkPrimary
                                          : LifeFlowPalette.lightPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '• Home: AC, Washing Machine, Refrigerator\n'
                            '• Office: Printer, Coffee Machine\n'
                            '• Vehicle: Car, Motorcycle, Bicycle\n'
                            '• Other: Generator, Water Pump',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  FilledButton(
                    onPressed: _loading ? null : _saveAsset,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(isEdit ? 'Update Asset' : 'Save Asset'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
