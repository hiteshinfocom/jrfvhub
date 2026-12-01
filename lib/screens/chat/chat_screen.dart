import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  final String title;
  final int roomId;
  final int vendorId;

  const ChatScreen({
    super.key,
    required this.title,
    required this.roomId,
    required this.vendorId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();

  final TextEditingController _controller =
      TextEditingController();

  final ScrollController _scrollController =
      ScrollController();

  final List<Map<String, dynamic>> messages = [];

  Timer? _pollTimer;

  bool loading = true;
  bool sending = false;
  bool loadingMessages = false;

  String? errorMessage;
  int lastMessageId = 0;

  @override
  void initState() {
    super.initState();

    loadMessages(initial: true);

    // Check for new messages every 4 seconds.
    _pollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) {
        loadMessages();
      },
    );
  }

  // =====================================================
  // LOAD MESSAGES
  // =====================================================

  Future<void> loadMessages({
    bool initial = false,
  }) async {
    if (!mounted || loadingMessages) return;

    loadingMessages = true;

    final wasNearBottom = !_scrollController.hasClients ||
        (_scrollController.position.maxScrollExtent -
                _scrollController.position.pixels <
            120);

    try {
      final result = await _chatService.getMessages(
        widget.roomId,
        afterId: initial ? 0 : lastMessageId,
      );

      if (!mounted) return;

      final newMessages = result.map((item) {
        final data = Map<String, dynamic>.from(item);

        return {
          'id': int.tryParse(
                (data['id'] ?? 0).toString(),
              ) ??
              0,
          'message': data['message']?.toString() ?? '',
          'sender_type': data['sender_type']?.toString() ?? '',
          'sender_name': data['sender_name']?.toString() ?? '',
          'sender_id': data['sender_id'],
          'created_at': data['created_at']?.toString() ?? '',
          'message_type': data['message_type']?.toString() ?? 'text',
          'attachment': data['attachment'],
        };
      }).toList();

      if (initial) {
        messages.clear();
        lastMessageId = 0;
      }

      for (final message in newMessages) {
        final id = message['id'] as int;

        if (id > lastMessageId) {
          messages.add(message);
          lastMessageId = id;
        }
      }

      setState(() {
        loading = false;
        errorMessage = null;
      });

      await _chatService.markRead(widget.roomId);

      if (initial || wasNearBottom) {
        scrollToBottom();
      }
    } catch (e) {
      if (!mounted) return;

      if (initial || messages.isEmpty) {
        setState(() {
          loading = false;
          errorMessage = e.toString();
        });
      }

      debugPrint('CHAT LOAD ERROR: $e');
    } finally {
      loadingMessages = false;
    }
  }

  // =====================================================
  // SCROLL
  // =====================================================

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  // =====================================================
  // SEND MESSAGE
  // =====================================================

  Future<void> sendMessage() async {
    final text = _controller.text.trim();

    if (text.isEmpty || sending) return;

    setState(() {
      sending = true;
    });

    try {
      await _chatService.sendMessage(
        roomId: widget.roomId,
        message: text,
      );

      _controller.clear();

      await loadMessages();

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Message not sent: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          sending = false;
        });
      }
    }
  }

  // =====================================================
  // DATE FORMAT
  // =====================================================

  String formatTime(String value) {
    if (value.isEmpty) return '';

    try {
      final date = DateTime.parse(
        value.replaceFirst(' ', 'T'),
      );

      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '$hour:$minute $period';
    } catch (_) {
      return value;
    }
  }

  // =====================================================
  // MESSAGE BUBBLE
  // =====================================================

  Widget messageBubble(Map<String, dynamic> message) {
    final isMe = message['sender_type'] == 'Vendor';

    final sender = message['sender_name']?.toString() ??
        (isMe ? 'You' : 'Department Employee');

    final text = message['message']?.toString() ?? '';

    return Align(
      alignment:
          isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xff2563eb) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(15),
            topRight: const Radius.circular(15),
            bottomLeft: Radius.circular(isMe ? 15 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 15),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  sender,
                  style: const TextStyle(
                    color: Color(0xff2563eb),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),

            Text(
              text,
              style: TextStyle(
                color: isMe ? Colors.white : Colors.black87,
                fontSize: 14,
                height: 1.4,
              ),
            ),

            const SizedBox(height: 5),

            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                formatTime(
                  message['created_at']?.toString() ?? '',
                ),
                style: TextStyle(
                  color: isMe ? Colors.white70 : Colors.grey,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f7fb),

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              'Department Support',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => loadMessages(initial: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : errorMessage != null && messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_off,
                                color: Colors.red,
                                size: 45,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Unable to load messages',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                errorMessage!,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: () =>
                                    loadMessages(initial: true),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : messages.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.chat_bubble_outline,
                                  size: 55,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'No messages yet',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Start your conversation',
                                  style: TextStyle(
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              return messageBubble(messages[index]);
                            },
                          ),
          ),

          // MESSAGE INPUT
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization:
                          TextCapitalization.sentences,
                      onSubmitted: (_) => sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        filled: true,
                        fillColor: const Color(0xfff3f5f9),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 9),

                  CircleAvatar(
                    radius: 23,
                    backgroundColor: const Color(0xff2563eb),
                    child: sending
                        ? const SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : IconButton(
                            onPressed: sendMessage,
                            icon: const Icon(
                              Icons.send,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
