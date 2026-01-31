import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../product/product_detail_screen.dart'; // Import để bấm vào xem chi tiết

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  
  // Biến trạng thái
  bool _isSearching = false; // Đang tìm kiếm hay chưa?
  bool _isLoading = false;   // Đang tải dữ liệu không?
  List<DocumentSnapshot> _searchResults = []; // Danh sách kết quả tìm được

  // Dữ liệu giả lập (Giữ lại để hiển thị khi chưa tìm gì)
  final List<String> _recentSearches = ["iPhone 12 cũ", "Laptop Dell", "Xe máy Honda", "Bàn ghế văn phòng"];
  final List<String> _popularKeywords = ["iPhone 15", "MacBook Air", "SH 150i", "Tủ lạnh", "Máy giặt", "Giày Nike"];

  // Hàm format tiền
  String formatCurrency(double amount) {
    final format = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    return format.format(amount);
  }

  // --- HÀM TÌM KIẾM (LOGIC CHÍNH) ---
  void _handleSearch(String keyword) async {
    if (keyword.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _isSearching = true; // Chuyển sang chế độ hiển thị kết quả
    });

    try {
      // 1. Lấy toàn bộ sản phẩm về (Vì Firestore không hỗ trợ tìm kiếm 'chứa từ khóa' tốt như SQL)
      // Với quy mô nhỏ (< 1000 sản phẩm), cách này vẫn rất nhanh.
      final snapshot = await FirebaseFirestore.instance.collection('products').get();
      
      // 2. Lọc dữ liệu ngay trên máy điện thoại (Client-side filtering)
      // Cách này giúp tìm được chữ hoa/thường (VD: gõ "iphone" vẫn ra "iPhone")
      final results = snapshot.docs.where((doc) {
        final data = doc.data();
        final title = (data['title'] ?? '').toString().toLowerCase(); // Đổi tên sản phẩm về chữ thường
        final searchKey = keyword.toLowerCase(); // Đổi từ khóa về chữ thường

        return title.contains(searchKey); // Kiểm tra xem tên có chứa từ khóa không
      }).toList();

      setState(() {
        _searchResults = results;
        _isLoading = false;
      });

    } catch (e) {
      print("Lỗi tìm kiếm: $e");
      setState(() => _isLoading = false);
    }
  }

  // Hàm quay lại màn hình gợi ý ban đầu
  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _isSearching = false;
      _searchResults = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Container(
          height: 45,
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: _searchController,
            autofocus: false,
            // Sự kiện khi bấm nút Enter/Search trên bàn phím
            onSubmitted: (value) => _handleSearch(value),
            decoration: InputDecoration(
              hintText: "Tìm kiếm trên ReTrade...",
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: _searchController.text.isNotEmpty || _isSearching
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: _clearSearch,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        automaticallyImplyLeading: false,
      ),
      
      // --- PHẦN BODY THAY ĐỔI THEO TRẠNG THÁI ---
      body: _isSearching 
          ? _buildSearchResults() // Nếu đang tìm -> Hiện kết quả
          : _buildSuggestions(),  // Nếu chưa tìm -> Hiện gợi ý cũ
    );
  }

  // Widget 1: Hiển thị kết quả tìm kiếm (Dữ liệu thật từ Firebase)
  Widget _buildSearchResults() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              "Không tìm thấy món nào với từ khóa \"${_searchController.text}\"",
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final productData = _searchResults[index].data() as Map<String, dynamic>;
        
        return GestureDetector(
          onTap: () {
            // Chuyển sang màn hình chi tiết sản phẩm
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProductDetailScreen(product: productData),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
              boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 5)],
            ),
            child: Row(
              children: [
                // Ảnh nhỏ
                ClipRRect(
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
                  child: Image.network(
                    productData['imageUrl'] ?? '',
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
                        productData['title'] ?? 'Không tên',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatCurrency((productData['price'] ?? 0).toDouble()),
                        style: const TextStyle(color: Color(0xFF009688), fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                const SizedBox(width: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  // Widget 2: Hiển thị gợi ý (Code cũ của bạn, mình tách ra cho gọn)
  Widget _buildSuggestions() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Lịch sử tìm kiếm
          if (_recentSearches.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Tìm kiếm gần đây", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                TextButton(
                  onPressed: () => setState(() => _recentSearches.clear()),
                  child: const Text("Xóa tất cả", style: TextStyle(color: Colors.grey)),
                )
              ],
            ),
            Wrap(
              spacing: 8,
              children: _recentSearches.map((keyword) => ActionChip(
                label: Text(keyword),
                backgroundColor: Colors.grey[100],
                side: BorderSide.none,
                onPressed: () {
                  _searchController.text = keyword;
                  _handleSearch(keyword); // Bấm vào là tìm luôn
                },
              )).toList(),
            ),
            const SizedBox(height: 24),
          ],

          // Từ khóa phổ biến
          const Text("Từ khóa phổ biến", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _popularKeywords.length,
            itemBuilder: (context, index) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: index < 3 ? const Color(0xFFE0F2F1) : Colors.grey[100],
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    "${index + 1}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: index < 3 ? const Color(0xFF009688) : Colors.grey,
                    ),
                  ),
                ),
                title: Text(_popularKeywords[index]),
                onTap: () {
                  _searchController.text = _popularKeywords[index];
                  _handleSearch(_popularKeywords[index]); // Bấm vào là tìm luôn
                },
              );
            },
          ),
        ],
      ),
    );
  }
}