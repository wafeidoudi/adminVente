import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'edit_product_page.dart';

class ViewProductsPage extends StatelessWidget {
  const ViewProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Afficher les Produits"),
        backgroundColor: Colors.teal,
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('products').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Aucun produit trouvé."));
          }

          final products = snapshot.data!.docs;

          // Normaliser les catégories
          final categoriesMap = <String, String>{};
          for (var doc in products) {
            String rawCategory = (doc['category'] as String).trim().toLowerCase();
            if (!categoriesMap.containsKey(rawCategory)) {
              categoriesMap[rawCategory] =
                  "${rawCategory[0].toUpperCase()}${rawCategory.substring(1)}";
            }
          }

          final categories = categoriesMap.keys.toList();

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final categoryKey = categories[index];
              final categoryDisplay = categoriesMap[categoryKey]!;
              final catProducts = products
                  .where((p) =>
                      (p['category'] as String).trim().toLowerCase() ==
                      categoryKey)
                  .toList();

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: ExpansionTile(
                  title: Text(
                    categoryDisplay.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  children: catProducts.map((product) {
                    // 🔹 Gestion des images (liste ou string)
                    final dynamic imagesField = product['image'];
                    String firstImage = '';
                    if (imagesField is List && imagesField.isNotEmpty) {
                      firstImage = imagesField[0].toString();
                    } else if (imagesField is String && imagesField.isNotEmpty) {
                      firstImage = imagesField;
                    }

                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: firstImage.isNotEmpty
                            ? Image.network(
                                firstImage,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(Icons.broken_image,
                                      size: 40, color: Colors.grey);
                                },
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: Center(
                                        child: CircularProgressIndicator(strokeWidth: 2)),
                                  );
                                },
                              )
                            : const Icon(Icons.image_not_supported,
                                size: 40, color: Colors.grey),
                      ),
                      title: Text(product['name']),
                      subtitle: Text(
                          "Prix: ${product['price']} DT\nDescription: ${product['description']}"),
                      isThreeLine: true,
                      trailing: Wrap(
                        spacing: 8,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.orange),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      EditProductPage(docId: product.id),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('products')
                                  .doc(product.id)
                                  .delete();
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
