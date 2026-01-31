import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Thư viện Firestore
import 'package:firebase_auth/firebase_auth.dart';     // Thư viện Auth
import 'package:re_trade/screens/chat/detail/chat_detail_screen.dart'; // Import màn hình chat

class ProductDetailScreen extends StatefulWidget {
  // Nhận dữ liệu sản phẩm từ màn hình Home
  final Map<String, dynamic> product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final user = FirebaseAuth.instance.currentUser;
  bool isLiked = false; // Trạng thái: Đã thích hay chưa

  @override
  void initState() {
    super.initState();
    _checkFavoriteStatus();
  }

  // 1. Kiểm tra xem user đã like món này chưa khi mở màn hình
  void _checkFavoriteStatus() async {
    if (user == null) return;
    
    // Lấy ID sản phẩm. Nếu không có ID thì không check được.
    final productId = widget.product['id']; 
    if (productId == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user!.uid).get();
      if (userDoc.exists) {
        // Lấy mảng favorites từ Firebase
        List<dynamic> favorites = userDoc.data()?['favorites'] ?? [];
        if (favorites.contains(productId)) {
          setState(() {
            isLiked = true; // Nếu có ID trong danh sách thì tô đỏ tim
          });
        }
      }
    } catch (e) {
      print("Lỗi check favorite: $e");
    }
  }

  // 2. Xử lý khi bấm nút Tim
  void _toggleFavorite() async {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để lưu tin")));
      return;
    }

    final productId = widget.product['id'];
    if (productId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi: Không tìm thấy ID sản phẩm (Hãy sửa HomeScreen)")));
      return;
    }

    final userRef = FirebaseFirestore.instance.collection('users').doc(user!.uid);

    setState(() {
      isLiked = !isLiked; // Đổi màu tim ngay lập tức cho mượt (Optimistic UI)
    });

    try {
      if (isLiked) {
        // Nếu vừa bấm Thích -> Thêm ID vào mảng favorites
        await userRef.set({
          'favorites': FieldValue.arrayUnion([productId])
        }, SetOptions(merge: true));
        
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã lưu tin thành công!")));
      } else {
        // Nếu vừa bấm Bỏ thích -> Xóa ID khỏi mảng
        await userRef.update({
          'favorites': FieldValue.arrayRemove([productId])
        });
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã bỏ lưu tin")));
      }
    } catch (e) {
      // Nếu lỗi thì quay lại trạng thái cũ
      setState(() => isLiked = !isLiked);
      print("Lỗi lưu tin: $e");
    }
  }

  String formatCurrency(double amount) {
    final format = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    return format.format(amount);
  }

  String formatTime(dynamic timestamp) {
    if (timestamp == null) return "Vừa xong";
    if (timestamp.toString().contains("Timestamp")) {
      DateTime date = timestamp.toDate();
      return DateFormat('dd/MM/yyyy HH:mm').format(date);
    }
    return "Vừa xong";
  }

  @override
  Widget build(BuildContext context) {
    // Lấy dữ liệu (như code cũ của bạn)
    final String imageUrl = widget.product['imageUrl'] ?? 'https://via.placeholder.com/300';
    final String title = widget.product['title'] ?? 'Sản phẩm không tên';
    final double price = (widget.product['price'] ?? 0).toDouble();
    final String description = widget.product['description'] ?? 'Không có mô tả chi tiết.';
    final String sellerEmail = widget.product['sellerEmail'] ?? 'Người bán ẩn danh';
    final dynamic createdAt = widget.product['createdAt'];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ảnh to
                SizedBox(
                  height: 300,
                  width: double.infinity,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => 
                        Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 50)),
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // --- PHẦN GIÁ VÀ NÚT TIM (Thay đổi ở đây) ---
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            formatCurrency(price),
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF009688)),
                          ),
                          // Nút Tim
                          IconButton(
                            onPressed: _toggleFavorite,
                            icon: Icon(
                              isLiked ? Icons.favorite : Icons.favorite_border,
                              color: isLiked ? Colors.red : Colors.grey,
                              size: 32,
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 8),
                      Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.access_time, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text("Đăng lúc: ${formatTime(createdAt)}", style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Thẻ thông tin người bán (Giữ nguyên)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24, 
                              backgroundColor: Colors.orange, 
                              child: Text(sellerEmail.isNotEmpty ? sellerEmail[0].toUpperCase() : "U"),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(sellerEmail, style: const TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                                  const Text("Thành viên ReTrade", style: TextStyle(fontSize: 12, color: Colors.grey)),
                                ],
                              ),
                            ),
                            // Đánh giá sao giả lập
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2F1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.star, size: 16, color: Colors.amber),
                                  Text("5.0", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF009688))),
                                ],
                              ),
                            )
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Mô tả
                      const Text("Mô tả chi tiết", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(description, style: TextStyle(color: Colors.grey[800], height: 1.5, fontSize: 15)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Nút Back
          Positioned(
            top: 50, left: 20,
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
            ),
          ),
        ],
      ),

      // Thanh nút bấm đáy (Giữ nguyên logic chat cũ của bạn)
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))],
        ),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFF009688)), borderRadius: BorderRadius.circular(12)),
              child: IconButton(
                icon: const Icon(Icons.phone, color: Color(0xFF009688)),
                onPressed: () {
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Chức năng gọi điện đang phát triển")));
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  final currentUser = FirebaseAuth.instance.currentUser;
                  if (widget.product['sellerId'] == currentUser?.uid) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đây là sản phẩm của bạn mà!")));
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatDetailScreen(
                        otherUserId: widget.product['sellerId'],
                        otherUserEmail: widget.product['sellerEmail'] ?? "Người bán",
                        itemName: title,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF009688),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text("Chat với người bán", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}