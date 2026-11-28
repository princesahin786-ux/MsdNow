import 'package:flutter/material.dart';

void main() => runApp(const MsdNowApp());

const green = Color(0xFF078A45);
const ink = Color(0xFF172B25);
const pale = Color(0xFFF3F8F4);

class Product {
  final String name, category, emoji, specs;
  final int price;
  const Product(this.name, this.category, this.emoji, this.price, this.specs);
}

const products = <Product>[
  Product('Samsung Galaxy A55 5G', 'Smartphone', '📱', 34999, '8GB RAM • 256GB • 5000mAh'),
  Product('Redmi Note 13 5G', 'Smartphone', '📱', 24999, '8GB RAM • 256GB storage'),
  Product('Smart LED TV 43 inch', 'TV', '📺', 21999, '4K ready • Smart features'),
  Product('1.5 Ton Inverter AC', 'AC', '❄️', 38990, '5 Star • Inverter technology'),
  Product('Double Door Refrigerator', 'Fridge', '🧊', 28990, 'Frost-free • 300L'),
  Product('Convection Microwave', 'Microwave', '♨️', 12490, '28L • Multi-function'),
  Product('Front Load Washing Machine', 'Washing Machine', '🧺', 31990, '7kg • Fully automatic'),
];

class MsdNowApp extends StatefulWidget {
  const MsdNowApp({super.key});
  @override
  State<MsdNowApp> createState() => _MsdNowAppState();
}

class _MsdNowAppState extends State<MsdNowApp> {
  final Map<Product, int> cart = {};
  int tab = 0;
  String query = '';
  String category = 'All';

  int get total => cart.entries.fold(0, (s, e) => s + e.key.price * e.value);
  int get count => cart.values.fold(0, (s, n) => s + n);

  void add(Product p) => setState(() => cart[p] = (cart[p] ?? 0) + 1);

  void remove(Product p) {
    setState(() {
      if ((cart[p] ?? 0) <= 1) {
        cart.remove(p);
      } else {
        cart[p] = cart[p]! - 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'MsdNow',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: green),
          scaffoldBackgroundColor: const Color(0xFFFAFCFA),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: ink,
            elevation: 0,
          ),
        ),
        home: Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.shopping_bag, color: green, size: 29),
                const SizedBox(width: 8),
                const Text('Msd', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
                const Text('Now', style: TextStyle(fontWeight: FontWeight.w800, color: green)),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () => setState(() => tab = 2),
                icon: Badge(
                  label: Text('$count'),
                  isLabelVisible: count > 0,
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
              ),
            ],
          ),
          body: IndexedStack(
            index: tab,
            children: [homePage(), categoriesPage(), cartPage(), ordersPage(), accountPage()],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (v) => setState(() => tab = v),
            destinations: [
              const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
              const NavigationDestination(icon: Icon(Icons.grid_view), label: 'Categories'),
              NavigationDestination(
                icon: Badge(
                  label: Text('$count'),
                  isLabelVisible: count > 0,
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                label: 'Cart',
              ),
              const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
              const NavigationDestination(icon: Icon(Icons.person_outline), label: 'Account'),
            ],
          ),
        ),
      );

  Widget homePage() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF087D42), Color(0xFF19A65B)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOUR ELECTRONICS, DELIVERED', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('Big Deals\nBig Savings!', style: TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900)),
                SizedBox(height: 8),
                Text('Order-based delivery across Murshidabad', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: (v) => setState(() {
              query = v;
              tab = 1;
            }),
            decoration: InputDecoration(
              hintText: 'Search smartphones, TV, AC...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Shop by category'),
          const SizedBox(height: 10),
          SizedBox(
            height: 94,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['Smartphone', 'TV', 'AC', 'Fridge', 'Microwave', 'Washing Machine']
                  .map((c) => GestureDetector(
                        onTap: () => setState(() {
                          category = c;
                          tab = 1;
                        }),
                        child: Container(
                          width: 83,
                          margin: const EdgeInsets.only(right: 9),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(categoryEmoji(c), style: const TextStyle(fontSize: 28)),
                              const SizedBox(height: 5),
                              Text(c, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Popular products'),
          const SizedBox(height: 10),
          productGrid(products.take(4).toList()),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFE5F5E8), borderRadius: BorderRadius.circular(14)),
            child: const Row(
              children: [
                Icon(Icons.local_shipping_outlined, color: green),
                SizedBox(width: 10),
                Expanded(
                  child: Text('Delivery date is confirmed after product and location verification.',
                      style: TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      );

  Widget categoriesPage() {
    final filtered = products.where((p) =>
        (category == 'All' || p.category == category) &&
        (query.isEmpty || p.name.toLowerCase().contains(query.toLowerCase()))).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionTitle('All electronics'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: ['All', 'Smartphone', 'TV', 'AC', 'Fridge', 'Microwave', 'Washing Machine']
              .map((c) => ChoiceChip(
                    label: Text(c),
                    selected: category == c,
                    onSelected: (_) => setState(() => category = c),
                  ))
              .toList(),
        ),
        const SizedBox(height: 12),
        productGrid(filtered),
      ],
    );
  }

  Widget productGrid(List<Product> list) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: list.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: .72,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemBuilder: (_, i) {
          final p = list[i];
          return InkWell(
            onTap: () => showProduct(p),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7EEE8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Center(child: Text(p.emoji, style: const TextStyle(fontSize: 58)))),
                  Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(p.specs, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: Colors.black54)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: Text(money(p.price),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                      IconButton(onPressed: () => add(p),
                          icon: const Icon(Icons.add_circle, color: green)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );

  void showProduct(Product p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Text(p.emoji, style: const TextStyle(fontSize: 86))),
            Text(p.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(p.specs),
            const SizedBox(height: 8),
            Text(money(p.price),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: green)),
            const Text('Brand warranty as applicable. Final availability and delivery date will be confirmed before purchase.'),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  add(p);
                  Navigator.pop(context);
                },
                child: const Text('Add to Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget cartPage() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Your Cart'),
          const SizedBox(height: 12),
          if (cart.isEmpty) const EmptyState('Your cart is empty'),
          ...cart.entries.map((e) => Card(
                color: Colors.white,
                child: ListTile(
                  leading: Text(e.key.emoji, style: const TextStyle(fontSize: 30)),
                  title: Text(e.key.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${money(e.key.price)} × ${e.value}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(onPressed: () => remove(e.key), icon: const Icon(Icons.remove_circle_outline)),
                      Text('${e.value}'),
                      IconButton(onPressed: () => add(e.key), icon: const Icon(Icons.add_circle_outline)),
                    ],
                  ),
                ),
              )),
          if (cart.isNotEmpty) ...[
            const Divider(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(money(total), style: const TextStyle(fontSize: 20, color: green, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: checkout, child: const Text('Proceed to Checkout')),
          ],
        ],
      );

  void checkout() {
    final address = TextEditingController();
    String payment = 'Cash on Delivery';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Checkout', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              TextField(
                controller: address,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Full delivery address',
                  hintText: 'Village / Town, PIN code',
                ),
              ),
              const SizedBox(height: 12),
              const Text('Payment method'),
              RadioListTile<String>(
                value: 'Cash on Delivery',
                groupValue: payment,
                onChanged: (v) => setSheet(() => payment = v!),
                title: const Text('Cash on Delivery'),
              ),
              RadioListTile<String>(
                value: 'Online payment (demo)',
                groupValue: payment,
                onChanged: (v) => setSheet(() => payment = v!),
                title: const Text('Online payment'),
              ),
              Text('Order total: ${money(total)}'),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (address.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter your delivery address.')),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    setState(() {
                      cart.clear();
                      tab = 3;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Demo order placed. Connect backend to save real orders.')),
                    );
                  },
                  child: const Text('Place Demo Order'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget ordersPage() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Order tracking'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.check_circle, color: green),
                  SizedBox(width: 8),
                  Text('Sample order status', style: TextStyle(fontWeight: FontWeight.bold)),
                ]),
                SizedBox(height: 18),
                StepLine('Order placed', true),
                StepLine('Availability checking', true),
                StepLine('Supplier purchase', false),
                StepLine('Ready for delivery', false),
                StepLine('Delivered', false),
                SizedBox(height: 8),
                Text('Real-time tracking will be enabled after backend and rider app integration.',
                    style: TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ],
      );

  Widget accountPage() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('My Account'),
          const SizedBox(height: 12),
          const CircleAvatar(radius: 34, backgroundColor: pale,
              child: Icon(Icons.person, size: 38, color: green)),
          const SizedBox(height: 12),
          const Center(child: Text('Welcome to MsdNow',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
          const SizedBox(height: 16),
          for (final item in ['My Orders', 'Saved Addresses', 'Returns & Refunds', 'Help & Support', 'About MsdNow'])
            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.chevron_right, color: green),
                title: Text(item),
              ),
            ),
        ],
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: ink));
}

class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(36), child: Center(child: Text(text)));
}

class StepLine extends StatelessWidget {
  final String label;
  final bool done;
  const StepLine(this.label, this.done, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: done ? green : Colors.grey),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(fontWeight: done ? FontWeight.w600 : FontWeight.normal)),
          ],
        ),
      );
}

String money(int n) =>
    '₹${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}';

String categoryEmoji(String c) => switch (c) {
      'Smartphone' => '📱',
      'TV' => '📺',
      'AC' => '❄️',
      'Fridge' => '🧊',
      'Microwave' => '♨️',
      'Washing Machine' => '🧺',
      _ => '🛍️',
    };
