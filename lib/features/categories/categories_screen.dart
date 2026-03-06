import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/category.dart';
import '../../data/repositories/category_repository.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  final _categoryRepo = CategoryRepository();
  List<Category> _defaultCategories = [];
  List<Category> _customCategories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _loading = true);

    try {
      final defaultCats = await _categoryRepo.getDefaultCategories(
        CategoryType.money,
      );
      final customCats = await _categoryRepo.getCustomCategories(
        CategoryType.money,
      );

      setState(() {
        _defaultCategories = defaultCats;
        _customCategories = customCats;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _addCategory() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddEditCategoryScreen()),
    );

    if (result == true) {
      _loadCategories();
    }
  }

  Future<void> _editCategory(Category category) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditCategoryScreen(category: category),
      ),
    );

    if (result == true) {
      _loadCategories();
    }
  }

  Future<void> _deleteCategory(Category category) async {
    // Show confirmation
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text(
          'Are you sure you want to delete "${category.name}"? '
          'Transactions using this category will be moved to "Other".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Categories')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Only show Default Categories section if there are any
                if (_defaultCategories.isNotEmpty) ...[
                  const Text(
                    'Default Categories',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ..._defaultCategories.map(
                    (cat) => _buildCategoryTile(cat, false),
                  ),
                  const SizedBox(height: 24),
                ],

                // Custom Categories Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Custom Categories',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _addCategory,
                      icon: const Icon(Icons.add),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (_customCategories.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No custom categories yet.\nTap "Add" to create one!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ..._customCategories.map(
                    (cat) => _buildCategoryTile(cat, true),
                  ),
              ],
            ),
    );
  }

  Widget _buildCategoryTile(Category category, bool canEdit) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            IconPicker.getIcon(category.iconKey),
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(category.name),
        subtitle: Text(canEdit ? 'Custom' : 'Default'),
        trailing: canEdit
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Favorite toggle
                  IconButton(
                    icon: Icon(
                      category.isFavorite ? Icons.star : Icons.star_border,
                      color: category.isFavorite ? Colors.orange : Colors.grey,
                    ),
                    onPressed: () async {
                      await _categoryRepo.toggleFavorite(category.id);
                      _loadCategories();
                    },
                  ),
                  // Existing edit/delete buttons
                  if (category.isCustom) ...[
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _editCategory(category),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _deleteCategory(category),
                    ),
                  ],
                ],
              )
            : null,
      ),
    );
  }
}

// Add/Edit Category Screen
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
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.category != null) {
      _nameController.text = widget.category!.name;
      _selectedIcon = widget.category!.iconKey;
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
        // Create new
        final category = Category()
          ..name = _nameController.text.trim()
          ..iconKey = _selectedIcon
          ..type = CategoryType.money
          ..isCustom = true
          ..isFavorite = false
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now();

        await _categoryRepo.createCustomCategory(category);
        if (!mounted) return;
        context.showSuccess('Category created successfully');
      } else {
        // Update existing
        widget.category!.name = _nameController.text.trim();
        widget.category!.iconKey = _selectedIcon;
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
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _pickIcon() {
    showDialog(
      context: context,
      builder: (context) => IconPicker(
        selectedIcon: _selectedIcon,
        onIconSelected: (iconKey) {
          setState(() => _selectedIcon = iconKey);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.category != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Category' : 'Add Category')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Icon Picker
            const Text(
              'Icon',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickIcon,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Icon(
                      IconPicker.getIcon(_selectedIcon),
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 8),
                    const Text('Tap to change icon'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Name Field
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Category Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.label),
              ),
              validator: Validators.categoryName,
              autofocus: true,
            ),
            const SizedBox(height: 24),

            // Save Button
            FilledButton(
              onPressed: _loading ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isEdit ? 'Update Category' : 'Create Category'),
            ),
          ],
        ),
      ),
    );
  }
}
