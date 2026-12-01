import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/chat_service.dart';
import 'chat_screen.dart';

class ChatRoomScreen extends StatefulWidget {
  final int vendorId;

  const ChatRoomScreen({
    super.key,
    required this.vendorId,
  });

  @override
  State<ChatRoomScreen> createState() =>
      _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final ChatService _chatService = ChatService();

  List<dynamic> rooms = [];

  bool loading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadRooms();
  }

  Future<void> loadRooms() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final data = await _chatService.getRooms();

      if (!mounted) return;

      setState(() {
        rooms = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = e.toString();
      });
    }
  }

  int getUnreadCount(dynamic room) {
    return int.tryParse(
          (room['unread_vendor'] ?? 0).toString(),
        ) ??
        0;
  }

  int getRoomId(dynamic room) {
    return int.tryParse(
          (room['id'] ?? room['room_id'] ?? 0).toString(),
        ) ??
        0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f7fb),

      appBar: AppBar(
        title: const Text(
          'My Chats',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadRooms,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: loadRooms,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 130),
          const Icon(
            Icons.cloud_off,
            size: 55,
            color: Colors.red,
          ),
          const SizedBox(height: 15),
          const Center(
            child: Text(
              'Unable to load chats',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              errorMessage!,
              textAlign: TextAlign.center,
            ),
          ),
          Center(
            child: ElevatedButton.icon(
              onPressed: loadRooms,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    if (rooms.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 150),
          Icon(
            Icons.chat_bubble_outline,
            size: 65,
            color: Colors.grey,
          ),
          SizedBox(height: 15),
          Center(
            child: Text(
              'No conversations yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(height: 6),
          Center(
            child: Text(
              'Start a conversation with a department.',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: rooms.length,
      itemBuilder: (context, index) {
        final room = rooms[index];

        final department =
            (room['department'] ?? 'Department').toString();

        final lastMessage =
            (room['last_message'] ?? 'No messages yet').toString();

        final unread = getUnreadCount(room);
        final roomId = getRoomId(room);

        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 8,
            ),

            leading: const CircleAvatar(
              backgroundColor: Color(0xffe8efff),
              child: Icon(
                Icons.support_agent,
                color: Color(0xff2563eb),
              ),
            ),

            title: Text(
              department,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            subtitle: Text(
              lastMessage,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            trailing: unread > 0
                ? CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.green,
                    child: Text(
                      unread.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                  )
                : const Icon(
                    Icons.chevron_right,
                    color: Colors.grey,
                  ),

            onTap: roomId <= 0
                ? null
                : () {
                    Get.to(
                      () => ChatScreen(
                        title: department,
                        roomId: roomId,
                        vendorId: widget.vendorId,
                      ),
                    )?.then((_) => loadRooms());
                  },
          ),
        );
      },
    );
  }
}
