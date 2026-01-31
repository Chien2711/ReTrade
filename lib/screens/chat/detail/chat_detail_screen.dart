import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class ChatDetailScreen extends StatefulWidget {
  final String otherUserId; // ID người mình đang chat cùng
  final String otherUserEmail; // Tên/Email người đó
  final String itemName; // Tên món đồ đang hỏi (nếu có)

  const ChatDetailScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserEmail,
    this.itemName = "",
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  late String chatId;

  @override
  void initState() {
    super.initState();
    // Tạo ID phòng chat bằng cách ghép 2 ID lại (sắp xếp A-Z để luôn giống nhau dù ai bắt đầu trước)
    List<String> ids = [currentUserId, widget.otherUserId];
    ids.sort(); // Sắp xếp để userA_userB luôn giống userB_userA
    chatId = ids.join("_");
  }

  // Hàm gửi tin nhắn
  void _sendMessage() async {
    String content = _messageController.text.trim();
    if (content.isEmpty) return;

    _messageController.clear(); // Xóa ô nhập ngay cho mượt

    // 1. Lưu tin nhắn vào sub-collection 'messages'
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add({
      'senderId': currentUserId,
      'content': content,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // 2. Cập nhật tin nhắn cuối cùng bên ngoài (để hiện ở danh sách chat bên ngoài)
    await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
      'users': [currentUserId, widget.otherUserId], // Danh sách người tham gia
      'lastMessage': content,
      'lastTime': FieldValue.serverTimestamp(),
      'emails': { // Lưu thêm email để dễ hiển thị
         currentUserId: FirebaseAuth.instance.currentUser!.email,
         widget.otherUserId: widget.otherUserEmail,
      }
    }, SetOptions(merge: true));
  }

  // Hàm format giờ
  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return "...";
    DateTime date = timestamp.toDate();
    return DateFormat('HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.otherUserEmail, style: const TextStyle(fontSize: 16)),
            if (widget.itemName.isNotEmpty)
              Text("Đang hỏi: ${widget.itemName}", style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        backgroundColor: const Color(0xFF009688),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // 1. Khu vực hiển thị tin nhắn (StreamBuilder)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(chatId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true) // Mới nhất nằm dưới (nhưng ListView reverse)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("Hãy bắt đầu cuộc trò chuyện!"));
                }

                var messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true, // Cuộn từ dưới lên (giống Zalo/Messenger)
                  padding: const EdgeInsets.all(10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    var msg = messages[index];
                    bool isMe = msg['senderId'] == currentUserId;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                        decoration: BoxDecoration(
                          color: isMe ? const Color(0xFF009688) : Colors.grey[200],
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(12),
                            topRight: const Radius.circular(12),
                            bottomLeft: isMe ? const Radius.circular(12) : Radius.circular(0),
                            bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(12),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg['content'],
                              style: TextStyle(
                                color: isMe ? Colors.white : Colors.black,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              msg['timestamp'] != null ? _formatTime(msg['timestamp']) : "...",
                              style: TextStyle(
                                color: isMe ? Colors.white70 : Colors.black54,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // 2. Khu vực nhập tin nhắn
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 4, offset: const Offset(0, -2))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: "Nhập tin nhắn...",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      filled: true,
                      fillColor: Colors.grey[100],
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: const Color(0xFF009688),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}