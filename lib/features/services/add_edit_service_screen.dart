import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/service_record.dart';
import '../../data/models/asset.dart';
import '../../data/repositories/service_repository.dart';
//import 'services_controller.dart';

class AddEditServiceScreen extends ConsumerStatefulWidget {
  final ServiceRecord? service;
  final int? assetId; // For creating new service for specific asset

  const AddEditServiceScreen({super.key, this.service, this.assetId});

  @override
  ConsumerState<AddEditServiceScreen> createState() =>
      _AddEditServiceScreenState();
}

class _AddEditServiceScreenState extends ConsumerState<AddEditServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _serviceTypeController = TextEditingController();
  final _costController = TextEditingController();
  final _notesController = TextEditingController();
  final _intervalController = TextEditingController(text: '90');

  DateTime _lastServiceDate = DateTime.now();
  Asset? _selectedAsset;
  List<Asset> _assets = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadAssets();

    if (widget.service != null) {
      _serviceTypeController.text = widget.service!.serviceType;
      _costController.text = widget.service!.cost?.toString() ?? '';
      _notesController.text = widget.service!.notes ?? '';
      _intervalController.text = widget.service!.intervalDays.toString();
      _lastServiceDate = widget.service!.lastServiceDate;
    }
  }

  Future<void> _loadAssets() async {
    final assets = await AssetRepository().getAll();
    setState(() {
      _assets = assets;
      if (_assets.isNotEmpty) {
        if (widget.service != null) {
          _selectedAsset = _assets.firstWhere(
            (a) => a.id == widget.service!.assetId,
            orElse: () => _assets.first,
          );
        } else if (widget.assetId != null) {
          _selectedAsset = _assets.firstWhere(
            (a) => a.id == widget.assetId,
            orElse: () => _assets.first,
          );
        } else {
          _selectedAsset = _assets.first;
        }
      }
    });
  }

  @override
  void dispose() {
    _serviceTypeController.dispose();
    _costController.dispose();
    _notesController.dispose();
    _intervalController.dispose();
    super.dispose();
  }

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAsset == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select an asset')));
      return;
    }

    setState(() => _loading = true);

    try {
      final intervalDays = int.parse(_intervalController.text);
      final nextDueDate = _lastServiceDate.add(Duration(days: intervalDays));

      final service = widget.service ?? ServiceRecord();
      service
        ..assetId = _selectedAsset!.id
        ..serviceType = _serviceTypeController.text
        ..lastServiceDate = _lastServiceDate
        ..intervalDays = intervalDays
        ..nextDueDate = nextDueDate
        ..cost = _costController.text.isEmpty
            ? null
            : double.parse(_costController.text)
        ..notes = _notesController.text.isEmpty ? null : _notesController.text;

      if (widget.service == null) {
        await ServiceRepository().create(service);
      } else {
        await ServiceRepository().update(service);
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
    final isEdit = widget.service != null;

    if (_assets.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add Service')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Service' : 'Add Service')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Asset selector
              DropdownButtonFormField<Asset>(
                initialValue: _selectedAsset,
                decoration: const InputDecoration(
                  labelText: 'Asset',
                  border: OutlineInputBorder(),
                ),
                items: _assets.map((asset) {
                  return DropdownMenuItem(
                    value: asset,
                    child: Text(asset.name),
                  );
                }).toList(),
                onChanged: (asset) {
                  setState(() => _selectedAsset = asset);
                },
                validator: (value) {
                  if (value == null) {
                    return 'Please select an asset';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Service type
              TextFormField(
                controller: _serviceTypeController,
                decoration: const InputDecoration(
                  labelText: 'Service Type',
                  hintText: 'e.g., Oil Change, AC Cleaning',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter service type';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Last service date
              ListTile(
                title: const Text('Last Service Date'),
                subtitle: Text(
                  '${_lastServiceDate.day}/${_lastServiceDate.month}/${_lastServiceDate.year}',
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _lastServiceDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() => _lastServiceDate = date);
                  }
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Service interval
              TextFormField(
                controller: _intervalController,
                decoration: const InputDecoration(
                  labelText: 'Service Interval (days)',
                  hintText: 'e.g., 90, 180, 365',
                  border: OutlineInputBorder(),
                  helperText: 'How often does this service need to be done?',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter interval';
                  }
                  if (int.tryParse(value) == null) {
                    return 'Please enter valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Cost
              TextFormField(
                controller: _costController,
                decoration: const InputDecoration(
                  labelText: 'Cost (Optional)',
                  prefixText: 'AED ',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null &&
                      value.isNotEmpty &&
                      double.tryParse(value) == null) {
                    return 'Please enter valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'Additional details...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Next due date preview
              if (_intervalController.text.isNotEmpty &&
                  int.tryParse(_intervalController.text) != null)
                Card(
                  color: Colors.blue.withOpacity(0.05),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.event, color: Colors.blue),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Next Service Due',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              _formatDate(
                                _lastServiceDate.add(
                                  Duration(
                                    days: int.parse(_intervalController.text),
                                  ),
                                ),
                              ),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              // Save button
              FilledButton(
                onPressed: _loading ? null : _saveService,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isEdit ? 'Update Service' : 'Save Service'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
