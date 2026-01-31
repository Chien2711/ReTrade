import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // Thư viện chọn ảnh
import 'package:cloudinary_public/cloudinary_public.dart'; // Thư viện up ảnh
import 'package:cloud_firestore/cloud_firestore.dart'; // Thư viện lưu database
import 'package:firebase_auth/firebase_auth.dart'; // Để lấy ID người đăng

class PostItemScreen extends StatefulWidget {
  const PostItemScreen({super.key});

  @override
  State<PostItemScreen> createState() => _PostItemScreenState();
}

class _PostItemScreenState extends State<PostItemScreen> {
  // --- CẤU HÌNH CLOUDINARY (Thay mã của bạn vào đây) ---
  final cloudinary = CloudinaryPublic(
    'dnnutdxly', // 1. Cloud Name (Của bạn)
    'retrade_preset', // 2. Upload Preset (Cái mã bạn vừa lấy ở Bước 1 - Thay vào đây!)
    cache: false,
  );

  final _formKey = GlobalKey<FormState>();
  
  // Controller nhập liệu
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descController = TextEditingController();

  File? _pickedImage; // Biến chứa ảnh đã chọn
  bool _isLoading = false;

  // 1. Hàm chọn ảnh từ thư viện
  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      
      if (image != null) {
        setState(() {
          _pickedImage = File(image.path);
        });
      }
    } catch (e) {
      print("Lỗi chọn ảnh: $e");
    }
  }

  // 2. Hàm đăng tin (Upload ảnh + Lưu Firebase)
  Future<void> _uploadPost() async {
    // Validate dữ liệu
    if (!_formKey.currentState!.validate()) return;
    if (_pickedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ảnh sản phẩm')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // BƯỚC A: Upload ảnh lên Cloudinary
      CloudinaryResponse response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(_pickedImage!.path, resourceType: CloudinaryResourceType.Image),
      );
      String imageUrl = response.secureUrl; // Lấy được link ảnh online

      // BƯỚC B: Lưu thông tin vào Firebase Firestore
      final user = FirebaseAuth.instance.currentUser; // Lấy user đang đăng nhập
      
      await FirebaseFirestore.instance.collection('products').add({
        'title': _titleController.text.trim(),
        'price': double.tryParse(_priceController.text) ?? 0,
        'description': _descController.text.trim(),
        'imageUrl': imageUrl, // Lưu link ảnh vừa lấy được
        'sellerId': user?.uid ?? 'unknown',
        'sellerEmail': user?.email ?? 'Anonymous',
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'active', // Trạng thái tin
      });

      // Thành công
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đăng tin thành công!'), backgroundColor: Colors.green),
        );
        // Reset form
        _titleController.clear();
        _priceController.clear();
        _descController.clear();
        setState(() {
          _pickedImage = null;
        });
      }

    } catch (e) {
      print("Lỗi: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Đăng tin bán")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Khu vực chọn ảnh
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _pickedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(_pickedImage!, fit: BoxFit.cover),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo, size: 50, color: Colors.grey),
                            Text("Bấm để chọn ảnh"),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 20),

              // Các ô nhập liệu
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: "Tên sản phẩm",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.shopping_bag_outlined),
                ),
                validator: (value) => value!.isEmpty ? "Cần nhập tên" : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Giá bán (VNĐ)",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                ),
                validator: (value) => value!.isEmpty ? "Cần nhập giá" : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Mô tả chi tiết",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 24),

              // Nút Đăng tin
              ElevatedButton(
                onPressed: _isLoading ? null : _uploadPost,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF009688),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("ĐĂNG TIN NGAY", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}