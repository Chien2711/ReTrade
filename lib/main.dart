import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // 1. Import thư viện lõi Firebase
import 'firebase_options.dart'; // 2. Import file cấu hình bạn vừa tạo lúc nãy
import 'screens/auth/login_screen.dart'; 

// 3. Chuyển hàm main thành bất đồng bộ (async) để chờ Firebase nạp xong
void main() async {
  // Đảm bảo Flutter Engine đã sẵn sàng trước khi gọi code native (Firebase)
  WidgetsFlutterBinding.ensureInitialized();
  
  // Khởi động Firebase với cấu hình từ file firebase_options.dart
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const ReTradeApp());
}

class ReTradeApp extends StatelessWidget {
  const ReTradeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReTrade',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF009688),
          primary: const Color(0xFF009688),
          secondary: const Color(0xFFE0F2F1),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF009688),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const LoginScreen(), // Giữ nguyên màn hình đăng nhập
    );
  }
}