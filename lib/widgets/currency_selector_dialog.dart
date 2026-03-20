import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/models/currency_model.dart';
import '../services/currency_service.dart';

/// Currency selector dialog
class CurrencySelector extends StatefulWidget {
  const CurrencySelector({super.key});

  @override
  State<CurrencySelector> createState() => _CurrencySelectorState();
}

class _CurrencySelectorState extends State<CurrencySelector> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showAllCurrencies = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currencies = Currencies.all;
    final filteredCurrencies = currencies.where((currency) {
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      return currency.code.toLowerCase().contains(query) ||
          currency.name.toLowerCase().contains(query);
    }).toList();

    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600, maxWidth: 400),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.currency_exchange),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Select Currency',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Search field
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search currency...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Currency list
            Expanded(
              child: ListView.builder(
                itemCount: filteredCurrencies.length,
                itemBuilder: (context, index) {
                  final currency = filteredCurrencies[index];
                  final isSelected =
                      currency.code == CurrencyService.instance.code;

                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: currency.pngAsset != null
                            ? Image.asset(
                                currency.pngAsset!,
                                width: 24,
                                height: 24,
                                color: Theme.of(context).colorScheme.primary,
                                colorBlendMode: BlendMode.srcIn,
                              )
                            : Text(
                                currency.symbol,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                      ),
                    ),
                    title: Text(
                      currency.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${currency.code} • ${currency.symbol}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_circle,
                            color: Theme.of(context).colorScheme.primary,
                          )
                        : null,
                    selected: isSelected,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      // ✅ CRITICAL FIX: Only return the selected currency
                      // DO NOT update global currency service here!
                      Navigator.pop(context, currency);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  final Currency currency;
  final bool isSelected;
  final VoidCallback onTap;

  const _CurrencyTile({
    required this.currency,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withOpacity(isDark ? 0.2 : 0.1)
              : null,
          border: isSelected
              ? Border(left: BorderSide(color: primaryColor, width: 4))
              : null,
        ),
        child: Row(
          children: [
            // Currency symbol container — SVG for AED, text for others
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: currency.pngAsset != null
                    ? Image.asset(
                        currency.pngAsset!,
                        width: 25,
                        height: 25,
                        color: primaryColor,
                        colorBlendMode: BlendMode.srcIn,
                      )
                    : Text(
                        currency.symbol,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 16),

            // Currency info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currency.code,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isSelected ? primaryColor : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    currency.name,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),

            // Example format — SVG + amount side by side
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (currency.pngAsset != null)
                      Image.asset(
                        currency.pngAsset!,
                        width: 15,
                        height: 15,
                        color: primaryColor,
                        colorBlendMode: BlendMode.srcIn,
                      )
                    else
                      Text(
                        currency.symbol,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? primaryColor : null,
                        ),
                      ),
                    const SizedBox(width: 3),
                    Text(
                      currency.format(1234.56, showSymbol: false),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? primaryColor : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Example',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontSize: 10),
                ),
              ],
            ),

            // Selected indicator
            if (isSelected) ...[
              const SizedBox(width: 12),
              Icon(Icons.check_circle, color: primaryColor, size: 24),
            ],
          ],
        ),
      ),
    );
  }
}
