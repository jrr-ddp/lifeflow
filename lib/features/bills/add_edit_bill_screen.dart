import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/models/bill.dart';
import '../../data/models/category.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';

class AddEditBillScreen extends ConsumerStatefulWidget {
  final Bill? bill;

  const AddEditBillScreen({super.key, this.bill});

  @override
  ConsumerState<AddEditBillScreen> createState() => _AddEditBillScreenState();
}

class _AddEditBillScreenState extends ConsumerState<AddEditBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();

  BillRecurrence _recurrence = BillRecurrence.monthly;
  DateTime _dueDate = DateTime.now();
  Category? _selectedCategory;
  List<Category> _categories = [];
  bool _loading = false;
  bool _dueDateError = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();

    if (widget.bill != null) {
      _nameController.text = widget.bill!.name;
      _amountController.text = widget.bill!.amount.toString();
      _recurrence = widget.bill!.recurrence;
      _dueDate = widget.bill!.dueDate;
    }
  }

  Future<void> _loadCategories() async {
    final categories = await CategoryRepository().getByType(CategoryType.money);
    setState(() {
      _categories = categories;
      if (_categories.isNotEmpty) {
        _selectedCategory = widget.bill != null
            ? _categories.firstWhere(
                (c) => c.id == widget.bill!.categoryId,
                orElse: () => _categories.first,
              )
            : _categories.first;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _saveBill() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      context.showWarning('Please select a category');
      return;
    }
    if (_dueDate == null) {
      setState(() => _dueDateError = true);
      context.showWarning('Please select a due date');
      return;
    }

    setState(() => _loading = true);

    try {
      final bill = widget.bill ?? Bill();
      bill
        ..name = _nameController.text
        ..amount = double.parse(_amountController.text)
        ..currency = 'AED'
        ..categoryId = _selectedCategory!.id
        ..dueDate = _dueDate
        ..recurrence = _recurrence
        ..status = widget.bill?.status ?? BillStatus.pending
        ..nextDueDate = _dueDate
        ..createdAt = widget.bill?.createdAt ?? DateTime.now()
        ..updatedAt = DateTime.now();

      final repo = BillRepository();
      if (widget.bill == null) {
        await repo.create(bill);
        if (!mounted) return;
        context.showSuccess('Bill added successfully');
      } else {
        await repo.update(bill);
        if (!mounted) return;
        context.showSuccess('Bill updated successfully');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddEditBill._save', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.bill != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Bill' : 'Add Bill')),
      body: _categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Bill name
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Bill Name',
                        hintText: 'e.g., Rent, Electricity, Netflix',
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.billName,
                      autofocus: widget.bill == null,
                    ),
                    const SizedBox(height: 16),

                    // Amount
                    TextFormField(
                      controller: _amountController,
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: 'AED ',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: Validators.amount,
                    ),
                    const SizedBox(height: 16),

                    // Category dropdown - FIXED VERSION
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<Category>(
                          value: _selectedCategory,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down),
                          items: _categories.map((category) {
                            return DropdownMenuItem<Category>(
                              value: category,
                              child: Row(
                                children: [
                                  Icon(
                                    IconPicker.getIcon(category.iconKey),
                                    size: 20,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      category.name,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (Category? value) {
                            setState(() {
                              _selectedCategory = value;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Due date
                    const Text(
                      'Due Date',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      title: Text(_formatDate(_dueDate)),
                      subtitle:
                          _dueDateError // ✅ Show error
                          ? const Text(
                              'Due date is required',
                              style: TextStyle(color: Colors.red, fontSize: 12),
                            )
                          : null,
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _dueDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 3650),
                          ),
                        );
                        if (date != null) {
                          setState(() {
                            _dueDate = date;
                            _dueDateError = false; // Clear error
                          });
                        }
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: _dueDateError
                              ? Colors.red
                              : Theme.of(
                                  context,
                                ).colorScheme.outline, //Red border if error
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Recurrence dropdown
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Recurrence',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<BillRecurrence>(
                          value: _recurrence,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down),
                          items: const [
                            DropdownMenuItem(
                              value: BillRecurrence.oneTime,
                              child: Text('One-time'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.monthly,
                              child: Text('Monthly'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.everyTwoMonths,
                              child: Text('Every 2 Months'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.everyThreeMonths,
                              child: Text('Every 3 Months (Quarterly)'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.everyFourMonths,
                              child: Text('Every 4 Months'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.everySixMonths,
                              child: Text('Every 6 Months (Semi-annually)'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.yearly,
                              child: Text('Yearly'),
                            ),
                          ],
                          onChanged: (BillRecurrence? value) {
                            if (value != null) {
                              setState(() => _recurrence = value);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save button
                    FilledButton(
                      onPressed: _loading ? null : _saveBill,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(isEdit ? 'Update Bill' : 'Save Bill'),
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
