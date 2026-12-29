
import 'package:flutter/material.dart';

void main() {
  runApp(const AvsApp());
}

class AvsApp extends StatelessWidget {
  const AvsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AVS Yönetim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class Product {
  String name;
  String warehouse;
  int quantity;
  DateTime expiry;

  Product({
    required this.name,
    required this.warehouse,
    required this.quantity,
    required this.expiry,
  });
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<String> warehouses = ['Ana Depo'];
  final List<Product> products = [];

  int get expiredCount =>
      products.where((p) => p.expiry.isBefore(DateTime.now())).length;

  int get upcomingCount => products.where((p) {
    final days = p.expiry.difference(DateTime.now()).inDays;
    return days >= 0 && days <= 30;
  }).length;

  void addProduct() {
    final nameController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    String selectedWarehouse = warehouses.first;
    DateTime selectedDate = DateTime.now().add(
      const Duration(days: 30),
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Yeni Ürün Ekle'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Ürün adı',
                      ),
                    ),
                    TextField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Miktar',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedWarehouse,
                      decoration: const InputDecoration(
                        labelText: 'Depo',
                      ),
                      items: warehouses.map((warehouse) {
                        return DropdownMenuItem(
                          value: warehouse,
                          child: Text(warehouse),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedWarehouse = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Son kullanma: ${selectedDate.day}.${selectedDate.month}.${selectedDate.year}',
                    ),
                    TextButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) {
                          setDialogState(() {
                            selectedDate = date;
                          });
                        }
                      },
                      child: const Text('Tarih Seç'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('İptal'),
                ),
                FilledButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    final quantity =
                        int.tryParse(quantityController.text) ?? 0;

                    if (name.isEmpty || quantity <= 0) return;

                    setState(() {
                      products.add(Product(
                        name: name,
                        warehouse: selectedWarehouse,
                        quantity: quantity,
                        expiry: selectedDate,
                      ));
                    });

                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void addWarehouse() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Depo Ekle'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Depo adı',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty && !warehouses.contains(name)) {
                setState(() {
                  warehouses.add(name);
                });
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }

  Widget statistic(String title, int value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(title),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AVS Yönetim'),
        actions: [
          IconButton(
            onPressed: addWarehouse,
            icon: const Icon(Icons.warehouse),
            tooltip: 'Depo ekle',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: statistic(
                    'Toplam Ürün',
                    products.length,
                    Icons.inventory_2,
                  ),
                ),
                Expanded(
                  child: statistic(
                    'Süresi Yaklaşan',
                    upcomingCount,
                    Icons.warning_amber,
                  ),
                ),
                Expanded(
                  child: statistic(
                    'Süresi Geçen',
                    expiredCount,
                    Icons.error_outline,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Depo sayısı: ${warehouses.length}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: products.isEmpty
                ? const Center(
                    child: Text('Henüz ürün eklenmedi.'),
                  )
                : ListView.builder(
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      final date = product.expiry;
                      final isExpired =
                          date.isBefore(DateTime.now());

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        child: ListTile(
                          leading: Icon(
                            isExpired
                                ? Icons.error
                                : Icons.inventory,
                            color: isExpired
                                ? Colors.red
                                : Colors.green,
                          ),
                          title: Text(product.name),
                          subtitle: Text(
                            '${product.warehouse} • '
                            'Miktar: ${product.quantity}\n'
                            'SKT: ${date.day}.${date.month}.${date.year}',
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () {
                              setState(() {
                                products.removeAt(index);
                              });
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addProduct,
        icon: const Icon(Icons.add),
        label: const Text('Ürün Ekle'),
      ),
    );
  }
}
