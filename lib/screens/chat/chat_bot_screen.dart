
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/chat_service.dart';
import 'chat_screen.dart';

class ChatBotScreen extends StatefulWidget {
  final int vendorId;

  const ChatBotScreen({
    super.key,
    required this.vendorId,
  });

  @override
  State<ChatBotScreen> createState() =>
      _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> {
  final ChatService chatService = ChatService();

  List<dynamic> departments = [];

  bool loading = true;
  String? errorMessage;
  String? openingDepartment;

  @override
  void initState() {
    super.initState();
    loadDepartments();
  }

  // =====================================================
  // LOAD DEPARTMENTS
  // =====================================================

  Future<void> loadDepartments() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final result = await chatService.getDepartments();

      if (!mounted) return;

      setState(() {
        departments = result;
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

  // =====================================================
  // OPEN DEPARTMENT CHAT
  // =====================================================

  Future<void> openDepartment(String department) async {
    if (openingDepartment != null) return;

    setState(() {
      openingDepartment = department;
    });

    try {
      final roomId = await chatService.createRoom(
        department: department,
      );

      if (!mounted) return;

      await Get.to(
        () => ChatScreen(
          title: department,
          roomId: roomId,
          vendorId: widget.vendorId,
        ),
      );

    } catch (e) {
      if (!mounted) return;

      Get.snackbar(
        'Chat Error',
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    } finally {
      if (mounted) {
        setState(() {
          openingDepartment = null;
        });
      }
    }
  }

  // =====================================================
  // DEPARTMENT ICON
  // =====================================================

  IconData departmentIcon(String department) {
    final name = department.toLowerCase();

    if (name.contains('purchase')) {
      return Icons.shopping_bag_outlined;
    }

    if (name.contains('job work') ||
        name.contains('production')) {
      return Icons.precision_manufacturing;
    }

    if (name.contains('dispatch')) {
      return Icons.local_shipping_outlined;
    }

    if (name.contains('account')) {
      return Icons.account_balance_wallet_outlined;
    }

    if (name.contains('management')) {
      return Icons.manage_accounts_outlined;
    }

    if (name.contains('it')) {
      return Icons.computer;
    }

    if (name.contains('qc')) {
      return Icons.verified_outlined;
    }

    if (name.contains('store')) {
      return Icons.inventory_2_outlined;
    }

    return Icons.support_agent;
  }

  Color departmentColor(int index) {
    const colors = [
      Colors.indigo,
      Colors.blue,
      Colors.orange,
      Colors.green,
      Colors.purple,
      Colors.red,
      Colors.teal,
    ];

    return colors[index % colors.length];
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f7fc),

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Text(
          'Support Center',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: loadDepartments,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: loadDepartments,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),

          children: [
            // WELCOME BANNER

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xff2563eb),
                    Color(0xff4f46e5),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),

              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '👋 Welcome',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Select a department to start your conversation.',
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // DEPARTMENT HEADING

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Departments',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Text(
                  '${departments.length} Available',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // LOADING

            if (loading)
              const Padding(
                padding: EdgeInsets.all(50),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )

            // ERROR

            else if (errorMessage != null)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.cloud_off,
                      size: 45,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Unable to load departments',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 15),
                    ElevatedButton.icon(
                      onPressed: loadDepartments,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )

            // EMPTY

            else if (departments.isEmpty)
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.support_agent,
                      size: 50,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'No Departments Available',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Please try again later.',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              )

            // DYNAMIC DEPARTMENT LIST

            else
              ...departments.asMap().entries.map((entry) {
                final index = entry.key;
                final department = entry.value.toString();

                final color = departmentColor(index);
                final isOpening =
                    openingDepartment == department;

                return Card(
                  elevation: 1,
                  margin: const EdgeInsets.only(bottom: 12),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),

                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 9,
                    ),

                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        departmentIcon(department),
                        color: color,
                        size: 25,
                      ),
                    ),

                    title: Text(
                      department,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),

                    subtitle: const Text(
                      'Start conversation',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),

                    trailing: isOpening
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),

                    onTap: openingDepartment != null
                        ? null
                        : () => openDepartment(department),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
