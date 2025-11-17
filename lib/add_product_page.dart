import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedCategory;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _price = TextEditingController();

  // Liste d'URLs d'images
  List<String> _images = [];
  final TextEditingController _tempImage = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _tempImage.dispose();
    super.dispose();
  }

  Future<void> _addProduct() async {
    if (_formKey.currentState!.validate()) {
      if (_images.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ajoutez au moins une image")),
        );
        return;
      }

      try {
        await FirebaseFirestore.instance.collection('products').add({
          'category': _selectedCategory,
          'name': _name.text.trim(),
          'description': _description.text.trim(),
          'price': double.parse(_price.text),
          'image': _images, // champ "image" contient une liste d'URLs
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produit ajouté avec succès')),
        );

        setState(() {
          _selectedCategory = null;
          _name.clear();
          _description.clear();
          _price.clear();
          _images.clear();
        });
      } catch (e) {
        debugPrint('Erreur Firestore addProduct: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ajouter un Produit"),
        backgroundColor: Colors.pink,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // --- Catégories dynamiques : StreamBuilder sur collection 'categories' ---
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('categories').snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    debugPrint('Erreur categories snapshot: ${snap.error}');
                    return const Text('Erreur lors du chargement des catégories');
                  }
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: LinearProgressIndicator(),
                    );
                  }

                  final docs = snap.data?.docs ?? [];

                  final categories = docs.map((d) => d.id).toList();

                  if (categories.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('Aucune catégorie trouvée.'),
                    );
                  }

                  return DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: "Catégorie",
                      border: OutlineInputBorder(),
                    ),
                    items: categories
                        .map((cat) => DropdownMenuItem(
                              value: cat,
                              child: Text(cat),
                            ))
                        .toList(),
                    onChanged: (value) => setState(() => _selectedCategory = value),
                    validator: (value) =>
                        value == null ? "Veuillez choisir une catégorie" : null,
                  );
                },
              ),

              const SizedBox(height: 15),
              _buildTextField(_name, "Nom du produit"),
              _buildTextField(_description, "Description"),
              _buildTextField(_price, "Prix", isNumber: true),

              const SizedBox(height: 20),
              const Text(
                "Images du produit",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 10),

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

              ElevatedButton(
                onPressed: _addProduct,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
                child: const Text("Ajouter"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController c, String label,
      {bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: TextFormField(
        controller: c,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (val) {
          if (val == null || val.isEmpty) {
            return "Champ obligatoire";
          }

          if (isNumber) {
            final n = double.tryParse(val);
            if (n == null || n <= 0) {
              return "Entrez un nombre valide";
            }
          }

          return null;
        },
      ),
    );
  }
}
