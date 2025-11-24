import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late Future<List<Map<String, dynamic>>> ordersFuture;
  final Set<String> _updating = {}; // loading indicator for update

  @override
  void initState() {
    super.initState();
    ordersFuture = getAllOrders();
  }

  /// Fetch all orders from all users
  Future<List<Map<String, dynamic>>> getAllOrders() async {
    try {
      List<Map<String, dynamic>> allOrders = [];
      QuerySnapshot usersSnapshot =
          await FirebaseFirestore.instance.collection('users').get();

      for (var userDoc in usersSnapshot.docs) {
        String userId = userDoc.id;

        // récupérer nom + prenom
        String firstname = userDoc.data().toString().contains('nom')
            ? userDoc['nom']
            : 'Nom';
        String lastname = userDoc.data().toString().contains('prenom')
            ? userDoc['prenom']
            : 'Prénom';

        QuerySnapshot ordersSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('orders')
            .get();

        for (var orderDoc in ordersSnapshot.docs) {
          var data = orderDoc.data() as Map<String, dynamic>;

          data['orderId'] = orderDoc.id;
          data['userId'] = userId;
          data['clientName'] = "$firstname $lastname";

          allOrders.add(data);
        }
      }

      allOrders.sort((a, b) {
        final ta = a['timestamp'];
        final tb = b['timestamp'];
        if (ta is Timestamp && tb is Timestamp) {
          return tb.compareTo(ta);
        }
        return 0;
      });

      return allOrders;
    } catch (e, st) {
      debugPrint('getAllOrders error: $e\n$st');
      return [];
    }
  }

  /// Update order status (manual version)
  Future<void> updateOrderStatus({
    required String userId,
    required String orderId,
    required String currentStatus,
  }) async {
    if (userId.isEmpty || orderId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('userId ou orderId manquant !')),
      );
      return;
    }

    final orderKey = '$userId/$orderId';
    setState(() => _updating.add(orderKey));

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('orders')
          .doc(orderId)
          .update({'status': currentStatus});

      setState(() {
        ordersFuture = getAllOrders();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Statut changé → $currentStatus")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur : $e")),
      );
    } finally {
      setState(() => _updating.remove(orderKey));
    }
  }

  /// UI product
  Widget _buildProductItem(Map<String, dynamic> product) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          if (product['image'] != null && product['image'].toString().isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                product['image'],
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 60,
                  height: 60,
                  color: Colors.grey[300],
                  child: const Icon(Icons.broken_image),
                ),
              ),
            )
          else
            Container(
              width: 60,
              height: 60,
              color: Colors.grey[300],
              child: const Icon(Icons.image),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product['name'] ?? 'Produit',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                if (product['description'] != null)
                  Text(
                    product['description'],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                Text(
                  "${product['price'] ?? 0} DT",
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// status button
  Widget _statusBtn({
    required String label,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color : color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Toutes les commandes')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final orders = snapshot.data ?? [];

          if (orders.isEmpty) {
            return const Center(child: Text('Aucune commande trouvée'));
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(() => ordersFuture = getAllOrders());
              await ordersFuture;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final userId = order['userId'];
                final orderId = order['orderId'];
                final clientName = order['clientName'] ?? '';
                final status = order['status'] ?? 'En attente';
                final paymentMethod = order['paymentMethod'] ?? '';
                final email = order['email'] ?? 'email inconnu';
                final total = order['total'] ?? 0;

                final timestamp = order['timestamp'];
                String dateStr = "Date inconnue";
                if (timestamp is Timestamp) {
                  dateStr = DateFormat('dd/MM/yyyy – HH:mm')
                      .format(timestamp.toDate());
                }

                final products =
                    (order['products'] is List) ? List.from(order['products']) : [];

                final isUpdating =
                    _updating.contains("$userId/$orderId");

                final sLower = status.toString().toLowerCase();
                Color statusColor = Colors.orange;
                if (sLower.contains("cours")) statusColor = Colors.blue;
                if (sLower.contains("livr")) statusColor = Colors.green;

                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // TITLE with name
                       Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    // Commande + Nom
    Text(
      "Commande #$orderId – $clientName",
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    ),

    const SizedBox(height: 6),

    // Status badge
    Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: statusColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          status,
          style: TextStyle(
            color: statusColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  ],
),


                        const SizedBox(height: 8),
                        Text("Email : $email"),
                        Text("Méthode : $paymentMethod"),
                        Text("Date : $dateStr"),

                        const SizedBox(height: 10),
                        const Text("Produits :",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),

                        ...products.map((p) =>
                            _buildProductItem(Map<String, dynamic>.from(p))),

                        const Divider(),
                        Text("Total : $total DT",
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),

                        const SizedBox(height: 10),

                        // 3 status buttons
                        Row(
                          children: [
                            _statusBtn(
                              label: "En attente",
                              color: Colors.orange,
                              selected: sLower.contains("attente"),
                              onTap: isUpdating
                                  ? () {}
                                  : () => updateOrderStatus(
                                        userId: userId,
                                        orderId: orderId,
                                        currentStatus: "En attente",
                                      ),
                            ),
                           _statusBtn(
  label: "En cours",
  color: Colors.blue,
  selected: sLower == "en cours de livraison",
  onTap: isUpdating
      ? () {}
      : () => updateOrderStatus(
            userId: userId,
            orderId: orderId,
            currentStatus: "En cours de livraison",
          ),
),

_statusBtn(
  label: "Livré",
  color: Colors.green,
  selected: sLower == "livré",
  onTap: isUpdating
      ? () {}
      : () => updateOrderStatus(
            userId: userId,
            orderId: orderId,
            currentStatus: "Livré",
          ),
),

                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
