import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/jw_service.dart';
import '../../services/auth_service.dart';

class JobWorkWebScreen extends StatefulWidget {
  final String? status;
  final bool todayOnly;

  const JobWorkWebScreen({
    super.key,
    this.status,
    this.todayOnly = false,
  });

  @override
  State<JobWorkWebScreen> createState() => _JobWorkWebScreenState();
}

class _JobWorkWebScreenState extends State<JobWorkWebScreen> {
  List<dynamic> jobWorkList = [];
  List<dynamic> filteredList = [];

  bool isLoading = true;
  String vendorCode = '';
  String selectedStatus = 'All';

  final TextEditingController searchController = TextEditingController();

  static const Color primary = Color(0xff2563EB);
  static const Color pageBg = Color(0xffF4F7FC);

  int get assignedCount => _countStatus(['assigned']);
  int get acceptedCount => _countStatus(['accepted']);
  int get processCount =>
      _countStatus(['in process', 'partially completed']);
  int get completedCount => _countStatus(['completed']);

  int _countStatus(List<String> statuses) {
    return jobWorkList.where((e) {
      final status = (e['status'] ?? '').toString().trim().toLowerCase();
      return statuses.contains(status);
    }).length;
  }

  @override
  void initState() {
    super.initState();
    selectedStatus = widget.status ?? 'All';
    loadVendorData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadVendorData() async {
    try {
      final user = await AuthService.getUser();
      vendorCode = (user['partycode'] ?? '').toString();
      await fetchJobWorkData();
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      _message('Error', e.toString(), error: true);
    }
  }

  Future<void> fetchJobWorkData() async {
    if (mounted) setState(() => isLoading = true);

    try {
      final data = await JobWorkService.getJobWorkList(vendorCode);
      if (!mounted) return;
      setState(() {
        jobWorkList = List<dynamic>.from(data);
        isLoading = false;
      });
      applyFilters();
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      _message('Load Failed', e.toString(), error: true);
    }
  }

  void applyFilters() {
    final query = searchController.text.trim().toLowerCase();

    List<dynamic> data = jobWorkList.where((item) {
      final values = [
        item['jobwork_no'],
        item['challan_no'],
        item['item_name'],
        item['item_code'],
        item['drawing_no'],
      ];
      final matchesSearch = query.isEmpty ||
          values.any((v) => (v ?? '').toString().toLowerCase().contains(query));

      final status = (item['status'] ?? '').toString().trim().toLowerCase();
      final matchesStatus = selectedStatus == 'All' ||
          status == selectedStatus.toLowerCase();

      bool matchesToday = true;
      if (widget.todayOnly) {
        final now = DateTime.now();
        final date = (item['issue_date'] ?? '').toString();
        final today = '${now.day.toString().padLeft(2, '0')}-'
            '${_month(now.month)}-${now.year}';
        matchesToday = date.startsWith(today);
      }

      return matchesSearch && matchesStatus && matchesToday;
    }).toList();

    if (!mounted) return;
    setState(() => filteredList = data);
  }

  String _month(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  Color statusColor(String status) {
    switch (status.trim().toLowerCase()) {
      case 'assigned':
        return const Color(0xffD97706);
      case 'accepted':
        return const Color(0xff2563EB);
      case 'in process':
        return const Color(0xff7C3AED);
      case 'partially completed':
        return const Color(0xffEA580C);
      case 'completed':
        return const Color(0xff059669);
      default:
        return Colors.grey;
    }
  }

  void _message(String title, String message, {bool error = false}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: error ? Colors.red : Colors.green,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
    );
  }

  Future<void> openDrawingPdf(dynamic item) async {
    final url = (item['drawing_pdf'] ?? '').toString().trim();
    if (url.isEmpty) {
      _message('PDF Not Available', 'Drawing PDF is not available.', error: true);
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      _message('Invalid PDF URL', 'The drawing PDF URL is invalid.', error: true);
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        _message('Unable to Open', 'Could not open the drawing PDF.', error: true);
      }
    } catch (e) {
      _message('PDF Error', e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 18),
              _buildOverview(),
              const SizedBox(height: 18),
              _buildFilters(),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Job Work Records',
                      style: TextStyle(
                        color: Color(0xff172B4D),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${filteredList.length} Records',
                    style: const TextStyle(
                      color: primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: primary),
                      )
                    : filteredList.isEmpty
                        ? _buildEmptyState()
                        : _buildTable(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Job Work Dashboard',
                style: TextStyle(
                  color: Color(0xff172B4D),
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Track production, material and job status',
                style: TextStyle(color: Color(0xff8492A6), fontSize: 12),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 300,
          child: TextField(
            controller: searchController,
            onChanged: (_) => applyFilters(),
            decoration: InputDecoration(
              hintText: 'Search job, item, drawing...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        searchController.clear();
                        applyFilters();
                      },
                      icon: const Icon(Icons.close, size: 18),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xffE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xffE2E8F0)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filledTonal(
          tooltip: 'Refresh',
          onPressed: fetchJobWorkData,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildOverview() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff1D4ED8), Color(0xff3B82F6)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: .16),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.precision_manufacturing_outlined,
            color: Colors.white,
            size: 30,
          ),
          const SizedBox(width: 16),
          const SizedBox(
            width: 150,
            child: Text(
              'PRODUCTION\nOVERVIEW',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                height: 1.5,
                letterSpacing: .7,
              ),
            ),
          ),
          _overviewMetric('Total Jobs', jobWorkList.length, Icons.assignment_outlined),
          _overviewMetric('Assigned', assignedCount, Icons.assignment_turned_in_outlined),
          _overviewMetric('Accepted', acceptedCount, Icons.thumb_up_alt_outlined),
          _overviewMetric('In Process', processCount, Icons.settings_suggest_outlined),
          _overviewMetric('Completed', completedCount, Icons.task_alt),
        ],
      ),
    );
  }

  Widget _overviewMetric(String title, int count, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(height: 4),
          Text(
            count.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    const statuses = [
      'All',
      'assigned',
      'accepted',
      'in process',
      'partially completed',
      'completed',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Status:',
          style: TextStyle(
            color: Color(0xff475569),
            fontWeight: FontWeight.w700,
          ),
        ),
        ...statuses.map((status) {
          final selected = selectedStatus.toLowerCase() == status.toLowerCase();
          final label = status == 'All'
              ? 'All Status'
              : status
                  .split(' ')
                  .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
                  .join(' ');

          return ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) {
              setState(() => selectedStatus = status);
              applyFilters();
            },
            selectedColor: primary,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected ? primary : const Color(0xffE2E8F0),
            ),
            labelStyle: TextStyle(
              color: selected ? Colors.white : const Color(0xff475569),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffE8EDF4)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor:
                  const WidgetStatePropertyAll(Color(0xffEFF6FF)),
              headingTextStyle: const TextStyle(
                color: Color(0xff334155),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
              dataTextStyle: const TextStyle(
                color: Color(0xff475569),
                fontSize: 12,
              ),
              horizontalMargin: 16,
              columnSpacing: 24,
              dataRowMinHeight: 58,
              dataRowMaxHeight: 72,
              columns: const [
                DataColumn(label: Text('Job No')),
                DataColumn(label: Text('Challan')),
                DataColumn(label: Text('Item / Code')),
                DataColumn(label: Text('Drawing')),
                DataColumn(label: Text('Issue Qty'), numeric: true),
                DataColumn(label: Text('Finish Qty'), numeric: true),
                DataColumn(label: Text('Pending Qty'), numeric: true),
                DataColumn(label: Text('Issue Date')),
                DataColumn(label: Text('Return Date')),
                DataColumn(label: Text('Status')),
                DataColumn(label: Text('Action')),
              ],
              rows: filteredList.map((item) {
                final status = (item['status'] ?? 'Unknown').toString();
                final color = statusColor(status);
                return DataRow(
                  cells: [
                    DataCell(
                      SizedBox(
                        width: 115,
                        child: Text(
                          (item['jobwork_no'] ?? '-').toString(),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    DataCell(Text((item['challan_no'] ?? '-').toString())),
                    DataCell(
                      SizedBox(
                        width: 190,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (item['item_name'] ?? '-').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Code: ${(item['item_code'] ?? '-')}',
                              style: const TextStyle(
                                color: Color(0xff94A3B8),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 110,
                        child: Text(
                          (item['drawing_no'] ?? '-').toString(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(Text(_number(item['issue_qty']))),
                    DataCell(Text(_number(item['complete_qty']))),
                    DataCell(Text(_number(item['pending_qty']))),
                    DataCell(Text((item['issue_date'] ?? '-').toString())),
                    DataCell(Text((item['return_date'] ?? '-').toString())),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    DataCell(_actionMenu(item)),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  String _number(dynamic value) {
    final n = double.tryParse((value ?? '0').toString()) ?? 0;
    return n.toStringAsFixed(n % 1 == 0 ? 0 : 2);
  }

  Widget _actionMenu(dynamic item) {
    final status = (item['status'] ?? '').toString().trim().toLowerCase();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status == 'assigned')
          IconButton(
            tooltip: 'Accept Job Work',
            icon: const Icon(Icons.check_circle_outline, color: Colors.green),
            onPressed: () => showApproveDialog(item),
          ),
        if (status == 'accepted')
          IconButton(
            tooltip: 'Start Production',
            icon: const Icon(Icons.play_circle_outline, color: Colors.blue),
            onPressed: () => startProduction(item),
          ),
        if (status == 'in process' || status == 'partially completed')
          IconButton(
            tooltip: 'Complete Production',
            icon: const Icon(Icons.task_alt, color: Colors.green),
            onPressed: () => showCompleteDialog(item),
          ),
        if (status == 'accepted' ||
            status == 'in process' ||
            status == 'partially completed')
          IconButton(
            tooltip: 'Dispatch Material',
            icon: const Icon(Icons.local_shipping_outlined, color: Colors.orange),
            onPressed: () => showDispatchDialog(item),
          ),
        PopupMenuButton<String>(
          tooltip: 'More actions',
          onSelected: (value) {
            if (value == 'drawing') openDrawingPdf(item);
            if (value == 'issue') showIssueDialog(item);
            if (value == 'accept') showApproveDialog(item);
            if (value == 'start') startProduction(item);
            if (value == 'complete') showCompleteDialog(item);
            if (value == 'dispatch') showDispatchDialog(item);
          },
          itemBuilder: (_) => [
            if (status == 'assigned')
              const PopupMenuItem(
                value: 'accept',
                child: _MenuItem(icon: Icons.check_circle_outline, title: 'Accept Job Work'),
              ),
            if (status == 'accepted')
              const PopupMenuItem(
                value: 'start',
                child: _MenuItem(icon: Icons.play_arrow, title: 'Start Production'),
              ),
            if (status == 'in process' || status == 'partially completed')
              const PopupMenuItem(
                value: 'complete',
                child: _MenuItem(icon: Icons.done_all, title: 'Complete Production'),
              ),
            if (status == 'accepted' ||
                status == 'in process' ||
                status == 'partially completed')
              const PopupMenuItem(
                value: 'dispatch',
                child: _MenuItem(icon: Icons.local_shipping_outlined, title: 'Dispatch Material'),
              ),
            const PopupMenuItem(
              value: 'drawing',
              child: _MenuItem(icon: Icons.picture_as_pdf_outlined, title: 'Drawing PDF'),
            ),
            const PopupMenuItem(
              value: 'issue',
              child: _MenuItem(icon: Icons.report_problem_outlined, title: 'Raise Issue'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> startProduction(dynamic item) async {
    final issueId = int.tryParse((item['issue_id'] ?? '').toString()) ?? 0;
    if (issueId <= 0) {
      _message('Error', 'Invalid Issue ID', error: true);
      return;
    }

    try {
      final result = await JobWorkService.startJobWork(issueId: issueId);
      if (result['success'] == true) {
        await fetchJobWorkData();
        _message('Success', result['message']?.toString() ??
            'Production Started Successfully');
      } else {
        _message('Start Failed', result['message']?.toString() ??
            'Unable to Start Production', error: true);
      }
    } catch (e) {
      _message('Error', e.toString(), error: true);
    }
  }

  Future<void> showApproveDialog(dynamic item) async {
    final remarkController = TextEditingController();
    DateTime? returnDate;
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 10),
              Text('Accept Job Work'),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Job Work: ${item['jobwork_no'] ?? '-'}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setDialogState(() => returnDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Expected Return Date *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_month),
                    ),
                    child: Text(returnDate == null
                        ? 'Select return date'
                        : '${returnDate!.day}/${returnDate!.month}/${returnDate!.year}'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: remarkController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Remark',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: submitting
                  ? null
                  : () async {
                      if (returnDate == null) {
                        _message('Validation', 'Please select return date', error: true);
                        return;
                      }
                      final issueId =
                          int.tryParse((item['issue_id'] ?? '').toString()) ?? 0;
                      if (issueId <= 0) {
                        _message('Error', 'Invalid Issue ID', error: true);
                        return;
                      }

                      setDialogState(() => submitting = true);
                      try {
                        final result = await JobWorkService.approveJobWork(
                          issueId: issueId,
                          remark: remarkController.text.trim(),
                          returnDate: returnDate!.toIso8601String().split('T').first,
                        );
                        if (!dialogContext.mounted) return;

                        if (result['success'] == true) {
                          Navigator.pop(dialogContext);
                          await fetchJobWorkData();
                          _message('Success', result['message']?.toString() ??
                              'Job Work Accepted Successfully');
                        } else {
                          setDialogState(() => submitting = false);
                          _message('Accept Failed', result['message']?.toString() ??
                              'Job Work Accept Failed', error: true);
                        }
                      } catch (e) {
                        if (dialogContext.mounted) {
                          setDialogState(() => submitting = false);
                        }
                        _message('Error', e.toString(), error: true);
                      }
                    },
              icon: submitting
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(submitting ? 'Submitting...' : 'Accept Job Work'),
            ),
          ],
        ),
      ),
    );
    remarkController.dispose();
  }

  Future<void> showDispatchDialog(dynamic item) async {
    final qtyController = TextEditingController();
    final challanController = TextEditingController();
    final vehicleController = TextEditingController();
    final driverController = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Dispatch Material'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Job Work: ${item['jobwork_no'] ?? '-'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _dialogField(qtyController, 'Dispatch Qty *',
                      number: true, icon: Icons.inventory_2_outlined),
                  const SizedBox(height: 10),
                  _dialogField(challanController, 'Challan No *',
                      icon: Icons.receipt_long),
                  const SizedBox(height: 10),
                  _dialogField(vehicleController, 'Vehicle No',
                      icon: Icons.local_shipping_outlined),
                  const SizedBox(height: 10),
                  _dialogField(driverController, 'Driver Name',
                      icon: Icons.person_outline),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final issueId =
                          int.tryParse((item['issue_id'] ?? '').toString()) ?? 0;
                      final qty = double.tryParse(qtyController.text.trim());
                      final challan = challanController.text.trim();

                      if (issueId <= 0 || qty == null || qty <= 0 || challan.isEmpty) {
                        _message('Validation',
                            'Enter valid Dispatch Qty and Challan No.', error: true);
                        return;
                      }

                      setDialogState(() => submitting = true);
                      try {
                        final result = await JobWorkService.dispatchJobWork(
                          issueId: issueId,
                          qty: qtyController.text.trim(),
                          challanNo: challan,
                          vehicleNo: vehicleController.text.trim(),
                          driverName: driverController.text.trim(),
                        );
                        if (!dialogContext.mounted) return;

                        if (result['success'] == true) {
                          Navigator.pop(dialogContext);
                          await fetchJobWorkData();
                          _message('Success', result['message']?.toString() ??
                              'Material Dispatched Successfully');
                        } else {
                          setDialogState(() => submitting = false);
                          _message('Dispatch Failed', result['message']?.toString() ??
                              'Dispatch Failed', error: true);
                        }
                      } catch (e) {
                        if (dialogContext.mounted) {
                          setDialogState(() => submitting = false);
                        }
                        _message('Error', e.toString(), error: true);
                      }
                    },
              child: Text(submitting ? 'Submitting...' : 'Submit Dispatch'),
            ),
          ],
        ),
      ),
    );

    qtyController.dispose();
    challanController.dispose();
    vehicleController.dispose();
    driverController.dispose();
  }

  Future<void> showCompleteDialog(dynamic item) async {
    final qtyController = TextEditingController();
    final challanController = TextEditingController();
    final noteController = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.task_alt, color: Colors.green),
              SizedBox(width: 10),
              Text('Complete Production'),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Job Work: ${item['jobwork_no'] ?? '-'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _dialogField(qtyController, 'Finish Qty *',
                      number: true, icon: Icons.production_quantity_limits),
                  const SizedBox(height: 10),
                  _dialogField(challanController, 'Challan No',
                      icon: Icons.receipt_long),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Remarks',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: submitting
                  ? null
                  : () async {
                      final issueId =
                          int.tryParse((item['issue_id'] ?? '').toString()) ?? 0;
                      final qty = double.tryParse(qtyController.text.trim());

                      if (issueId <= 0 || qty == null || qty <= 0) {
                        _message('Validation', 'Enter valid Finish Qty.', error: true);
                        return;
                      }

                      setDialogState(() => submitting = true);
                      try {
                        final result = await JobWorkService.completeJobWork(
                          issueId: issueId,
                          finishQty: qtyController.text.trim(),
                          challanNo: challanController.text.trim(),
                          remarks: noteController.text.trim(),
                        );
                        if (!dialogContext.mounted) return;

                        if (result['success'] == true) {
                          Navigator.pop(dialogContext);
                          await fetchJobWorkData();
                          _message('Success', result['message']?.toString() ??
                              'Production Completed Successfully');
                        } else {
                          setDialogState(() => submitting = false);
                          _message('Complete Failed', result['message']?.toString() ??
                              'Unable to Complete Production', error: true);
                        }
                      } catch (e) {
                        if (dialogContext.mounted) {
                          setDialogState(() => submitting = false);
                        }
                        _message('Error', e.toString(), error: true);
                      }
                    },
              icon: const Icon(Icons.check),
              label: Text(submitting ? 'Submitting...' : 'Submit'),
            ),
          ],
        ),
      ),
    );

    qtyController.dispose();
    challanController.dispose();
    noteController.dispose();
  }

  Future<void> showIssueDialog(dynamic item) async {
    final noteController = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Raise Query / Problem'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: noteController,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Describe your problem...',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _message(
                'Info',
                'Raise Issue API is not available yet.',
                error: true,
              );
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    noteController.dispose();
  }

  Widget _dialogField(
    TextEditingController controller,
    String label, {
    bool number = false,
    IconData? icon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Container(
        width: 420,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xffE8EDF4)),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 46, color: Color(0xffA8B5C7)),
            SizedBox(height: 12),
            Text(
              'No Job Work Found',
              style: TextStyle(
                color: Color(0xff334155),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Try changing your search or status filter.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xff94A3B8), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;

  const _MenuItem({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 9),
        Text(title),
      ],
    );
  }
}
