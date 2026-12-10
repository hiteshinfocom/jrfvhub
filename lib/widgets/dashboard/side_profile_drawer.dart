import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../services/auth_service.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/dashboard/notification_screen.dart';
import '../../screens/jobwork/job_work_screen.dart';
import '../../screens/planning/planning_screen.dart';
import '../../screens/purchase_orders/purchase_order_screen.dart';
import '../../screens/ready_items/ready_stock_screen.dart';
import '../../screens/dispatch/dispatch_screen.dart';
import '../../screens/dashboard/qr_login.dart';

class SideProfileDrawer extends StatelessWidget {
  final String companyName;
  final String vendorCode;
  final String gstNo;
  final String contactPerson;
  final String mobile;
  final String email;

  const SideProfileDrawer({
    super.key,
    required this.companyName,
    required this.vendorCode,
    required this.gstNo,
    required this.contactPerson,
    required this.mobile,
    required this.email,
  });

  static const Color _navy = Color(0xFF102B4E);
  static const Color _blue = Color(0xFF1769AA);
  static const Color _ink = Color(0xFF1E293B);
  static const Color _muted = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    final initials = _initials(companyName);

    return Drawer(
      width: 318,
      backgroundColor: const Color(0xFFF7F9FC),
      elevation: 12,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(initials),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                children: [
                  _sectionLabel('WORKSPACE'),
                  _menuTile(
                    icon: Icons.dashboard_rounded,
                    title: 'Dashboard',
                    subtitle: 'Overview & summary',
                    selected: true,
                    onTap: () => Navigator.pop(context),
                  ),
                  _menuTile(
                    icon: Icons.precision_manufacturing_rounded,
                    title: 'Job Work',
                    subtitle: 'Orders & job status',
                    onTap: () => _navigate(context, const JobWorkScreen()),
                  ),
                  _menuTile(
                    icon: Icons.calendar_month_rounded,
                    title: 'Planning',
                    subtitle: 'Weekly production plan',
                    onTap: () => _navigate(context, const PlanningScreen()),
                  ),
                  _menuTile(
                    icon: Icons.shopping_bag_rounded,
                    title: 'Purchase Orders',
                    subtitle: 'Purchase order details',
                    onTap: () => _navigate(context, const PurchaseOrderScreen()),
                  ),
                  _menuTile(
                    icon: Icons.inventory_2_rounded,
                    title: 'Ready Stock',
                    subtitle: 'Items ready for dispatch',
                    onTap: () => _navigate(context, const ReadyStockScreen()),
                  ),
                  _menuTile(
                    icon: Icons.local_shipping_rounded,
                    title: 'Dispatch',
                    subtitle: 'Dispatch & delivery status',
                    onTap: () => _navigate(context, const DispatchScreen()),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ),
                  _sectionLabel('ACCOUNT & SUPPORT'),
                  _menuTile(
                    icon: Icons.notifications_active_rounded,
                    title: 'Notifications',
                    subtitle: 'Updates and alerts',
                    onTap: () => _navigate(context, const NotificationScreen()),
                  ),
                  _menuTile(
                    icon: Icons.qr_code_scanner_rounded,
                    title: 'QR Login',
                    subtitle: 'Access web portal',
                    onTap: () => _navigate(context, const QrLoginScreen()),
                  ),
                  _menuTile(
                    icon: Icons.settings_rounded,
                    title: 'Settings',
                    subtitle: 'App preferences',
                    onTap: () => _navigate(context, const SettingsScreen()),
                  ),
                ],
              ),
            ),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String initials) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_navy, _blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: const Icon(
                  Icons.factory_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'JUPITER',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'VENDOR PORTAL',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF16A36A),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_rounded, color: Colors.white, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'Verified',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: Colors.white,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: _blue,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      companyName.isEmpty ? 'Vendor Company' : companyName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Vendor ID: $vendorCode',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Column(
              children: [
                _headerInfo(Icons.person_outline_rounded,
                    contactPerson.isEmpty ? 'Contact not available' : contactPerson),
                const SizedBox(height: 9),
                _headerInfo(Icons.phone_iphone_rounded,
                    mobile.isEmpty ? 'Mobile not available' : mobile),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  _headerInfo(Icons.mail_outline_rounded, email),
                ],
                if (gstNo.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  _headerInfo(Icons.receipt_long_outlined, 'GST: $gstNo'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerInfo(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 15),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(9, 2, 8, 9),
      child: Text(
        title,
        style: const TextStyle(
          color: _muted,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.15,
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Material(
        color: selected ? const Color(0xFFE8F1FB) : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: selected
                  ? Border.all(color: const Color(0xFFD1E3F7))
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: selected ? _blue : const Color(0xFFEAF0F7),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    icon,
                    color: selected ? Colors.white : _blue,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: selected ? _blue : _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: selected ? _blue : const Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
  return Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 15),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE5EAF1))),
    ),
    child: Column(
      children: [
        Row(
          children: [
            const Icon(
              Icons.cloud_done_rounded,
              color: Color(0xFF16A36A),
              size: 17,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Connected to JRFPL Server',
                style: TextStyle(
                  color: _ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: Color(0xFF16A36A),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const SizedBox.shrink();
                  }

                  final info = snapshot.data!;

                  return Text(
                    'Version ${info.version} (Build ${info.buildNumber})',
                    style: const TextStyle(
                      fontSize: 10,
                      color: _muted,
                    ),
                  );
                },
              ),
            ),
            TextButton.icon(
              onPressed: () => _showLogoutDialog(context),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC3545),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.logout_rounded, size: 16),
              label: const Text(
                'Logout',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

  void _navigate(BuildContext context, Widget page) {
    Navigator.pop(context);
    Get.to(() => page);
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (value.trim().isEmpty) return 'V';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  void _showLogoutDialog(BuildContext context) {
    Get.defaultDialog(
      title: 'Logout',
      titleStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: _ink,
      ),
      middleText: 'Are you sure you want to logout?',
      middleTextStyle: const TextStyle(fontSize: 13, color: _muted),
      textCancel: 'Cancel',
      textConfirm: 'Logout',
      confirmTextColor: Colors.white,
      buttonColor: const Color(0xFFDC3545),
      onConfirm: () async {
        Get.back();
        await AuthService.logout();
        Get.offAllNamed('/login');
      },
    );
  }
}
