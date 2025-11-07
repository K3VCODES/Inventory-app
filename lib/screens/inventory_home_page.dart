// lib/screens/inventory_home_page.dart
import 'package:flutter/material.dart';
import '../models/item.dart';
import '../services/firestore_service.dart';
import 'add_edit_item_screen.dart';

class InventoryHomePage extends StatefulWidget {
  final String title;
  const InventoryHomePage({super.key, required this.title});

  @override
  State<InventoryHomePage> createState() => _InventoryHomePageState();
}

class _InventoryHomePageState extends State<InventoryHomePage> {
  String _query = '';
  String _selectedCategory = 'All';
  bool _lowStockOnly = false; // Low Stock filter (< 5)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search by name...',
                filled: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<List<Item>>(
        stream: FirestoreService.instance.getItemsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // Raw items
          final allItems = snapshot.data!;

          // Build dynamic categories (plus "All")
          final categories = <String>{'All', ...allItems.map((e) => e.category).where((c) => c.trim().isNotEmpty)};
          if (!categories.contains(_selectedCategory)) {
            _selectedCategory = 'All';
          }

          // ----- Data Insights (Dashboard) -----
          final uniqueCount = allItems.length;
          final totalValue = allItems.fold<double>(0, (sum, i) => sum + i.price * i.quantity);
          final outOfStockItems = allItems.where((i) => i.quantity == 0).toList();
          final outOfStock = outOfStockItems.length;

          // ----- Apply Filters -----
          List<Item> items = allItems;

          if (_query.isNotEmpty) {
            items = items.where((i) => i.name.toLowerCase().contains(_query)).toList();
          }
          if (_selectedCategory != 'All') {
            items = items.where((i) => i.category == _selectedCategory).toList();
          }
          if (_lowStockOnly) {
            items = items.where((i) => i.quantity < 5).toList();
          }

          return Column(
            children: [
              // ----- Dashboard Card -----
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                child: Card(
                  elevation: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _StatTile(label: 'Items', value: '$uniqueCount', icon: Icons.inventory_2),
                            const SizedBox(width: 12),
                            _StatTile(label: 'Total Value', value: '\$${totalValue.toStringAsFixed(2)}', icon: Icons.attach_money),
                            const SizedBox(width: 12),
                            _StatTile(label: 'Out of Stock', value: '$outOfStock', icon: Icons.warning_amber_rounded),
                          ],
                        ),
                        if (outOfStock > 0) const SizedBox(height: 8),
                        if (outOfStock > 0)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: const Text('View out-of-stock items', style: TextStyle(fontSize: 14)),
                            children: outOfStockItems
                                .map((i) => ListTile(
                                      dense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 0),
                                      title: Text(i.name),
                                      subtitle: Text(i.category),
                                    ))
                                .toList(),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // ----- Filter Chips (Category + Low Stock) -----
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    // Category chips
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(c),
                          selected: _selectedCategory == c,
                          onSelected: (_) => setState(() => _selectedCategory = c),
                        ),
                      ),
                    // Low stock chip
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        avatar: const Icon(Icons.local_offer, size: 18),
                        label: const Text('Low Stock (<5)'),
                        selected: _lowStockOnly,
                        onSelected: (v) => setState(() => _lowStockOnly = v),
                      ),
                    ),
                  ],
                ),
              ),

              // ----- Items List -----
              const SizedBox(height: 6),
              Expanded(
                child: items.isEmpty
                    ? const Center(child: Text('No items match your filters'))
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Dismissible(
                            key: ValueKey(item.id ?? index),
                            background: Container(color: Colors.red),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) {
                              if (item.id != null) {
                                FirestoreService.instance.deleteItem(item.id!);
                              }
                            },
                            child: ListTile(
                              title: Text(item.name),
                              subtitle: Text('${item.category} • Qty ${item.quantity} • \$${item.price.toStringAsFixed(2)}'),
                              trailing: Text(
                                '\$${(item.quantity * item.price).toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => AddEditItemScreen(item: item)),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddEditItemScreen()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatTile({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
