import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/asset.dart';
import '../../data/repositories/service_repository.dart';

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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.asset != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Asset' : 'Add Asset')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Asset name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Asset Name',
                  hintText: 'e.g., My Car, Office AC, Laptop',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter asset name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Asset group
              const Text(
                'Asset Type',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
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
              const SizedBox(height: 24),

              // Examples card
              Card(
                color: Colors.blue.withOpacity(0.05),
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
                            color: Colors.blue[700],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Examples',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '• Home: AC, Washing Machine, Refrigerator\n'
                        '• Office: Printer, Coffee Machine\n'
                        '• Vehicle: Car, Motorcycle, Bicycle\n'
                        '• Other: Generator, Water Pump',
                        style: TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Save button
              FilledButton(
                onPressed: _loading ? null : _saveAsset,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isEdit ? 'Update Asset' : 'Save Asset'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
