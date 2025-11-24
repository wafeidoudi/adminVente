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
  // set of updating order ids to show loader on the button
  final Set<String> _updating = {};

  @override
  void initState() {
    super.initState();
    ordersFuture = getAllOrders();
  }

  // Fetch all orders from users/{userId}/orders
  Future<List<Map<String, dynamic>>> getAllOrders() async {
    try {
      List<Map<String, dynamic>> allOrders = [];
      QuerySnapshot usersSnapshot =
          await FirebaseFirestore.instance.collection('users').get();

      for (var userDoc in usersSnapshot.docs) {
        String userId = userDoc.id;

        QuerySnapshot ordersSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('orders')
            .get();

        for (var orderDoc in ordersSnapshot.docs) {
          var data = orderDoc.data() as Map<String, dynamic>;
          // add metadata to be able to update later
          data['orderId'] = orderDoc.id;
          data['userId'] = userId;
          allOrders.add(data);
        }
      }

      // Optionally sort by timestamp (if many orders)
      allOrders.sort((a, b) {
        final ta = a['timestamp'];
        final tb = b['timestamp'];
        if (ta is Timestamp && tb is Timestamp) {
          return tb.compareTo(ta); // descending
        }
        return 0;
      });

      return allOrders;
    } catch (e, st) {
      debugPrint('getAllOrders error: $e\n$st');
      return [];
    }
  }

  // Cycle status: En attente -> En cours de livraison -> Livré
  String _nextStatus(String? current) {
    if (current == null) return 'En cours de livraison';
    final s = current.trim().toLowerCase();
    if (s == 'en attente' || s == 'en_attente' || s == 'pending') {
      return 'En cours de livraison';
    } else if (s == 'en cours de livraison' ||
        s == 'encoursdelivraison' ||
        s == 'in_progress' ||
        s == 'in progress') {
      return 'Livré';
    } else if (s == 'livré' || s == 'livre' || s == 'delivered') {
      return 'Livré'; // already final
    } else {
      // fallback: advance one step
      return 'En cours de livraison';
    }
  }

  Future<void> updateOrderStatus(
      {required String userId,
      required String orderId,
      String? currentStatus}) async {
    if (userId.isEmpty || orderId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('userId ou orderId manquant')),
      );
      return;
    }

    final newStatus = _nextStatus(currentStatus);

    final orderKey = '$userId/$orderId';
    setState(() => _updating.add(orderKey));

    try {
      final ref = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('orders')
          .doc(orderId);

      await ref.update({'status': newStatus});
      debugPrint('Order $orderId updated to $newStatus for user $userId');

      // refresh the list
      setState(() {
        ordersFuture = getAllOrders();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Statut changé -> $newStatus')),
      );
    } catch (e, st) {
      debugPrint('updateOrderStatus error: $e\n$st');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la mise à jour: $e')),
      );
    } finally {
      setState(() => _updating.remove(orderKey));
    }
  }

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
                Text(product['name'] ?? 'Produit', style: const TextStyle(fontWeight: FontWeight.bold)),
                if (product['description'] != null)
                  Text(product['description'], maxLines: 2, overflow: TextOverflow.ellipsis),
                Text("${product['price'] ?? 0} DT", style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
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
              setState(() {
                ordersFuture = getAllOrders();
              });
              await ordersFuture;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final userId = order['userId'] ?? '';
                final orderId = order['orderId'] ?? '';
                final email = order['email'] ?? 'email inconnu';
                final paymentMethod = order['paymentMethod'] ?? '';
                final status = order['status'] ?? 'En attente';
                final total = order['total'] ?? 0;
                final timestamp = order['timestamp'];
                String dateStr = 'Date inconnue';
                if (timestamp is Timestamp) {
                  dateStr = DateFormat('dd/MM/yyyy – HH:mm').format(timestamp.toDate());
                }

                final products = (order['products'] is List) ? List.from(order['products']) : [];

                final orderKey = '$userId/$orderId';
                final isUpdating = _updating.contains(orderKey);

                Color statusColor = Colors.orange;
                final sLower = status.toString().toLowerCase();
                if (sLower.contains('en cours') || sLower.contains('cours')) statusColor = Colors.blue;
                if (sLower.contains('livré') || sLower.contains('livre') || sLower.contains('deliv')) statusColor = Colors.green;

                return Card(
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text("Commande #$orderId", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                          child: Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.w600)),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Text("Email : $email"),
                      Text("Méthode : $paymentMethod"),
                      Text("Date : $dateStr"),
                      const SizedBox(height: 10),
                      const Text("Produits :", style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ...products.map((p) {
                        return _buildProductItem(Map<String, dynamic>.from(p));
                      }).toList(),
                      const Divider(),
                      Text("Total : $total DT", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        ElevatedButton.icon(
                          onPressed: isUpdating
                              ? null
                              : () {
                                  if (userId == '' || orderId == '') {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('userId/orderId manquant')));
                                    return;
                                  }
                                  updateOrderStatus(userId: userId, orderId: orderId, currentStatus: status);
                                },
                          icon: isUpdating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check),
                          label: Text(isUpdating ? 'Mise à jour...' : 'Changer statut'),
                        ),
                      ]),
                    ]),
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
