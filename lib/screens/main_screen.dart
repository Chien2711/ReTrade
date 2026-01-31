import 'package:flutter/material.dart';
import 'home/home_screen.dart';
import 'post_item/post_item_screen.dart';
import 'profile/profile_screen.dart';
import 'chat/chat_screen.dart';
import 'search/search_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // Danh sách các màn hình
  static final List<Widget> _pages = <Widget>[
    const HomeScreen(),
    const SearchScreen(),
    const PostItemScreen(),
    const ChatScreen(),
    const ProfileScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // --- THAY ĐỔI QUAN TRỌNG: Dùng IndexedStack để giữ trạng thái ---
      // (Ví dụ: Đang lướt Home dở, sang Profile quay lại vẫn ở chỗ cũ)
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onItemTapped,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE0F2F1),
          destinations: const <Widget>[
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: Color(0xFF009688)),
              label: 'Trang chủ',
            ),
            NavigationDestination(
              icon: Icon(Icons.search_outlined),
              selectedIcon: Icon(Icons.search, color: Color(0xFF009688)),
              label: 'Tìm kiếm',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_circle_outline, size: 30),
              selectedIcon: Icon(Icons.add_circle, color: Color(0xFF009688), size: 30),
              label: 'Đăng tin',
            ),
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline),
              selectedIcon: Icon(Icons.chat_bubble, color: Color(0xFF009688)),
              label: 'Tin nhắn',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: Color(0xFF009688)),
              label: 'Cá nhân',
            ),
          ],
        ),
      ),
    );
  }
}