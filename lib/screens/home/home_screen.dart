import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../product/product_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String formatCurrency(double amount) {
    final format = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    return format.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // --- TÍCH HỢP THANH TÌM KIẾM VÀO APPBAR ---
        title: Container(
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            decoration: const InputDecoration(
              hintText: "Tìm sản phẩm...",
              prefixIcon: Icon(Icons.search, color: Colors.grey),
              contentPadding: EdgeInsets.symmetric(vertical: 10),
              border: InputBorder.none,
            ),
            onSubmitted: (value) {
              // Xử lý khi nhấn Enter tìm kiếm (sẽ làm sau)
              print("Tìm kiếm: $value");
            },
          ),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          // 1. Banner
          Container(
            width: double.infinity,
            height: 150,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange[100],
              borderRadius: BorderRadius.circular(16),
              image: const DecorationImage(
                image: AssetImage("assets/images/banner_home.png"),
                fit: BoxFit.cover,
              ),
            ),
            child: const Center(
              child: Text(
                "",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white, shadows: [
                  Shadow(blurRadius: 10, color: Colors.black, offset: Offset(2, 2))
                ]),
              ),
            ),
          ),

          // 2. Tiêu đề
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text("Tin đăng mới nhất", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),

          // 3. Lưới sản phẩm (StreamBuilder)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Lỗi: ${snapshot.error}"));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("Chưa có tin đăng nào."));
                }

                final products = snapshot.data!.docs;

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    // Lấy toàn bộ dữ liệu của 1 sản phẩm
                    final doc = products[index];
                    final productData = products[index].data() as Map<String, dynamic>;
                    productData['id'] = doc.id;

                    String imageUrl = productData['imageUrl'] ?? 'https://via.placeholder.com/150';
                    String title = productData['title'] ?? 'Không tên';
                    double price = (productData['price'] ?? 0).toDouble();

                    // GỌI HÀM XÂY DỰNG ITEM VÀ TRUYỀN HẾT DỮ LIỆU VÀO ĐỂ BẮT SỰ KIỆN CLICK
                    return _buildProductItem(context, productData, imageUrl, title, price);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Widget con hiển thị từng ô sản phẩm (Có thêm context và productData để chuyển trang)
  Widget _buildProductItem(BuildContext context, Map<String, dynamic> productData, String imageUrl, String title, double price) {
    return GestureDetector(
      // --- SỰ KIỆN: BẤM VÀO SẢN PHẨM ---
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(product: productData), // Truyền dữ liệu sang
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5, offset: const Offset(0, 2)),
          ],
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 50, color: Colors.grey),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatCurrency(price),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF009688)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}