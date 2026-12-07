import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../services/auth_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/notification_api.dart';

import '../chat/chat_bot_screen.dart';
import '../dispatch/dispatch_screen.dart';
import '../jobwork/job_work_screen.dart';
import '../planning/planning_screen.dart';
import '../planning/planning_delay_screen.dart';
import '../purchase_orders/purchase_order_screen.dart';
import '../ready_items/ready_stock_screen.dart';
import 'notification_screen.dart';

import '../../widgets/dashboard/dashboard_appbar.dart';
import '../../widgets/dashboard/side_profile_drawer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String vendorCode = '';
  String partyName = '';
  String gstNo = '';
  String contactPerson = '';
  String mobile = '';
  String email = '';

  int vendorId = 0;
  int unreadNotificationCount = 0;

  int assigned = 0;
  int accepted = 0;
  int inProcess = 0;
  int partialCompleted = 0;
  int completed = 0;

  int planning = 0;
  int purchase = 0;
  int readyStock = 0;
  int dispatch = 0;
  int payment = 0;

  int todayTask = 0;
  int todayDispatch = 0;

  int newPurchase = 0;
  int pendingPurchase = 0;
  int completedPurchase = 0;

  int mostUrgentItems = 0;
  int urgentItems = 0;
  int veryHighItems = 0;
  int highItems = 0;

  int mostUrgentQty = 0;
  int urgentQty = 0;
  int veryHighQty = 0;
  int highQty = 0;

  bool isLoading = true;
  bool isRefreshing = false;

  static const Color _ink = Color(0xFF172B4D);
  static const Color _muted = Color(0xFF718096);
  static const Color _page = Color(0xFFF4F7FB);
  static const Color _blue = Color(0xFF246BCE);

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadNotificationCount() async {
    try {
      final count = await NotificationApi.getUnreadCount();

      if (!mounted) {
        return;
      }

      setState(() {
        unreadNotificationCount = count;
      });
    } catch (_) {}
  }

  Future<void> loadUserData() async {
    if (!mounted) {
      return;
    }

    setState(() {
      if (vendorCode.isNotEmpty) {
        isRefreshing = true;
      } else {
        isLoading = true;
      }
    });

    try {
      final user = await AuthService.getUser();

      vendorId = int.tryParse('${user['vendorid'] ?? 0}') ?? 0;
      vendorCode = user['partycode']?.toString() ?? '';
      partyName = user['company_name']?.toString() ?? '';
      gstNo = user['gst_no']?.toString() ?? '';
      contactPerson = user['contact_person']?.toString() ?? '';
      mobile = user['mobileno']?.toString() ?? '';
      email = user['email']?.toString() ?? '';

      await Future.wait([
        loadDashboard(),
        loadNotificationCount(),
      ]);
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'Dashboard',
          'Unable to refresh dashboard. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(12),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
          isRefreshing = false;
        });
      }
    }
  }

  Future<void> loadDashboard() async {
  final results = await Future.wait([
    DashboardService.getDashboard(vendorCode),
    DashboardService.getDelayPrioritySummary(vendorCode),
  ]);

  if (!mounted) return;

  final data = results[0];
  final priorityData = results[1];

  int toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  setState(() {
    // Job Work
    assigned = toInt(data['assigned']);
    accepted = toInt(data['accepted']);
    inProcess = toInt(data['in_process']);
    partialCompleted = toInt(data['partial_completed']);
    completed = toInt(data['completed']);

    // Dashboard
    planning = toInt(data['planning']);
    purchase = toInt(data['purchase']);
    readyStock = toInt(data['ready_stock']);
    dispatch = toInt(data['dispatch']);
    payment = toInt(data['payment']);

    todayTask = toInt(data['today_task']);
    todayDispatch = toInt(data['today_delivery']);

    // Purchase Orders
    newPurchase = toInt(data['new_purchase']);
    pendingPurchase = toInt(data['pending_purchase']);
    completedPurchase = toInt(data['completed_purchase']);

    // Delay Planning Priority - Items
    mostUrgentItems = toInt(priorityData['most_urgent_items']);
    urgentItems = toInt(priorityData['urgent_items']);
    veryHighItems = toInt(priorityData['very_high_items']);
    highItems = toInt(priorityData['high_items']);

    // Delay Planning Priority - Quantity
    mostUrgentQty = toInt(priorityData['most_urgent_qty']);
    urgentQty = toInt(priorityData['urgent_qty']);
    veryHighQty = toInt(priorityData['very_high_qty']);
    highQty = toInt(priorityData['high_qty']);
  });
}

  Future<void> _open(Widget page) async {
    await Get.to(() => page);

    if (mounted) {
      await loadUserData();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: _page,
        body: Center(
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _page,
      appBar: DashboardAppBar(
        companyName: partyName,
        notificationCount: unreadNotificationCount,
        onNotificationTap: () async {
          await Get.to(() => const NotificationScreen());
          await loadNotificationCount();
        },
      ),
      drawer: SideProfileDrawer(
        companyName: partyName,
        vendorCode: vendorCode,
        gstNo: gstNo,
        contactPerson: contactPerson,
        mobile: mobile,
        email: email,
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'vendorDashboardChat',
        mini: false,
        elevation: 3,
        backgroundColor: const Color(0xFF25D366),
        onPressed: () => Get.to(
          () => ChatBotScreen(vendorId: vendorId),
        ),
        child: const FaIcon(
          FontAwesomeIcons.whatsapp,
          color: Colors.white,
          size: 25,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: loadUserData,
        color: _blue,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
          children: [
            _welcomeCard(),
            const SizedBox(height: 14),

            _sectionHeading(
              'Action required',
              'Pending work at a glance',
            ),
            const SizedBox(height: 8),
            _actionGrid(),

            const SizedBox(height: 18),

            _sectionHeading(
              'Quick access',
              'Open a module',
            ),
            const SizedBox(height: 8),
            _moduleGrid(),

            const SizedBox(height: 18),

            _sectionHeading(
              'Work overview',
              'Your latest work summary',
            ),
            const SizedBox(height: 8),

            _summaryPanel(
              title: 'Delay Planning Priority',
              icon: Icons.warning_amber_rounded,
              color: const Color(0xFFD9534F),
              values: [
                _Metric(
                  'Most Urgent',
                  mostUrgentItems,
                  quantity: mostUrgentQty,
                  onTap: () => Get.to(
                    () => const PlanningDelayScreen(priority: 'Most Urgent'),
                  ),
                ),
                _Metric(
                  'Urgent',
                  urgentItems,
                  quantity: urgentQty,
                  onTap: () => Get.to(
                    () => const PlanningDelayScreen(priority: 'Urgent'),
                  ),
                ),
                _Metric(
                  'Very High',
                  veryHighItems,
                  quantity: veryHighQty,
                  onTap: () => Get.to(
                    () => const PlanningDelayScreen(priority: 'Very High'),
                  ),
                ),
                _Metric(
                  'High',
                  highItems,
                  quantity: highQty,
                  onTap: () => Get.to(
                    () => const PlanningDelayScreen(priority: 'High'),
                  ),
                ),
              ],
              onTap: () => Get.to(
                () => const PlanningDelayScreen(),
              ),
            ),

            const SizedBox(height: 9),

            _summaryPanel(
              title: 'Job Work',
              icon: Icons.precision_manufacturing_outlined,
              color: const Color(0xFF3478D4),
              values: [
                _Metric('Assigned', assigned),
                _Metric('Accepted', accepted),
                _Metric('In Process', inProcess),
                _Metric('Completed', completed),
              ],
              onTap: () => _open(const JobWorkScreen()),
            ),

            const SizedBox(height: 9),

            _summaryPanel(
              title: 'Purchase Orders',
              icon: Icons.shopping_bag_outlined,
              color: const Color(0xFF6557C8),
              values: [
                _Metric('New', newPurchase),
                _Metric('Pending', pendingPurchase),
                _Metric('Completed', completedPurchase),
              ],
              onTap: () => _open(const PurchaseOrderScreen()),
            ),

            const SizedBox(height: 9),

            _summaryPanel(
              title: 'Dispatch & Stock',
              icon: Icons.local_shipping_outlined,
              color: const Color(0xFF178B72),
              values: [
                _Metric('Ready Stock', readyStock),
                _Metric('Dispatch', dispatch),
                _Metric("Today's Dispatch", todayDispatch),
              ],
              onTap: () => _open(const DispatchScreen()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _welcomeCard() {
    final name = partyName.trim().isEmpty
        ? 'Vendor'
        : partyName.trim();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1D5EAE),
            Color(0xFF3989DF),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _blue.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.17),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.business_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WELCOME BACK',
                  style: TextStyle(
                    color: Color(0xFFDCEBFF),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Vendor Code: ${vendorCode.isEmpty ? '-' : vendorCode}',
                  style: const TextStyle(
                    color: Color(0xFFE5F0FF),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (isRefreshing)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _actionGrid() {
    final items = [
      _DashboardItem(
        'Planning',
        planning,
        Icons.calendar_month_outlined,
        const Color(0xFF6755C8),
        () => _open(const PlanningScreen()),
      ),
      _DashboardItem(
        'Delay Planning',
        mostUrgentItems + urgentItems + veryHighItems + highItems,
        Icons.warning_amber_rounded,
        const Color(0xFFD9534F),
        () => _open(const PlanningDelayScreen()),
      ),
      _DashboardItem(
        'Job Work',
        assigned,
        Icons.assignment_outlined,
        const Color(0xFF2878CE),
        () => _open(const JobWorkScreen()),
      ),
      _DashboardItem(
        'Ready Stock',
        readyStock,
        Icons.inventory_2_outlined,
        const Color(0xFF16866D),
        () => _open(const ReadyStockScreen()),
      ),
      _DashboardItem(
        'Dispatch',
        dispatch,
        Icons.local_shipping_outlined,
        const Color(0xFFE16B45),
        () => _open(const DispatchScreen()),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
        mainAxisExtent: 76,
      ),
      itemBuilder: (context, index) => _actionTile(items[index]),
    );
  }

  Widget _actionTile(_DashboardItem item) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: const Color(0xFFE8EDF4),
            ),
          ),
          child: Row(
            children: [
              _iconBox(item.icon, item.color, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.count} pending',
                      style: TextStyle(
                        color: item.color,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                size: 17,
                color: _muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _moduleGrid() {
    final items = [
      _ModuleItem(
        'Job Work',
        Icons.precision_manufacturing_outlined,
        const Color(0xFF2878CE),
        () => _open(const JobWorkScreen()),
      ),
      _ModuleItem(
        'Planning',
        Icons.calendar_month_outlined,
        const Color(0xFF6755C8),
        () => _open(const PlanningScreen()),
      ),
      _ModuleItem(
        'Delay Planning',
        Icons.warning_amber_rounded,
        const Color(0xFFD9534F),
        () => _open(const PlanningDelayScreen()),
      ),
      _ModuleItem(
        'Purchase Orders',
        Icons.shopping_bag_outlined,
        const Color(0xFF5267B8),
        () => _open(const PurchaseOrderScreen()),
      ),
      _ModuleItem(
        'Ready Items',
        Icons.inventory_2_outlined,
        const Color(0xFF16866D),
        () => _open(const ReadyStockScreen()),
      ),
      _ModuleItem(
        'Dispatch',
        Icons.local_shipping_outlined,
        const Color(0xFFE16B45),
        () => _open(const DispatchScreen()),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 7,
        mainAxisSpacing: 8,
        mainAxisExtent: 76,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 3,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFE8EDF4),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    item.icon,
                    size: 22,
                    color: item.color,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 9,
                      height: 1.1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _summaryPanel({
    required String title,
    required IconData icon,
    required Color color,
    required List<_Metric> values,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: const Color(0xFFE8EDF4),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(icon, size: 17, color: color),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Text(
                    'View all',
                    style: TextStyle(
                      color: _blue,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: _blue,
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Row(
                children: List.generate(values.length, (index) {
                  final metric = values[index];
                  final isMostUrgent = metric.title == 'Most Urgent';

                  return Expanded(
                  child: InkWell(
                    onTap: metric.onTap ?? onTap,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isMostUrgent
                            ? const Color(0xFFFFEEEE)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: isMostUrgent
                            ? Border.all(color: const Color(0xFFFFCACA))
                            : null,
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${metric.value}',
                            style: TextStyle(
                              color: isMostUrgent
                                  ? const Color(0xFFD92D20)
                                  : color,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Items',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 9,
                            ),
                          ),
                          if (metric.quantity != null) ...[
                            const SizedBox(height: 5),
                            Text(
                              'Qty ${NumberFormat('#,##,###', 'en_IN').format(metric.quantity)}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isMostUrgent
                                    ? const Color(0xFFD92D20)
                                    : _ink,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            metric.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                              color: isMostUrgent
                                  ? const Color(0xFFD92D20)
                                  : _muted,
                              fontSize: 9,
                              fontWeight: isMostUrgent
                                  ? FontWeight.w800
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBox(
    IconData icon,
    Color color, {
    double size = 40,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(
        icon,
        color: color,
        size: 21,
      ),
    );
  }
}

class _DashboardItem {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _DashboardItem(
    this.title,
    this.count,
    this.icon,
    this.color,
    this.onTap,
  );
}

class _ModuleItem {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ModuleItem(
    this.title,
    this.icon,
    this.color,
    this.onTap,
  );
}

class _Metric {
  final String title;
  final int value;
  final int? quantity;
  final VoidCallback? onTap;

  const _Metric(
    this.title,
    this.value, {
    this.quantity,
    this.onTap,
  });
}
