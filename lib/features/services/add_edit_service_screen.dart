import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/service_record.dart';
import '../../data/models/asset.dart';
import '../../data/repositories/service_repository.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';

class AddEditServiceScreen extends ConsumerStatefulWidget {
  final ServiceRecord? service;
  final int? assetId;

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

  DateTime? _lastServiceDate;
  int _intervalDays = 90; // Default 90 days (3 months)
  bool _isRecurring = true; //NEW: Default to recurring
  Asset? _selectedAsset;
  List<Asset> _assets = [];
  bool _loading = false;
  bool _lastServiceDateError = false;

  @override
  void initState() {
    super.initState();
    _loadAssets();

    if (widget.service != null) {
      _serviceTypeController.text = widget.service!.serviceType;
      _costController.text = widget.service!.cost?.toString() ?? '';
      _notesController.text = widget.service!.notes ?? '';
      _intervalDays = widget.service!.intervalDays > 0
          ? widget.service!.intervalDays
          : 90;
      _lastServiceDate = widget.service!.lastServiceDate;
      _isRecurring = widget.service!.intervalDays > 0; //Set from data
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
    super.dispose();
  }

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedAsset == null) {
      context.showWarning('Please select an asset');
      return;
    }

    if (_lastServiceDate == null) {
      setState(() => _lastServiceDateError = true);
      context.showWarning('Please select last service date');
      return;
    }

    setState(() => _loading = true);

    try {
      //Calculate next due date only if recurring
      final nextDueDate = _isRecurring
          ? _lastServiceDate!.add(Duration(days: _intervalDays))
          : null;

      final service = widget.service ?? ServiceRecord();
      service
        ..assetId = _selectedAsset!.id
        ..serviceType = _serviceTypeController.text.trim()
        ..lastServiceDate = _lastServiceDate!
        ..intervalDays = _isRecurring
            ? _intervalDays
            : 0 //0 = one-time
        ..nextDueDate = nextDueDate
        ..cost = _costController.text.isEmpty
            ? null
            : double.parse(_costController.text)
        ..notes = _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim();

      final repo = ServiceRepository();
      if (widget.service == null) {
        await repo.create(service);
        if (!mounted) return;
        context.showSuccess('Service added successfully');
      } else {
        await repo.update(service);
        if (!mounted) return;
        context.showSuccess('Service updated successfully');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddEditService._save', e);
      if (!mounted) return;
      context.showError(e);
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
                value: _selectedAsset,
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
                  if (value == null) return 'Please select an asset';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Service type
              TextFormField(
                controller: _serviceTypeController,
                decoration: const InputDecoration(
                  labelText: 'Service Type',
                  hintText:
                      'e.g., Oil Change, AC Cleaning, Battery Replacement',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    Validators.required(value, fieldName: 'Service type'),
              ),
              const SizedBox(height: 16),

              // Last service date
              const Text(
                'Last Service Date',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              ListTile(
                title: Text(
                  _lastServiceDate == null
                      ? 'Select last service date'
                      : _formatDate(_lastServiceDate!),
                ),
                subtitle: _lastServiceDateError
                    ? const Text(
                        'Last service date is required',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      )
                    : null,
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() {
                      _lastServiceDate = date;
                      _lastServiceDateError = false;
                    });
                  }
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: _lastServiceDateError
                        ? Colors.red
                        : Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              //NEW: Recurring Service Checkbox
              CheckboxListTile(
                title: const Text('Recurring Service'),
                subtitle: const Text(
                  'Does this service repeat regularly?',
                  style: TextStyle(fontSize: 12),
                ),
                value: _isRecurring,
                onChanged: (value) {
                  setState(() => _isRecurring = value ?? true);
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              //Only show interval if recurring
              if (_isRecurring) ...[
                const Text(
                  'Service Interval',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: _intervalDays,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.repeat),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 30,
                      child: Text('Every Month (30 days)'),
                    ),
                    DropdownMenuItem(
                      value: 60,
                      child: Text('Every 2 Months (60 days)'),
                    ),
                    DropdownMenuItem(
                      value: 90,
                      child: Text('Every 3 Months (90 days)'),
                    ),
                    DropdownMenuItem(
                      value: 180,
                      child: Text('Every 6 Months (180 days)'),
                    ),
                    DropdownMenuItem(
                      value: 365,
                      child: Text('Every Year (365 days)'),
                    ),
                    DropdownMenuItem(
                      value: 730,
                      child: Text('Every 2 Years (730 days)'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _intervalDays = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
              ],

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
                  if (value == null || value.trim().isEmpty) return null;
                  return Validators.positiveNumber(value, fieldName: 'Cost');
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
                maxLength: 500,
                validator: (value) => Validators.note(value, maxLength: 500),
              ),
              const SizedBox(height: 16),

              //Next due date preview - Only show if recurring
              if (_lastServiceDate != null && _isRecurring)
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
                            const SizedBox(height: 4),
                            Text(
                              _formatDate(
                                _lastServiceDate!.add(
                                  Duration(days: _intervalDays),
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

              //One-time service message
              if (_lastServiceDate != null && !_isRecurring)
                Card(
                  color: Colors.grey.withOpacity(0.05),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'One-time service - No next service scheduled',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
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
