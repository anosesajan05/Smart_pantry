import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SmartPantryApp());
}

class SmartPantryApp extends StatefulWidget {
  const SmartPantryApp({super.key});

  @override
  State<SmartPantryApp> createState() => _SmartPantryAppState();
}

class _SmartPantryAppState extends State<SmartPantryApp> {
  static const _storageKey = 'smart_pantry_items_v1';

  final List<PantryItem> _items = [];
  bool _loading = true;
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(_storageKey);

    if (saved == null) {
      _items.addAll(PantryItem.demoItems());
      await _saveItems();
    } else {
      try {
        final decoded = jsonDecode(saved) as List<dynamic>;
        _items.addAll(
          decoded.map(
            (entry) => PantryItem.fromJson(entry as Map<String, dynamic>),
          ),
        );
      } catch (_) {
        _items
          ..clear()
          ..addAll(PantryItem.demoItems());
      }
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveItems() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(_items.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> _upsertItem(PantryItem item) async {
    final index = _items.indexWhere((element) => element.id == item.id);
    setState(() {
      if (index == -1) {
        _items.add(item);
      } else {
        _items[index] = item;
      }
    });
    await _saveItems();
  }

  Future<void> _deleteItem(String id) async {
    setState(() => _items.removeWhere((item) => item.id == id));
    await _saveItems();
  }

  Future<void> _consumeItem(PantryItem item) async {
    if (item.quantity <= 1) {
      await _deleteItem(item.id);
      return;
    }
    await _upsertItem(item.copyWith(quantity: item.quantity - 1));
  }

  Future<void> _resetDemoData() async {
    setState(() {
      _items
        ..clear()
        ..addAll(PantryItem.demoItems());
    });
    await _saveItems();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Pantry',
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : PantryShell(
              items: List.unmodifiable(_items),
              onUpsert: _upsertItem,
              onDelete: _deleteItem,
              onConsume: _consumeItem,
              onReset: _resetDemoData,
              themeMode: _themeMode,
              onThemeChanged: (mode) => setState(() => _themeMode = mode),
            ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E7D5B),
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: brightness == Brightness.light
          ? const Color(0xFFF5F7F4)
          : const Color(0xFF101412),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class PantryShell extends StatefulWidget {
  const PantryShell({
    super.key,
    required this.items,
    required this.onUpsert,
    required this.onDelete,
    required this.onConsume,
    required this.onReset,
    required this.themeMode,
    required this.onThemeChanged,
  });

  final List<PantryItem> items;
  final Future<void> Function(PantryItem item) onUpsert;
  final Future<void> Function(String id) onDelete;
  final Future<void> Function(PantryItem item) onConsume;
  final Future<void> Function() onReset;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  State<PantryShell> createState() => _PantryShellState();
}

class _PantryShellState extends State<PantryShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
    NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Inventory'),
    NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'Smart tips'),
    NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
  ];

  Future<void> _openItemEditor([PantryItem? item]) async {
    final result = await showDialog<PantryItem>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ItemEditorDialog(item: item),
    );
    if (result != null) {
      await widget.onUpsert(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(items: widget.items, onConsume: widget.onConsume, onEdit: _openItemEditor),
      InventoryPage(
        items: widget.items,
        onEdit: _openItemEditor,
        onDelete: widget.onDelete,
        onConsume: widget.onConsume,
      ),
      SmartTipsPage(items: widget.items),
      SettingsPage(
        itemCount: widget.items.length,
        themeMode: widget.themeMode,
        onThemeChanged: widget.onThemeChanged,
        onReset: widget.onReset,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 850;
        final content = AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(_selectedIndex),
            child: pages[_selectedIndex],
          ),
        );

        return Scaffold(
          appBar: desktop
              ? null
              : AppBar(
                  title: const Row(
                    children: [
                      Icon(Icons.kitchen_outlined),
                      SizedBox(width: 10),
                      Text('Smart Pantry'),
                    ],
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Add item',
                      onPressed: _openItemEditor,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
          body: SafeArea(
            child: desktop
                ? Row(
                    children: [
                      Container(
                        width: 240,
                        color: Theme.of(context).colorScheme.surface,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Padding(
                              padding: EdgeInsets.fromLTRB(24, 28, 24, 18),
                              child: Row(
                                children: [
                                  CircleAvatar(child: Icon(Icons.kitchen_outlined)),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Smart Pantry',
                                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: NavigationRail(
                                extended: true,
                                labelType: NavigationRailLabelType.none,
                                selectedIndex: _selectedIndex,
                                onDestinationSelected: (value) => setState(() => _selectedIndex = value),
                                destinations: const [
                                  NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Dashboard')),
                                  NavigationRailDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: Text('Inventory')),
                                  NavigationRailDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: Text('Smart tips')),
                                  NavigationRailDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: Text('Settings')),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: FilledButton.icon(
                                onPressed: _openItemEditor,
                                icon: const Icon(Icons.add),
                                label: const Text('Add product'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(child: content),
                    ],
                  )
                : content,
          ),
          floatingActionButton: desktop || _selectedIndex == 3
              ? null
              : FloatingActionButton.extended(
                  onPressed: _openItemEditor,
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                ),
          bottomNavigationBar: desktop
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (value) => setState(() => _selectedIndex = value),
                  destinations: _destinations,
                ),
        );
      },
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.items,
    required this.onConsume,
    required this.onEdit,
  });

  final List<PantryItem> items;
  final Future<void> Function(PantryItem item) onConsume;
  final Future<void> Function(PantryItem? item) onEdit;

  @override
  Widget build(BuildContext context) {
    final expired = items.where((item) => item.status == ExpiryStatus.expired).length;
    final soon = items.where((item) => item.status == ExpiryStatus.expiringSoon).length;
    final lowStock = items.where((item) => item.quantity <= 1).length;
    final urgent = [...items]
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

    return PageScaffold(
      title: 'Pantry overview',
      subtitle: 'Track food, reduce waste and use products before they expire.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              MetricCard(icon: Icons.inventory_2_outlined, label: 'Total products', value: '${items.length}', helper: 'Across all categories'),
              MetricCard(icon: Icons.timer_outlined, label: 'Expiring soon', value: '$soon', helper: 'Within the next 5 days', tone: MetricTone.warning),
              MetricCard(icon: Icons.error_outline, label: 'Expired', value: '$expired', helper: 'Review and remove safely', tone: MetricTone.danger),
              MetricCard(icon: Icons.shopping_cart_outlined, label: 'Low stock', value: '$lowStock', helper: 'One unit remaining', tone: MetricTone.info),
            ],
          ),
          const SizedBox(height: 24),
          _SectionHeader(title: 'Use these first', trailing: '${min(urgent.length, 5)} priority items'),
          const SizedBox(height: 10),
          if (urgent.isEmpty)
            const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Your pantry is empty',
              message: 'Add a product to begin tracking stock and expiry dates.',
            )
          else
            ...urgent.take(5).map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PantryItemTile(
                      item: item,
                      onConsume: () => onConsume(item),
                      onEdit: () => onEdit(item),
                    ),
                  ),
                ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 620;
                  final explanation = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.eco_outlined, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 8),
                          const Text('Waste prevention score', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _scoreMessage(items),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        explanation,
                        const SizedBox(height: 18),
                        _ScoreGauge(score: _score(items)),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: explanation),
                      const SizedBox(width: 24),
                      SizedBox(width: 170, child: _ScoreGauge(score: _score(items))),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  static int _score(List<PantryItem> items) {
    if (items.isEmpty) return 100;
    final expired = items.where((item) => item.status == ExpiryStatus.expired).length;
    final soon = items.where((item) => item.status == ExpiryStatus.expiringSoon).length;
    return (100 - expired * 18 - soon * 5).clamp(0, 100).toInt();
  }

  static String _scoreMessage(List<PantryItem> items) {
    final score = _score(items);
    if (score >= 85) return 'Excellent control. Most products are fresh and your expiry risk is low.';
    if (score >= 65) return 'Good progress. Prioritise the highlighted items during the next few meals.';
    return 'Action needed. Remove expired products and plan meals around items expiring soon.';
  }
}

class InventoryPage extends StatefulWidget {
  const InventoryPage({
    super.key,
    required this.items,
    required this.onEdit,
    required this.onDelete,
    required this.onConsume,
  });

  final List<PantryItem> items;
  final Future<void> Function(PantryItem? item) onEdit;
  final Future<void> Function(String id) onDelete;
  final Future<void> Function(PantryItem item) onConsume;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String _query = '';
  String _category = 'All';
  InventorySort _sort = InventorySort.expiry;

  @override
  Widget build(BuildContext context) {
    final categories = ['All', ...PantryItem.categories];
    final filtered = widget.items.where((item) {
      final queryMatch = item.name.toLowerCase().contains(_query.toLowerCase()) ||
          item.category.toLowerCase().contains(_query.toLowerCase()) ||
          item.location.toLowerCase().contains(_query.toLowerCase());
      final categoryMatch = _category == 'All' || item.category == _category;
      return queryMatch && categoryMatch;
    }).toList();

    filtered.sort((a, b) {
      return switch (_sort) {
        InventorySort.expiry => a.expiryDate.compareTo(b.expiryDate),
        InventorySort.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        InventorySort.quantity => a.quantity.compareTo(b.quantity),
      };
    });

    return PageScaffold(
      title: 'Inventory',
      subtitle: '${filtered.length} of ${widget.items.length} products shown',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 330,
                  child: TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search product, category or location',
                    ),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                    onChanged: (value) => setState(() => _category = value ?? 'All'),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<InventorySort>(
                    initialValue: _sort,
                    decoration: const InputDecoration(labelText: 'Sort by'),
                    items: const [
                      DropdownMenuItem(value: InventorySort.expiry, child: Text('Expiry date')),
                      DropdownMenuItem(value: InventorySort.name, child: Text('Name')),
                      DropdownMenuItem(value: InventorySort.quantity, child: Text('Quantity')),
                    ],
                    onChanged: (value) => setState(() => _sort = value ?? InventorySort.expiry),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: EmptyState(icon: Icons.search_off, title: 'No matching products', message: 'Adjust the search term or category filter.'),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 1200
                          ? 3
                          : constraints.maxWidth >= 760
                              ? 2
                              : 1;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          mainAxisExtent: 190,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return InventoryCard(
                            item: item,
                            onEdit: () => widget.onEdit(item),
                            onDelete: () => _confirmDelete(item),
                            onConsume: () => widget.onConsume(item),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(PantryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('Remove ${item.name} from the pantry?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.onDelete(item.id);
    }
  }
}

enum InventorySort { expiry, name, quantity }

class SmartTipsPage extends StatelessWidget {
  const SmartTipsPage({super.key, required this.items});

  final List<PantryItem> items;

  @override
  Widget build(BuildContext context) {
    final expiring = items.where((item) => item.status != ExpiryStatus.fresh).toList()
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    final suggestions = _buildSuggestions(expiring);

    return PageScaffold(
      title: 'Smart consumption tips',
      subtitle: 'Simple rule-based recommendations generated from your expiry data.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(Icons.auto_awesome, color: Theme.of(context).colorScheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Why this is innovative', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        SizedBox(height: 6),
                        Text('The app does more than store a list. It calculates expiry risk, prioritises products and proposes practical meal actions to reduce household food waste.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _SectionHeader(title: 'Recommended actions', trailing: '${suggestions.length} suggestions'),
          const SizedBox(height: 10),
          if (suggestions.isEmpty)
            const EmptyState(icon: Icons.check_circle_outline, title: 'No urgent action', message: 'All tracked products are currently fresh.')
          else
            ...suggestions.map(
              (suggestion) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(suggestion.icon, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(suggestion.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                              const SizedBox(height: 5),
                              Text(suggestion.message),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          _SectionHeader(title: 'Suggested meal combinations', trailing: 'Based on pantry categories'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _mealIdeas(items).map((idea) => _MealIdeaCard(idea: idea)).toList(),
          ),
        ],
      ),
    );
  }

  static List<SmartSuggestion> _buildSuggestions(List<PantryItem> expiring) {
    return expiring.take(6).map((item) {
      if (item.status == ExpiryStatus.expired) {
        return SmartSuggestion(
          icon: Icons.delete_outline,
          title: 'Review ${item.name}',
          message: 'This item is expired. Check food safety guidance and remove it if it is no longer safe.',
        );
      }
      return SmartSuggestion(
        icon: Icons.restaurant_menu,
        title: 'Use ${item.name} next',
        message: '${item.expiryLabel}. Move it to the front of the ${item.location.toLowerCase()} and include it in your next meal.',
      );
    }).toList();
  }

  static List<MealIdea> _mealIdeas(List<PantryItem> items) {
    final categories = items.map((item) => item.category).toSet();
    final ideas = <MealIdea>[];
    if (categories.contains('Vegetables')) {
      ideas.add(const MealIdea('Quick vegetable stir-fry', 'Combine vegetables with rice, noodles or bread.', Icons.ramen_dining));
    }
    if (categories.contains('Dairy') && categories.contains('Bakery')) {
      ideas.add(const MealIdea('Breakfast toast', 'Use bread with cheese, yoghurt or milk-based sides.', Icons.breakfast_dining));
    }
    if (categories.contains('Protein')) {
      ideas.add(const MealIdea('Protein bowl', 'Pair protein with vegetables and grains for a balanced meal.', Icons.rice_bowl));
    }
    if (categories.contains('Fruit')) {
      ideas.add(const MealIdea('Fruit smoothie', 'Blend ripe fruit with milk or yoghurt before it spoils.', Icons.local_drink_outlined));
    }
    if (ideas.isEmpty) {
      ideas.add(const MealIdea('Flexible pantry meal', 'Combine the nearest-expiry item with one staple and one fresh component.', Icons.lightbulb_outline));
    }
    return ideas.take(4).toList();
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.itemCount,
    required this.themeMode,
    required this.onThemeChanged,
    required this.onReset,
  });

  final int itemCount;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final Future<void> Function() onReset;

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Settings and project information',
      subtitle: 'Presentation-ready details for the classroom demonstration.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Appearance', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined), label: Text('Light')),
                      ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined), label: Text('Dark')),
                      ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.settings_suggest_outlined), label: Text('System')),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (selection) => onThemeChanged(selection.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Data controls', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text('$itemCount products are stored locally on this device.'),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => _confirmReset(context),
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Restore demonstration data'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Technical summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  const _TechnicalRow(label: 'Framework', value: 'Flutter and Dart'),
                  const _TechnicalRow(label: 'Storage', value: 'SharedPreferences with JSON'),
                  const _TechnicalRow(label: 'Target platforms', value: 'Web, Windows and Android'),
                  const _TechnicalRow(label: 'Design', value: 'Responsive Material 3 interface'),
                  const _TechnicalRow(label: 'Privacy', value: 'Local-first; no account or cloud upload'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore demo data?'),
        content: const Text('Your current pantry items will be replaced with the original demonstration set.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Restore')),
        ],
      ),
    );
    if (result == true) {
      await onReset();
    }
  }
}

class ItemEditorDialog extends StatefulWidget {
  const ItemEditorDialog({super.key, this.item});

  final PantryItem? item;

  @override
  State<ItemEditorDialog> createState() => _ItemEditorDialogState();
}

class _ItemEditorDialogState extends State<ItemEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late String _category;
  late String _location;
  late DateTime _expiryDate;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _quantityController = TextEditingController(text: item?.quantity.toString() ?? '1');
    _unitController = TextEditingController(text: item?.unit ?? 'pcs');
    _category = item?.category ?? PantryItem.categories.first;
    _location = item?.location ?? PantryItem.locations.first;
    _expiryDate = item?.expiryDate ?? DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'Add pantry product' : 'Edit pantry product'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Product name', prefixIcon: Icon(Icons.label_outline)),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Enter a product name' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined)),
                  items: PantryItem.categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                  onChanged: (value) => setState(() => _category = value ?? _category),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Quantity', prefixIcon: Icon(Icons.numbers)),
                        validator: (value) {
                          final parsed = int.tryParse(value ?? '');
                          return parsed == null || parsed < 1 ? 'Use a number above 0' : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _unitController,
                        decoration: const InputDecoration(labelText: 'Unit', hintText: 'pcs, kg, L'),
                        validator: (value) => value == null || value.trim().isEmpty ? 'Enter a unit' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _location,
                  decoration: const InputDecoration(labelText: 'Storage location', prefixIcon: Icon(Icons.place_outlined)),
                  items: PantryItem.locations.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                  onChanged: (value) => setState(() => _location = value ?? _location),
                ),
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Expiry date', prefixIcon: Icon(Icons.event_outlined)),
                    child: Text(formatDate(_expiryDate)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton.icon(onPressed: _submit, icon: const Icon(Icons.save_outlined), label: const Text('Save product')),
      ],
    );
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      initialDate: _expiryDate,
    );
    if (selected != null) {
      setState(() => _expiryDate = selected);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.item;
    final item = PantryItem(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      category: _category,
      quantity: int.parse(_quantityController.text.trim()),
      unit: _unitController.text.trim(),
      location: _location,
      expiryDate: _expiryDate,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    Navigator.pop(context, item);
  }
}

class PageScaffold extends StatelessWidget {
  const PageScaffold({super.key, required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text(subtitle, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.helper,
    this.tone = MetricTone.normal,
  });

  final IconData icon;
  final String label;
  final String value;
  final String helper;
  final MetricTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      MetricTone.normal => (Theme.of(context).colorScheme.primaryContainer, Theme.of(context).colorScheme.onPrimaryContainer),
      MetricTone.warning => (const Color(0xFFFFE3B3), const Color(0xFF744500)),
      MetricTone.danger => (const Color(0xFFFFDAD6), const Color(0xFF93000A)),
      MetricTone.info => (const Color(0xFFD5E4FF), const Color(0xFF00468C)),
    };
    return SizedBox(
      width: 245,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(backgroundColor: colors.$1, foregroundColor: colors.$2, child: Icon(icon)),
              const SizedBox(height: 16),
              Text(value, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 5),
              Text(helper, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

enum MetricTone { normal, warning, danger, info }

class PantryItemTile extends StatelessWidget {
  const PantryItemTile({super.key, required this.item, required this.onConsume, required this.onEdit});

  final PantryItem item;
  final VoidCallback onConsume;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CategoryAvatar(category: item.category),
        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${item.quantity} ${item.unit} • ${item.location} • ${formatDate(item.expiryDate)}'),
        trailing: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            ExpiryChip(item: item),
            IconButton(tooltip: 'Use one', onPressed: onConsume, icon: const Icon(Icons.remove_circle_outline)),
            IconButton(tooltip: 'Edit', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
          ],
        ),
      ),
    );
  }
}

class InventoryCard extends StatelessWidget {
  const InventoryCard({
    super.key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onConsume,
  });

  final PantryItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onConsume;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryAvatar(category: item.category),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      Text(item.category, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const Spacer(),
            ExpiryChip(item: item),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text('${item.quantity} ${item.unit} • ${item.location}', style: const TextStyle(fontWeight: FontWeight.w600))),
                TextButton.icon(onPressed: onConsume, icon: const Icon(Icons.remove_circle_outline), label: const Text('Use one')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final icon = switch (category) {
      'Vegetables' => Icons.eco_outlined,
      'Fruit' => Icons.apple_outlined,
      'Dairy' => Icons.local_drink_outlined,
      'Protein' => Icons.egg_alt_outlined,
      'Bakery' => Icons.bakery_dining_outlined,
      'Frozen' => Icons.ac_unit,
      'Beverages' => Icons.local_cafe_outlined,
      _ => Icons.inventory_2_outlined,
    };
    return CircleAvatar(
      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
      foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
      child: Icon(icon),
    );
  }
}

class ExpiryChip extends StatelessWidget {
  const ExpiryChip({super.key, required this.item});

  final PantryItem item;

  @override
  Widget build(BuildContext context) {
    final data = switch (item.status) {
      ExpiryStatus.fresh => (const Color(0xFFD7F5E5), const Color(0xFF0B5F3F), Icons.check_circle_outline),
      ExpiryStatus.expiringSoon => (const Color(0xFFFFE4B7), const Color(0xFF744700), Icons.timer_outlined),
      ExpiryStatus.expired => (const Color(0xFFFFDAD6), const Color(0xFF93000A), Icons.error_outline),
    };
    return Chip(
      avatar: Icon(data.$3, size: 18, color: data.$2),
      label: Text(item.expiryLabel),
      backgroundColor: data.$1,
      labelStyle: TextStyle(color: data.$2, fontWeight: FontWeight.w700),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(34),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 46, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreGauge extends StatelessWidget {
  const _ScoreGauge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 120,
          height: 120,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(value: score / 100, strokeWidth: 11, backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest),
              Center(child: Text('$score%', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text('Pantry health'),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        Text(trailing, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _MealIdeaCard extends StatelessWidget {
  const _MealIdeaCard({required this.idea});

  final MealIdea idea;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(idea.icon, size: 30, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(idea.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(idea.description),
            ],
          ),
        ),
      ),
    );
  }
}

class _TechnicalRow extends StatelessWidget {
  const _TechnicalRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 150, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class SmartSuggestion {
  const SmartSuggestion({required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;
}

class MealIdea {
  const MealIdea(this.title, this.description, this.icon);

  final String title;
  final String description;
  final IconData icon;
}

class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.location,
    required this.expiryDate,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String category;
  final int quantity;
  final String unit;
  final String location;
  final DateTime expiryDate;
  final DateTime createdAt;

  static const categories = [
    'Vegetables',
    'Fruit',
    'Dairy',
    'Protein',
    'Bakery',
    'Frozen',
    'Beverages',
    'Dry goods',
    'Other',
  ];

  static const locations = ['Fridge', 'Freezer', 'Cupboard', 'Counter', 'Other'];

  ExpiryStatus get status {
    final today = DateUtils.dateOnly(DateTime.now());
    final expiry = DateUtils.dateOnly(expiryDate);
    final days = expiry.difference(today).inDays;
    if (days < 0) return ExpiryStatus.expired;
    if (days <= 5) return ExpiryStatus.expiringSoon;
    return ExpiryStatus.fresh;
  }

  String get expiryLabel {
    final today = DateUtils.dateOnly(DateTime.now());
    final expiry = DateUtils.dateOnly(expiryDate);
    final days = expiry.difference(today).inDays;
    if (days < -1) return 'Expired ${days.abs()} days ago';
    if (days == -1) return 'Expired yesterday';
    if (days == 0) return 'Expires today';
    if (days == 1) return 'Expires tomorrow';
    return 'Expires in $days days';
  }

  PantryItem copyWith({int? quantity}) {
    return PantryItem(
      id: id,
      name: name,
      category: category,
      quantity: quantity ?? this.quantity,
      unit: unit,
      location: location,
      expiryDate: expiryDate,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'quantity': quantity,
        'unit': unit,
        'location': location,
        'expiryDate': expiryDate.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory PantryItem.fromJson(Map<String, dynamic> json) {
    return PantryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      quantity: json['quantity'] as int,
      unit: json['unit'] as String,
      location: json['location'] as String,
      expiryDate: DateTime.parse(json['expiryDate'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  static List<PantryItem> demoItems() {
    final now = DateTime.now();
    PantryItem item(String name, String category, int quantity, String unit, String location, int days) {
      return PantryItem(
        id: '${name}_${now.microsecondsSinceEpoch}_$days',
        name: name,
        category: category,
        quantity: quantity,
        unit: unit,
        location: location,
        expiryDate: DateUtils.dateOnly(now.add(Duration(days: days))),
        createdAt: now,
      );
    }

    return [
      item('Spinach', 'Vegetables', 1, 'bag', 'Fridge', 1),
      item('Greek yoghurt', 'Dairy', 2, 'cups', 'Fridge', 3),
      item('Whole-grain bread', 'Bakery', 1, 'loaf', 'Counter', 4),
      item('Chicken breast', 'Protein', 2, 'packs', 'Freezer', 35),
      item('Bananas', 'Fruit', 5, 'pcs', 'Counter', 2),
      item('Milk', 'Dairy', 1, 'L', 'Fridge', 7),
      item('Basmati rice', 'Dry goods', 2, 'kg', 'Cupboard', 180),
      item('Tomatoes', 'Vegetables', 6, 'pcs', 'Counter', -1),
    ];
  }
}

enum ExpiryStatus { fresh, expiringSoon, expired }

String formatDate(DateTime value) {
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  return '$day.$month.${value.year}';
}
