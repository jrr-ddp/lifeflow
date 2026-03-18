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
  String _searchQuery = '';
  bool _showAllCurrencies = false;

  @override
  Widget build(BuildContext context) {
    final currentCurrency = CurrencyService.instance.current;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredCurrencies = _searchQuery.isEmpty
        ? (_showAllCurrencies ? Currencies.all : Currencies.popular)
        : Currencies.all
              .where(
                (c) =>
                    c.code.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                    c.name.toLowerCase().contains(_searchQuery.toLowerCase()),
              )
              .toList();

    return Dialog(
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600, maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.attach_money,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Select Currency',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Search currency...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                        if (value.isNotEmpty) {
                          _showAllCurrencies = true;
                        }
                      });
                    },
                  ),
                ],
              ),
            ),

            // Currency list
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount:
                    filteredCurrencies.length +
                    (_searchQuery.isEmpty && !_showAllCurrencies ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_searchQuery.isEmpty &&
                      !_showAllCurrencies &&
                      index == filteredCurrencies.length) {
                    return Padding(
                      padding: const EdgeInsets.all(8),
                      child: OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _showAllCurrencies = true;
                          });
                        },
                        icon: const Icon(Icons.expand_more),
                        label: Text(
                          'Show all ${Currencies.all.length} currencies',
                        ),
                      ),
                    );
                  }

                  final currency = filteredCurrencies[index];
                  final isSelected = currency.code == currentCurrency.code;

                  return _CurrencyTile(
                    currency: currency,
                    isSelected: isSelected,
                    onTap: () async {
                      HapticFeedback.lightImpact();
                      await CurrencyService.instance.setCurrency(currency);
                      if (!mounted) return;
                      Navigator.pop(context, currency);
                    },
                  );
                },
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primaryContainer.withOpacity(0.3),
                border: Border(
                  top: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Currency applies to all new transactions',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ),
                ],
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
