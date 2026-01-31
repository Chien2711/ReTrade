import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main_screen.dart'; // Import màn hình chính để chuyển trang khi đăng nhập xong

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // 1. Biến để kiểm soát đang ở chế độ Đăng nhập hay Đăng ký
  bool _isLogin = true; 
  bool _isLoading = false; // Để hiện vòng quay loading khi đang xử lý

  // 2. Controller để lấy dữ liệu từ ô nhập
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController(); // Thêm cái này cho lúc Đăng ký

  // --- HÀM XỬ LÝ CHÍNH (LOGIC FIREBASE) ---
  Future<void> _submitAuthForm() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError("Vui lòng nhập đầy đủ Email và Mật khẩu");
      return;
    }

    if (!_isLogin && name.isEmpty) {
      _showError("Vui lòng nhập Họ tên để đăng ký");
      return;
    }

    setState(() {
      _isLoading = true; // Bắt đầu quay vòng tròn
    });

    try {
      UserCredential userCredential;

      if (_isLogin) {
        // --- LOGIC ĐĂNG NHẬP ---
        userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        // --- LOGIC ĐĂNG KÝ ---
        // 1. Tạo tài khoản Authentication
        userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        // 2. Lưu thông tin phụ vào Firestore (Tạo bảng users)
        // Dùng uid làm ID của document để dễ tìm
        await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
          'email': email,
          'fullName': name,
          'role': 'user',
          'createdAt': FieldValue.serverTimestamp(), // Lấy giờ server
          'isActive': true,
        });
      }

      // Thành công -> Chuyển sang màn hình chính
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const MainScreen()),
        );
      }

    } on FirebaseAuthException catch (e) {
      // Xử lý lỗi từ Firebase (VD: sai pass, email đã tồn tại)
      String message = "Đã có lỗi xảy ra.";
      if (e.code == 'user-not-found') message = "Không tìm thấy tài khoản này.";
      else if (e.code == 'wrong-password') message = "Sai mật khẩu.";
      else if (e.code == 'email-already-in-use') message = "Email này đã được đăng ký rồi.";
      else if (e.code == 'weak-password') message = "Mật khẩu quá yếu (cần > 6 ký tự).";
      
      _showError(message);
    } catch (e) {
      _showError("Lỗi hệ thống: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false; // Tắt vòng quay
        });
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo hoặc Icon
                const Icon(Icons.shopping_bag, size: 80, color: Color(0xFF009688)),
                const SizedBox(height: 16),
                const Text(
                  "ReTrade",
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF009688)),
                ),
                Text(
                  _isLogin ? "Đăng nhập để tiếp tục" : "Tạo tài khoản mới",
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 40),

                // Form nhập liệu
                if (!_isLogin) ...[
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: "Họ và tên",
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: "Email",
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: "Mật khẩu",
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),

                const SizedBox(height: 24),

                // Nút bấm chính
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitAuthForm, // Nếu đang load thì khóa nút
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF009688),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            _isLogin ? "ĐĂNG NHẬP" : "ĐĂNG KÝ",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),

                const SizedBox(height: 16),

                // Nút chuyển đổi Đăng nhập <-> Đăng ký
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isLogin = !_isLogin; // Đảo ngược trạng thái
                    });
                  },
                  child: Text.rich(
                    TextSpan(
                      text: _isLogin ? "Chưa có tài khoản? " : "Đã có tài khoản? ",
                      style: const TextStyle(color: Colors.grey),
                      children: [
                        TextSpan(
                          text: _isLogin ? "Đăng ký ngay" : "Đăng nhập",
                          style: const TextStyle(color: Color(0xFF009688), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}