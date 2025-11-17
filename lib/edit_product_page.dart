import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProductPage extends StatefulWidget {
  final String docId; // 🔹 ajouter cette ligne

  const EditProductPage({super.key, required this.docId}); // 🔹 ajouter le paramètre ici

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  // 🔹 fonction pour charger le produit depuis Firebase
  Future<void> _loadProductData() async {
    DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection('products')
        .doc(widget.docId)
        .get();

    if (doc.exists) {
      _nameController.text = doc['name'];
      _priceController.text = doc['price'].toString();
    }
  }

  // 🔹 fonction pour modifier le produit
  Future<void> _updateProduct() async {
    await FirebaseFirestore.instance.collection('products').doc(widget.docId).update({
      'name': _nameController.text,
      'price': double.tryParse(_priceController.text) ?? 0,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Produit modifié avec succès !')),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadProductData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Modifier le produit")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Nom du produit"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _priceController,
              decoration: const InputDecoration(labelText: "Prix"),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _updateProduct,
              child: const Text("Modifier"),
            ),
          ],
        ),
      ),
    );
  }
}
