import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../product/product_detail_screen.dart'; // Import để bấm vào xem chi tiết

class SavedProductsScreen extends StatelessWidget {
  const SavedProductsScreen({super.key});

  String formatCurrency(double amount) {
    final format = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    return format.format(amount);
  }

  // Hàm bỏ tim (Xóa khỏi danh sách lưu) ngay tại màn hình này
  Future<void> _removeFavorite(BuildContext context, String productId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
      'favorites': FieldValue.arrayRemove([productId])
    });
    
    // Không cần setState vì StreamBuilder sẽ tự cập nhật giao diện
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Đã bỏ lưu tin")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("Vui lòng đăng nhập")));
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Tin đã lưu", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      // Stream 1: Lắng nghe danh sách yêu thích của User
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) return const Center(child: CircularProgressIndicator());

          // Lấy mảng favorites
          List<dynamic> favoriteIds = userSnapshot.data!.data().toString().contains('favorites') 
              ? userSnapshot.data!.get('favorites') 
              : [];

          if (favoriteIds.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text("Bạn chưa lưu tin nào cả.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          // Stream 2: Lấy danh sách sản phẩm để hiển thị chi tiết
          // (Cách tối ưu cho app nhỏ: Lấy hết products rồi lọc client-side cho đơn giản, tránh lỗi Index phức tạp)
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('products').snapshots(),
            builder: (context, productSnapshot) {
              if (!productSnapshot.hasData) return const Center(child: CircularProgressIndicator());

              // Lọc ra các sản phẩm có ID nằm trong danh sách favoriteIds
              final savedProducts = productSnapshot.data!.docs.where((doc) {
                return favoriteIds.contains(doc.id);
              }).toList();

              if (savedProducts.isEmpty) {
                return const Center(child: Text("Các sản phẩm đã lưu có thể đã bị xóa."));
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: savedProducts.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final doc = savedProducts[index];
                  final product = doc.data() as Map<String, dynamic>;
                  product['id'] = doc.id; // Gán ID để truyền sang Detail

                  return InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductDetailScreen(product: product),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4)],
                      ),
                      child: Row(
                        children: [
                          // Ảnh sản phẩm
                          ClipRRect(
                            borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
                            child: Image.network(
                              product['imageUrl'] ?? '',
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => Container(width: 100, height: 100, color: Colors.grey[200]),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Thông tin
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product['title'] ?? 'Không tên',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatCurrency((product['price'] ?? 0).toDouble()),
                                  style: const TextStyle(color: Color(0xFF009688), fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          // Nút bỏ tim
                          IconButton(
                            icon: const Icon(Icons.favorite, color: Colors.red),
                            onPressed: () => _removeFavorite(context, doc.id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}