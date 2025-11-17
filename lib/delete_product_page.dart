import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DeleteProductPage extends StatefulWidget {
  const DeleteProductPage({super.key});

  @override
  State<DeleteProductPage> createState() => _DeleteProductPageState();
}

class _DeleteProductPageState extends State<DeleteProductPage> {
  final TextEditingController _name = TextEditingController();

  Future<void> _deleteProduct() async {
    if (_name.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez entrer le nom du produit')));
      return;
    }

    final query = await FirebaseFirestore.instance
        .collection('products')
        .where('name', isEqualTo: _name.text)
        .get();

    if (query.docs.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Produit non trouvé')));
      return;
    }

    await FirebaseFirestore.instance
        .collection('products')
        .doc(query.docs.first.id)
        .delete();

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Produit supprimé avec succès')));
    _name.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: const Text("Supprimer un Produit"), backgroundColor: Colors.red),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: "Nom du produit à supprimer",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _deleteProduct,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Supprimer"),
            ),
          ],
        ),
      ),
    );
  }
}
