import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../purchase_orders/purchase_order_screen.dart';
import '../jobwork/job_work_screen.dart';
import '../ready_items/ready_stock_screen.dart';
import '../dispatch/dispatch_screen.dart';
import '../settings/settings_screen.dart';
import '../web/web_pair_screen.dart';

class WebDashboardScreen extends StatefulWidget {
  const WebDashboardScreen({super.key});

  @override
  State<WebDashboardScreen> createState() =>
      _WebDashboardScreenState();
}

class _WebDashboardScreenState extends State<WebDashboardScreen> {
  static const String apiUrl =
      'https://dcr.jupiterrollforming.com/api/public';

  bool loading = true;
  bool logoutLoading = false;

  String errorMessage = '';

  Map<String, dynamic> dashboardData = {};

  String username = '';
  String companyName = '';
  String partyCode = '';

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> loadDashboard() async {
    setState(() {
      loading = true;
      errorMessage = '';
    });

    try {
      final prefs = await SharedPreferences.getInstance();

      username = prefs.getString('username') ?? '';
      companyName = prefs.getString('company_name') ?? '';
      partyCode = prefs.getString('partycode') ?? '';

      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        throw Exception('Login session not found.');
      }

      final response = await http.get(
        Uri.parse('$apiUrl/dashboard'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      final result =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 401) {
        throw Exception('Your session has expired. Please login again.');
      }

      if (response.statusCode != 200 ||
          result['success'] != true) {
        throw Exception(
          result['message'] ?? 'Unable to load dashboard.',
        );
      }

      final data = result['data'];

      if (data is! Map) {
        throw Exception('Invalid dashboard response.');
      }

      if (!mounted) return;

      setState(() {
        dashboardData = Map<String, dynamic>.from(data);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage =
            e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  int getValue(String key) {
    final value = dashboardData[key];

    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '0') ?? 0;
  }

  Future<void> logout() async {
    if (logoutLoading) return;

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Logout'),
        content: const Text(
          'Are you sure you want to logout from JRF VHub?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => logoutLoading = true);

    try {
      final token = await getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Login session not found.');
      }

      final response = await http.post(
        Uri.parse('$apiUrl/web/logout'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      final result =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 ||
          result['success'] != true) {
        throw Exception(
          result['message'] ?? 'Logout failed.',
        );
      }

      final prefs = await SharedPreferences.getInstance();

      await prefs.remove('token');
      await prefs.remove('logged_in');
      await prefs.remove('vendorid');
      await prefs.remove('partyid');
      await prefs.remove('partycode');
      await prefs.remove('username');
      await prefs.remove('company_name');
      await prefs.remove('login_history_id');

      Get.offAll(() => const WebPairScreen());

    } catch (e) {
      if (!mounted) return;

      setState(() => logoutLoading = false);

      Get.snackbar(
        'Logout Failed',
        e.toString().replaceFirst('Exception: ', ''),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void openPage(String title) {
    switch (title) {
      case 'Purchase Orders':
        Get.to(() => const PurchaseOrderScreen());
        break;

      case 'Job Work':
        Get.to(() => const JobWorkScreen());
        break;

      case 'Ready Stock':
        Get.to(() => const ReadyStockScreen());
        break;

      case 'Dispatch':
        Get.to(() => const DispatchScreen());
        break;

      case 'Settings':
        Get.to(() => const SettingsScreen());
        break;
    }
  }

  Widget menuItem(
    IconData icon,
    String title, {
    bool selected = false,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 3,
      ),
      child: ListTile(
        selected: selected,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        selectedTileColor: const Color(0xFFEDE9FE),
        leading: Icon(
          icon,
          color: selected
              ? const Color(0xFF5B45D6)
              : Colors.blueGrey,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight:
                selected ? FontWeight.bold : FontWeight.w500,
            color: selected
                ? const Color(0xFF5B45D6)
                : const Color(0xFF344054),
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget buildSidebar() {
    return Container(
      width: 250,
      color: Colors.white,
      child: Column(
        children: [
          const SizedBox(height: 28),

          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.business,
                color: Color(0xFF5B45D6),
                size: 34,
              ),
              SizedBox(width: 10),
              Text(
                'JRF VHub',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF26324B),
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),
          const Divider(),

          menuItem(
            Icons.dashboard_rounded,
            'Dashboard',
            selected: true,
            onTap: () {},
          ),

          menuItem(
            Icons.shopping_bag_outlined,
            'Purchase Orders',
            onTap: () => openPage('Purchase Orders'),
          ),

          menuItem(
            Icons.precision_manufacturing_outlined,
            'Job Work',
            onTap: () => openPage('Job Work'),
          ),

          menuItem(
            Icons.inventory_2_outlined,
            'Ready Stock',
            onTap: () => openPage('Ready Stock'),
          ),

          menuItem(
            Icons.local_shipping_outlined,
            'Dispatch',
            onTap: () => openPage('Dispatch'),
          ),

          menuItem(
            Icons.settings_outlined,
            'Settings',
            onTap: () => openPage('Settings'),
          ),

          const Spacer(),
          const Divider(),

          menuItem(
            Icons.logout_rounded,
            logoutLoading ? 'Logging out...' : 'Logout',
            onTap: logout,
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget buildStatCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFEAECF0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF667085),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 22,
                ),
              ),
            ],
          ),

          const Spacer(),

          Text(
            value.toString(),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Color(0xFF182230),
            ),
          ),

          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF98A2B3),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget buildProfile() {
    return Row(
      children: [
        CircleAvatar(
          radius: 21,
          backgroundColor: const Color(0xFFEDE9FE),
          child: const Icon(
            Icons.person,
            color: Color(0xFF5B45D6),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                username.isEmpty ? 'Vendor' : username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF26324B),
                ),
              ),
              Text(
                partyCode,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildContent(bool isMobile) {
    final cards = [
      {
        'title': 'Assigned Job Work',
        'value': getValue('assigned'),
        'icon': Icons.assignment_outlined,
        'color': const Color(0xFF3978D4),
      },
      {
        'title': 'Accepted',
        'value': getValue('accepted'),
        'icon': Icons.check_circle_outline,
        'color': const Color(0xFF16A36A),
      },
      {
        'title': 'In Process',
        'value': getValue('in_process'),
        'icon': Icons.autorenew,
        'color': const Color(0xFFE69A24),
      },
      {
        'title': 'Partially Completed',
        'value': getValue('partial_completed'),
        'icon': Icons.pending_actions,
        'color': const Color(0xFF8B5CF6),
      },
      {
        'title': 'Completed',
        'value': getValue('completed'),
        'icon': Icons.task_alt,
        'color': const Color(0xFF159B87),
      },
      {
        'title': "Today's Tasks",
        'value': getValue('today_task'),
        'icon': Icons.today_outlined,
        'color': const Color(0xFFDB6A48),
      },
      {
        'title': "Today's Delivery",
        'value': getValue('today_delivery'),
        'icon': Icons.local_shipping_outlined,
        'color': const Color(0xFF3D83A8),
      },
      {
        'title': 'New Items',
        'value': getValue('new_item'),
        'icon': Icons.inventory_2_outlined,
        'color': const Color(0xFFAA65B9),
      },
    ];

    return Expanded(
      child: Column(
        children: [
          Container(
            height: 75,
            padding: const EdgeInsets.symmetric(
              horizontal: 25,
            ),
            color: Colors.white,
            child: Row(
              children: [
                if (isMobile)
                  Builder(
                    builder: (context) => IconButton(
                      icon: const Icon(Icons.menu),
                      onPressed: () =>
                          Scaffold.of(context).openDrawer(),
                    ),
                  ),

                const Expanded(
                  child: Text(
                    'Vendor Dashboard',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF26324B),
                    ),
                  ),
                ),

                if (!isMobile) buildProfile(),

                const SizedBox(width: 15),

                IconButton(
                  tooltip: 'Refresh Dashboard',
                  onPressed: loading ? null : loadDashboard,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),

          Expanded(
            child: loading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : errorMessage.isNotEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(25),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_off,
                                size: 55,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 15),
                              Text(
                                errorMessage,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 15),
                              ElevatedButton.icon(
                                onPressed: loadDashboard,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;

                          final columns = width >= 1250
                              ? 4
                              : width >= 800
                                  ? 3
                                  : width >= 520
                                      ? 2
                                      : 1;

                          return SingleChildScrollView(
                            padding: EdgeInsets.all(
                              isMobile ? 15 : 28,
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome, ${username.isEmpty ? 'Vendor' : username}',
                                  style: const TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF26324B),
                                  ),
                                ),

                                const SizedBox(height: 6),

                                Text(
                                  companyName.isNotEmpty
                                      ? companyName
                                      : 'Vendor Code: $partyCode',
                                  style: const TextStyle(
                                    color: Color(0xFF667085),
                                    fontSize: 14,
                                  ),
                                ),

                                const SizedBox(height: 28),

                                const Text(
                                  'Job Work Overview',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 18),

                                GridView.builder(
                                  shrinkWrap: true,
                                  physics:
                                      const NeverScrollableScrollPhysics(),
                                  itemCount: cards.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                    mainAxisExtent: 145,
                                  ),
                                  itemBuilder: (context, index) {
                                    final card = cards[index];

                                    return buildStatCard(
                                      title: card['title'] as String,
                                      value: card['value'] as int,
                                      icon: card['icon'] as IconData,
                                      color: card['color'] as Color,
                                    );
                                  },
                                ),

                                const SizedBox(height: 30),

                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(22),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFFEAECF0),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Recent Activities',
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),

                                      const SizedBox(height: 25),

                                      const Center(
                                        child: Column(
                                          children: [
                                            Icon(
                                              Icons.history,
                                              size: 45,
                                              color: Colors.grey,
                                            ),
                                            SizedBox(height: 10),
                                            Text(
                                              'Activity history is not available yet.',
                                              style: TextStyle(
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 25),

                                const Center(
                                  child: Text(
                                    'JRF VHub • Vendor Management System',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 800;

        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FA),
          drawer: isMobile
              ? Drawer(child: buildSidebar())
              : null,
          body: Row(
            children: [
              if (!isMobile) buildSidebar(),
              buildContent(isMobile),
            ],
          ),
        );
      },
    );
  }
}
