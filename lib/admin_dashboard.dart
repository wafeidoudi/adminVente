import 'package:flutter/material.dart';
import 'add_product_page.dart';
import 'edit_product_page.dart';
import 'delete_product_page.dart';
import 'view_products_page.dart';
import 'add_category_page.dart';
import 'orders_page.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        centerTitle: true,
        backgroundColor: Colors.white,
      ),

      // ⭐⭐ Boutons petits et centrés ⭐⭐
      body: Center(
        child: Wrap(
          spacing: 20,          // espace horizontal
          runSpacing: 20,       // espace vertical
          alignment: WrapAlignment.center,
          children: [
            _buildDashboardButton(
              context,
              title: "Ajouter\nProduit",
              color: Colors.pink,
              icon: Icons.add,
              page: const AddProductPage(),
            ),
            _buildDashboardButton(
              context,
              title: "Modifier\nProduit",
              color: Colors.pink,
              icon: Icons.edit,
              page: const ViewProductsPage(),
            ),
            _buildDashboardButton(
              context,
              title: "Supprimer\nProduit",
              color: Colors.pink,
              icon: Icons.delete,
              page: const DeleteProductPage(),
            ),
            _buildDashboardButton(
              context,
              title: "Ajouter\nCatégorie",
              color: Colors.pink,
              icon: Icons.category,
              page: const AddCategoryPage(),
            ),
            _buildDashboardButton(
              context,
              title: "Gérer\nCommandes",
              color: Colors.pink,
              icon: Icons.receipt_long,
              page: const OrdersPage(),
            ),
          ],
        ),
      ),
    );
  }

  // ⭐⭐ Modèle du bouton — petit et carré ⭐⭐
  Widget _buildDashboardButton(
    BuildContext context, {
    required String title,
    required Color color,
    required IconData icon,
    required Widget page,
  }) {
    return SizedBox(
      width: 140,      // largeur du bouton
      height: 140,     // hauteur du bouton
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          padding: const EdgeInsets.all(10),
          elevation: 3,
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          );
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 30, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
