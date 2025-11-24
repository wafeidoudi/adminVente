import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProductPage extends StatefulWidget {
  final String docId;

  const EditProductPage({super.key, required this.docId});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  // 🔹 Controllers pour tous les champs
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _tempImage = TextEditingController(); // URL temporaire
  List<String> _images = []; // Liste des images

  // 🔹 Charger le produit depuis Firestore
  Future<void> _loadProductData() async {
    DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection('products')
        .doc(widget.docId)
        .get();

    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      _nameController.text = data['name'] ?? '';
      _priceController.text = data['price']?.toString() ?? '';
      _descriptionController.text = data['description'] ?? '';
      _categoryController.text = data['category'] ?? '';

      if (data['image'] is List) {
        _images = List<String>.from(data['image']);
      }

      setState(() {});
    }
  }

  // 🔹 Mettre à jour le produit
  Future<void> _updateProduct() async {
    await FirebaseFirestore.instance.collection('products').doc(widget.docId).update({
      'name': _nameController.text,
      'price': double.tryParse(_priceController.text) ?? 0,
      'description': _descriptionController.text,
      'category': _categoryController.text,
      'image': _images,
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
      appBar: AppBar(title: const Text("Modifier le produit"), backgroundColor: Colors.pink),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Nom du produit
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Nom du produit"),
            ),
            const SizedBox(height: 10),

            // Prix
            TextField(
              controller: _priceController,
              decoration: const InputDecoration(labelText: "Prix"),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),

            // Description
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: "Description"),
              maxLines: 3,
            ),
            const SizedBox(height: 10),

            // Catégorie
            TextField(
              controller: _categoryController,
              decoration: const InputDecoration(labelText: "Catégorie"),
            ),
            const SizedBox(height: 20),

            // 🔹 Gestion des images
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tempImage,
                    decoration: const InputDecoration(
                      labelText: "URL de l'image",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () {
                    final url = _tempImage.text.trim();
                    if (url.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Entrez une URL')),
                      );
                      return;
                    }
                    if (!url.startsWith('http') && !url.startsWith('https')) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Entrez une URL valide')),
                      );
                      return;
                    }
                    if (_images.contains(url)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Cette image est déjà ajoutée')),
                      );
                      return;
                    }

                    setState(() {
                      _images.add(url);
                      _tempImage.clear();
                    });
                  },
                  child: const Text("+ Ajouter"),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Liste des images ajoutées
            Column(
              children: _images.isEmpty
                  ? [const Text('Aucune image ajoutée')]
                  : _images
                      .map((url) => Card(
                            child: ListTile(
                              leading: Image.network(
                                url,
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.broken_image, color: Colors.red),
                              ),
                              title: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => setState(() => _images.remove(url)),
                              ),
                            ),
                          ))
                      .toList(),
            ),
            const SizedBox(height: 20),

            // Bouton Modifier
            ElevatedButton(
              onPressed: _updateProduct,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
              child: const Text("Modifier"),
            ),
          ],
        ),
      ),
    );
  }
}
