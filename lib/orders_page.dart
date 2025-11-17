import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; // Pour formater la date

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  Future<void> _confirmOrder(String orderId) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({'status': 'En cours de livraison'});
    } catch (e) {
      debugPrint('Erreur confirmation commande: $e');
    }
  }

  void _printInvoice(Map<String, dynamic> orderData) {
    // Ici tu peux générer un PDF ou envoyer à l’imprimante
    // Pour l’instant on affiche juste un print dans la console
    debugPrint('Facture: $orderData');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Commandes'),
        backgroundColor: Colors.green,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('orders').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Erreur lors du chargement des commandes'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return const Center(child: Text('Aucune commande'));
          }

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final doc = orders[index];
              final data = doc.data() as Map<String, dynamic>;

              final date = data['date'] != null
                  ? DateFormat('dd/MM/yyyy – HH:mm').format(data['date'].toDate())
                  : 'Date inconnue';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  title: Text('Commande #${doc.id} - ${data['status'] ?? 'En attente'}'),
                  subtitle: Text('Client: ${data['clientName'] ?? 'Inconnu'}\nDate: $date'),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.print, color: Colors.blue),
                        onPressed: () => _printInvoice(data),
                        tooltip: 'Imprimer facture',
                      ),
                      IconButton(
                        icon: const Icon(Icons.check_circle, color: Colors.green),
                        onPressed: () => _confirmOrder(doc.id),
                        tooltip: 'Confirmer livraison',
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
