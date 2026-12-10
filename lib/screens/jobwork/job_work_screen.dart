import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../services/jw_service.dart';
import '../../services/auth_service.dart';

class _JobWorkMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _JobWorkMenuItem({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 9),
        Text(title),
      ],
    );
  }
}

class JobWorkScreen extends StatefulWidget {

  final String? status;
  final bool todayOnly;

  const JobWorkScreen({
    super.key,
    this.status,
    this.todayOnly = false,
  });

  @override
  State<JobWorkScreen> createState() =>
      _JobWorkScreenState();
}

class _JobWorkScreenState
    extends State<JobWorkScreen> {

  // ================= LOADING =================

  bool isLoading = true;

  // ================= ALL DATA =================

  List<dynamic> jobWorkList = [];

  // ================= FILTER DATA =================

  List<dynamic> filteredList = [];

  int assignedCount = 0;
  int acceptedCount = 0;
  int processCount = 0;
  int completedCount = 0;

  // ================= SEARCH =================

  final TextEditingController
      searchController =
      TextEditingController();

  // ================= VENDOR CODE =================

  String vendorCode = "";
  String selectedStatus = "All";
  @override
  void initState() {
    super.initState();

    selectedStatus = widget.status ?? "All";

    loadVendorData();
  }

   // 👇 અહીં મૂકો

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ================= LOAD USER =================

  Future<void> loadVendorData() async {

    final user =
        await AuthService.getUser();

    vendorCode =
        user["partycode"] ?? "";

    fetchJobWorkData();
  }

  // ================= FETCH DATA =================

  Future<void> fetchJobWorkData() async {
  if (!mounted) return;

  setState(() {
    isLoading = true;
  });

  try {
    final data = await JobWorkService.getJobWorkList(vendorCode);

    if (!mounted) return;

    assignedCount = 0;
    acceptedCount = 0;
    processCount = 0;
    completedCount = 0;

    for (final item in data) {
      switch (item["status"].toString().toLowerCase().trim()) {
        case "assigned":
          assignedCount++;
          break;

        case "accepted":
          acceptedCount++;
          break;

        case "in process":
        case "partially completed":
          processCount++;
          break;

        case "completed":
          completedCount++;
          break;
      }
    }

    setState(() {
      jobWorkList = data;
      isLoading = false;
    });

    // Do not reset selectedStatus here.
    applyFilters();
  } catch (e) {
    if (!mounted) return;

    setState(() {
      isLoading = false;
    });

    Get.snackbar(
      "Error",
      "Unable to load Job Work: $e",
      backgroundColor: Colors.red,
      colorText: Colors.white,
    );
  }
}


Future<void> openDrawingPdf({
  required String pdfUrl,
  required String drawingNo,
}) async {
  if (pdfUrl.isEmpty) {
    Get.snackbar("Error", "PDF not available");
    return;
  }

  debugPrint("PDF URL => $pdfUrl");

  Get.dialog(
    const Center(child: CircularProgressIndicator()),
    barrierDismissible: false,
  );

  try {
    final dir = await getTemporaryDirectory();
    final filePath = "${dir.path}/$drawingNo.pdf";

    final response = await Dio().download(
      pdfUrl,
      filePath,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: true,
        validateStatus: (status) => true,
      ),
    );

    debugPrint("HTTP Status : ${response.statusCode}");
    debugPrint("Saved Path : $filePath");

    final file = File(filePath);

    debugPrint("Exists : ${await file.exists()}");

    if (await file.exists()) {
      debugPrint("Size : ${await file.length()}");
    }

    if (Get.isDialogOpen ?? false) {
      Get.back();
    }

    final result = await OpenFilex.open(filePath);

    debugPrint(
      "Open Result : ${result.type}  ${result.message}",
    );

    if (result.type != ResultType.done) {
      Get.snackbar(
        "Error",
        result.message,
      );
    }
  } on DioException catch (e) {
    if (Get.isDialogOpen ?? false) {
      Get.back();
    }

    debugPrint("STATUS : ${e.response?.statusCode}");
    debugPrint("BODY : ${e.response?.data}");

    Get.snackbar(
      "Download Failed",
      e.toString(),
    );
  } catch (e) {
    if (Get.isDialogOpen ?? false) {
      Get.back();
    }

    debugPrint(e.toString());

    Get.snackbar(
      "Error",
      e.toString(),
    );
  }
}
  // ================= SEARCH FILTER =================

  void searchJobWork(String value) {
  applyFilters();
}
  // ================= STATUS COLOR =================

  Color statusColor(String status) {

  switch (
      status.toLowerCase()) {

    case "assigned":
      return Colors.orange;

    case "accepted":
      return Colors.blue;

    case "in process":
      return Colors.purple;

    case "partially completed":
        return Colors.deepOrange;

    case "completed":
      return Colors.green;

    default:
      return Colors.grey;
  }
}

  // ==========================================================
  // MODERN JOB WORK SCREEN UI
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF4F7FC),
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        backgroundColor: const Color(0xff2563EB),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Job Work",
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: .2,
              ),
            ),
            Text(
              "Track production & material status",
              style: TextStyle(
                fontSize: 11,
                color: Colors.white70,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: fetchJobWorkData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xff2563EB),
              ),
            )
          : RefreshIndicator(
              color: const Color(0xff2563EB),
              onRefresh: fetchJobWorkData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  _buildOverviewCard(),
                  const SizedBox(height: 16),
                  _buildSearchField(),
                  const SizedBox(height: 12),
                  _buildStatusFilters(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          "Job Work Records",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xff172B4D),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xffE8F0FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "${filteredList.length} Records",
                          style: const TextStyle(
                            color: Color(0xff2457C5),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (filteredList.isEmpty)
                    _buildEmptyState()
                  else
                    ...filteredList.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildJobWorkCard(item),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildOverviewCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xff1D4ED8),
            Color(0xff3B82F6),
            Color(0xff60A5FA),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff2563EB).withValues(alpha: .20),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: Colors.white24,
                child: Icon(
                  Icons.precision_manufacturing_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "JOB WORK OVERVIEW",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Production Summary",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _overviewMetric(
                  "Total Jobs",
                  jobWorkList.length.toString(),
                  Icons.assignment_outlined,
                ),
              ),
              _overviewDivider(),
              Expanded(
                child: _overviewMetric(
                  "Assigned",
                  assignedCount.toString(),
                  Icons.assignment_turned_in_outlined,
                ),
              ),
              _overviewDivider(),
              Expanded(
                child: _overviewMetric(
                  "Accepted",
                  acceptedCount.toString(),
                  Icons.thumb_up_alt_outlined,
                ),
              ),
              _overviewDivider(),
              Expanded(
                child: _overviewMetric(
                  "Process",
                  processCount.toString(),
                  Icons.settings_suggest_outlined,
                ),
              ),
              _overviewDivider(),
              Expanded(
                child: _overviewMetric(
                  "Completed",
                  completedCount.toString(),
                  Icons.task_alt_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewMetric(String title, String count, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 17),
        const SizedBox(height: 5),
        Text(
          count,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _overviewDivider() {
    return Container(
      height: 40,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      color: Colors.white24,
    );
  }

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff1E3A8A).withValues(alpha: .045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: searchController,
        onChanged: searchJobWork,
        decoration: InputDecoration(
          hintText: "Search job no, item, drawing...",
          hintStyle: const TextStyle(
            color: Color(0xff94A3B8),
            fontSize: 12,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xff64748B),
            size: 21,
          ),
          suffixIcon: searchController.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    searchController.clear();
                    applyFilters();
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  Widget _buildStatusFilters() {
    const statuses = [
      "All",
      "assigned",
      "accepted",
      "in process",
      "partially completed",
      "completed",
    ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: statuses.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final status = statuses[index];
          final selected = selectedStatus.toLowerCase() ==
              status.toLowerCase();

          return ChoiceChip(
            label: Text(
              status == "All"
                  ? "All"
                  : status
                      .split(' ')
                      .map((word) =>
                          word[0].toUpperCase() + word.substring(1))
                      .join(' '),
            ),
            selected: selected,
            onSelected: (_) {
              setState(() {
                selectedStatus = status;
              });
              applyFilters();
            },
            showCheckmark: false,
            labelStyle: TextStyle(
              color: selected ? Colors.white : const Color(0xff475569),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
            selectedColor: const Color(0xff2563EB),
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected
                  ? const Color(0xff2563EB)
                  : const Color(0xffE2E8F0),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 7),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          );
        },
      ),
    );
  }

  Widget _buildJobWorkCard(dynamic item) {
    final jobNo = item["jobwork_no"]?.toString() ?? "-";
    final status = item["status"]?.toString() ?? "Unknown";
    final statusKey = status.toLowerCase().trim();
    final itemName = item["item_name"]?.toString() ?? "-";
    final itemCode = item["item_code"]?.toString() ?? "-";
    final drawingNo = item["drawing_no"]?.toString() ?? "-";
    final issueQty = double.tryParse(
          item["issue_qty"]?.toString() ?? "",
        ) ??
        0;
    final finishQty = double.tryParse(
          item["complete_qty"]?.toString() ?? "",
        ) ??
        0;
    final balanceQty = double.tryParse(
          item["pending_qty"]?.toString() ?? "",
        ) ??
        0;
    final progress = issueQty <= 0
        ? 0.0
        : (finishQty / issueQty).clamp(0.0, 1.0).toDouble();
    final color = statusColor(status);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xffE9EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff0F172A).withValues(alpha: .035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 13, 8, 11),
            child: Row(
              children: [
                Container(
                  height: 39,
                  width: 39,
                  decoration: BoxDecoration(
                    color: const Color(0xffEAF1FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.precision_manufacturing_outlined,
                    color: Color(0xff2563EB),
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        jobNo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xff172B4D),
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "Challan: ${item["challan_no"] ?? "-"}",
                        style: const TextStyle(
                          color: Color(0xff8492A6),
                          fontSize: 10,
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
                    color: color.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: Color(0xff64748B),
                    size: 21,
                  ),
                  onSelected: (value) {
                    switch (value) {
                      case "approve":
                        showApproveDialog(item);
                        break;
                      case "issue":
                        showIssueDialog(item);
                        break;
                      case "drawing":
                        openDrawingPdf(
                          pdfUrl: item["drawing_pdf"]?.toString() ?? "",
                          drawingNo: item["drawing_no"]?.toString() ?? "",
                        );
                        break;
                      case "dispatch":
                        showDispatchDialog(item);
                        break;
                    }
                  },
                  itemBuilder: (context) {
                    final menus = <PopupMenuEntry<String>>[];

                    if (statusKey == "assigned") {
                      menus.add(
                        const PopupMenuItem(
                          value: "approve",
                          child: _JobWorkMenuItem(
                            icon: Icons.check_circle_outline,
                            title: "Accept Job Work",
                            color: Colors.green,
                          ),
                        ),
                      );
                    }

                    menus.add(
                      const PopupMenuItem(
                        value: "issue",
                        child: _JobWorkMenuItem(
                          icon: Icons.report_problem_outlined,
                          title: "Raise Issue",
                          color: Colors.red,
                        ),
                      ),
                    );
                    menus.add(
                      const PopupMenuItem(
                        value: "drawing",
                        child: _JobWorkMenuItem(
                          icon: Icons.picture_as_pdf_outlined,
                          title: "Drawing PDF",
                          color: Colors.deepOrange,
                        ),
                      ),
                    );

                    if (statusKey == "accepted" ||
                        statusKey == "in process" ||
                        statusKey == "partially completed") {
                      menus.add(
                        const PopupMenuItem(
                          value: "dispatch",
                          child: _JobWorkMenuItem(
                            icon: Icons.local_shipping_outlined,
                            title: "Dispatch Material",
                            color: Colors.blue,
                          ),
                        ),
                      );
                    }

                    return menus;
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xffEEF2F7)),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  itemName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xff26364A),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.qr_code_2_rounded,
                      size: 13,
                      color: Color(0xff94A3B8),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        "Item: $itemCode",
                        style: const TextStyle(
                          color: Color(0xff8492A6),
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.draw_outlined,
                      size: 13,
                      color: Color(0xff94A3B8),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        "Drawing: $drawingNo",
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xff8492A6),
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    _quantityTile(
                      "ISSUE",
                      issueQty,
                      const Color(0xff2563EB),
                      const Color(0xffEFF6FF),
                    ),
                    const SizedBox(width: 7),
                    _quantityTile(
                      "FINISHED",
                      finishQty,
                      const Color(0xff059669),
                      const Color(0xffECFDF5),
                    ),
                    const SizedBox(width: 7),
                    _quantityTile(
                      "BALANCE",
                      balanceQty,
                      const Color(0xffD97706),
                      const Color(0xffFFFBEB),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: Color(0xff94A3B8),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        "Issue: ${item["issue_date"] ?? "-"}",
                        style: const TextStyle(
                          color: Color(0xff8492A6),
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Text(
                      "${(progress * 100).toStringAsFixed(0)}%",
                      style: const TextStyle(
                        color: Color(0xff2563EB),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: const Color(0xffEAF0F7),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress >= 1
                          ? const Color(0xff10B981)
                          : const Color(0xff3B82F6),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Expected Return: ${item["return_date"]?.toString() ?? "-"}",
                  style: const TextStyle(
                    color: Color(0xff8492A6),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 9),
                Align(
                  alignment: Alignment.centerLeft,
                  child: buildStatusActions(item),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quantityTile(
    String title,
    double value,
    Color foreground,
    Color background,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: foreground.withValues(alpha: .8),
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: .5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value.toStringAsFixed(value % 1 == 0 ? 0 : 2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xffE9EEF5)),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 42,
            color: Color(0xffA8B5C7),
          ),
          SizedBox(height: 10),
          Text(
            "No Job Work Found",
            style: TextStyle(
              color: Color(0xff334155),
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            "Try changing your search or status filter.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xff94A3B8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  void applyFilters() {
  List<dynamic> data = List.from(jobWorkList);

  // SEARCH FILTER
  final search = searchController.text.trim().toLowerCase();

  if (search.isNotEmpty) {
    data = data.where((item) {
      final jobNo = item["jobwork_no"]?.toString().toLowerCase() ?? "";
      final itemName = item["item_name"]?.toString().toLowerCase() ?? "";
      final drawingNo = item["drawing_no"]?.toString().toLowerCase() ?? "";

      return jobNo.contains(search) ||
          itemName.contains(search) ||
          drawingNo.contains(search);
    }).toList();
  }

  // STATUS FILTER
  if (selectedStatus.toLowerCase() != "all") {
    data = data.where((item) {
      final status = item["status"]?.toString().trim().toLowerCase() ?? "";

      return status == selectedStatus.trim().toLowerCase();
    }).toList();
  }

  // TODAY FILTER
  if (widget.todayOnly) {
    final now = DateTime.now();

    final todayDate =
        "${now.day.toString().padLeft(2, '0')}-${_month(now.month)}-${now.year}";

    data = data.where((item) {
      final issueDate = item["issue_date"]?.toString() ?? "";
      return issueDate.startsWith(todayDate);
    }).toList();
  }

  if (!mounted) return;

  setState(() {
    filteredList = data;
  });
}

String _month(int month){

  const months = [

    "Jan",
    "Feb",
    "Mar",
    "Apr",
    "May",
    "Jun",
    "Jul",
    "Aug",
    "Sep",
    "Oct",
    "Nov",
    "Dec"

  ];

  return months[month-1];

}
  void showApproveDialog(dynamic item) {

  final remarkController =
      TextEditingController();

  DateTime? returnDate;

  showDialog(
  context: context,
  builder: (context) {
    return StatefulBuilder(
      builder: (context, setDialogState) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  Container(
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color:
                          Colors.grey.shade300,
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const CircleAvatar(
                    radius: 32,
                    backgroundColor:
                        Color(0xffDCFCE7),
                    child: Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 40,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    "Accept Job Work",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    item["jobwork_no"]
                        .toString(),
                    style: const TextStyle(
                      color: Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 15),

                  InkWell(
                    onTap: () async {

                      final picked =
                          await showDatePicker(
                        context: context,
                        initialDate:
                            DateTime.now(),
                        firstDate:
                            DateTime.now(),
                        lastDate:
                            DateTime(2100),
                      );

                      if (picked != null) {
                        setDialogState(() {
                          returnDate =
                              picked;
                        });
                      }
                    },

                    child: Container(
                      width:
                          double.infinity,
                      padding:
                          const EdgeInsets.all(
                        15,
                      ),

                      decoration:
                          BoxDecoration(
                        color:
                            Colors.grey.shade100,
                        borderRadius:
                            BorderRadius.circular(
                          15,
                        ),
                      ),

                      child: Row(
                        children: [

                          const Icon(
                            Icons.calendar_month,
                            color:
                                Colors.blue,
                          ),

                          const SizedBox(
                            width: 10,
                          ),

                          Expanded(
                            child: Text(
                              returnDate ==
                                      null
                                  ? "Expected Return Date"
                                  : "${returnDate!.day}/${returnDate!.month}/${returnDate!.year}",
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width:
                        double.infinity,
                    height: 50,

                    child: ElevatedButton.icon(
                      icon: const Icon(
                        Icons.check,
                      ),

                      label: const Text(
                        "Accept Job Work",
                      ),

                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            Colors.green,
                        foregroundColor:
                            Colors.white,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(
                            15,
                          ),
                        ),
                      ),

                      onPressed: () async {

                        if (returnDate ==
                            null) {

                          Get.snackbar(
                            "Validation",
                            "Please select return date",
                          );

                          return;
                        }

                        try {

                          final result = await JobWorkService.approveJobWork(
                            issueId: int.tryParse(
                                  item["issue_id"].toString(),
                                ) ??
                                0,
                            remark: remarkController.text.trim(),
                            returnDate: returnDate!
                                .toIso8601String()
                                .split('T')
                                .first,
                          );

                          debugPrint("APPROVE RESULT => $result");

                          if (result["success"] == true) {

                            if (!mounted) return;

                            // ignore: use_build_context_synchronously
                            Navigator.pop(context);

                            await fetchJobWorkData();

                            Get.snackbar(
                              "Success",
                              result["message"]?.toString() ??
                                  "Job Work Accepted Successfully",
                              backgroundColor: Colors.green,
                              colorText: Colors.white,
                            );
                          } else {
                            Get.snackbar(
                              "Error",
                              result["message"]?.toString() ??
                                  "Job Work Accept Failed",
                              backgroundColor: Colors.red,
                              colorText: Colors.white,
                            );
                          }

                        } catch (e) {

                          Get.snackbar(
                            "Error",
                            e.toString(),
                            backgroundColor:
                                Colors.red,
                            colorText:
                                Colors.white,
                          );
                        }
                      },
                    ),
                  ),
                 ],
              ),
            ),
          ),
        );
      },
    );
  },
);
}

void showDispatchDialog(dynamic item) {
  final qtyController = TextEditingController();
  final challanController = TextEditingController();
  final vehicleController = TextEditingController();
  final driverController = TextEditingController();

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text("Dispatch Material"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Job Work : ${item["jobwork_no"]}",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: qtyController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: "Dispatch Qty",
                  hintText: "Enter quantity",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: challanController,
                decoration: const InputDecoration(
                  labelText: "Challan No",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: vehicleController,
                decoration: const InputDecoration(
                  labelText: "Vehicle No",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: driverController,
                decoration: const InputDecoration(
                  labelText: "Driver Name",
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),

          ElevatedButton(
            onPressed: () async {
              final issueId =
                  int.tryParse(item["issue_id"].toString()) ?? 0;

              final qty = qtyController.text.trim();
              final challanNo = challanController.text.trim();
              final vehicleNo = vehicleController.text.trim();
              final driverName = driverController.text.trim();

              debugPrint("========== DISPATCH SUBMIT ==========");
              debugPrint("Issue ID   : $issueId");
              debugPrint("Qty        : $qty");
              debugPrint("Challan    : $challanNo");
              debugPrint("Vehicle    : $vehicleNo");
              debugPrint("Driver     : $driverName");

              if (issueId <= 0) {
                Get.snackbar(
                  "Validation",
                  "Invalid Issue ID",
                );
                return;
              }

              if (qty.isEmpty) {
                Get.snackbar(
                  "Validation",
                  "Enter Dispatch Qty",
                );
                return;
              }

              final parsedQty = double.tryParse(qty);

              if (parsedQty == null || parsedQty <= 0) {
                Get.snackbar(
                  "Validation",
                  "Dispatch Qty must be greater than 0",
                );
                return;
              }

              if (challanNo.isEmpty) {
                Get.snackbar(
                  "Validation",
                  "Enter Challan No",
                );
                return;
              }

              try {
                final result =
                    await JobWorkService.dispatchJobWork(
                  issueId: issueId,
                  qty: qty,
                  challanNo: challanNo,
                  vehicleNo: vehicleNo,
                  driverName: driverName,
                );

                debugPrint("========== DISPATCH RESULT ==========");
                debugPrint("$result");

                final success = result["success"] == true;

                if (!context.mounted) return;

                if (success) {
                  Navigator.pop(context);

                  await fetchJobWorkData();

                  Get.snackbar(
                    "Success",
                    result["message"]?.toString() ??
                        "Material Dispatched Successfully",
                    backgroundColor: Colors.green,
                    colorText: Colors.white,
                  );
                } else {
                  Get.snackbar(
                    "Error",
                    result["message"]?.toString() ??
                        "Dispatch Failed",
                    backgroundColor: Colors.red,
                    colorText: Colors.white,
                  );
                }
              } catch (e) {
                debugPrint("DISPATCH ERROR => $e");

                Get.snackbar(
                  "Error",
                  e.toString(),
                  backgroundColor: Colors.red,
                  colorText: Colors.white,
                );
              }
            },
            child: const Text("Submit"),
          ),
        ],
      );
    },
  );
}

Widget summaryBox(
  String title,
  int count,
  String status,
) {
  return InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () {
      setState(() {
        selectedStatus = status;
      });
      applyFilters();
    },
    child: Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    ),
  );
}
Widget buildStatusActions(
  dynamic item,
) {

  final status =
      item["status"]
          .toString()
          .toLowerCase();

  if (status == "assigned") {

    return ActionChip(
      avatar: const Icon(
        Icons.check_circle,
        color: Colors.green,
        size: 18,
      ),
      label: const Text(
        "Accept Job Work",
      ),
      onPressed: () =>
          showApproveDialog(item),
    );
  }

  if (status == "accepted") {

    return ActionChip(
      avatar: const Icon(
        Icons.play_arrow,
        color: Colors.blue,
        size: 18,
      ),
      label: const Text(
        "Start Production",
      ),
      onPressed: () async {
        final issueId =
            int.tryParse(item["issue_id"].toString()) ?? 0;

        if (issueId <= 0) {
          Get.snackbar("Error", "Invalid Issue ID");
          return;
        }

        try {
          Get.snackbar(
            "Please Wait",
            "Starting Production...",
            snackPosition: SnackPosition.BOTTOM,
          );

          debugPrint("START PRODUCTION ISSUE ID: $issueId");

          final result = await JobWorkService.startJobWork(
            issueId: issueId,
          );

          debugPrint("START PRODUCTION RESULT: $result");

          if (result["success"] == true) {
            await fetchJobWorkData();

            Get.snackbar(
              "Success",
              result["message"]?.toString() ??
                  "Production Started Successfully",
              backgroundColor: Colors.green,
              colorText: Colors.white,
            );
          } else {
            Get.snackbar(
              "Start Failed",
              result["message"]?.toString() ??
                  "Unable to Start Production",
              backgroundColor: Colors.red,
              colorText: Colors.white,
            );
          }
        } catch (e) {
          debugPrint("START PRODUCTION ERROR: $e");

          Get.snackbar(
            "Error",
            e.toString(),
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
        }
      },
    );
  }

  if (status == "in process" ||
    status == "partially completed") {

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [

        ActionChip(
          avatar: const Icon(
            Icons.done_all,
            color: Colors.green,
            size: 18,
          ),
          label: Text(
            status == "partially completed"
                ? "Add Finish Qty"
                : "Complete",
          ),
          onPressed: () {
            showCompleteDialog(item);
          },
        ),

        ActionChip(
          avatar: const Icon(
            Icons.local_shipping,
            color: Colors.orange,
            size: 18,
          ),
          label: const Text(
            "Dispatch",
          ),
          onPressed: () =>
              showDispatchDialog(
            item,
          ),
        ),
      ],
    );
  }

  if (status == "completed") {

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius:
            BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize:
            MainAxisSize.min,
        children: [

          Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 18,
          ),

          SizedBox(width: 6),

          Text(
            "Completed",
            style: TextStyle(
              color: Colors.green,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  return const SizedBox();
}

void showCompleteDialog(dynamic item) {
  final qtyController = TextEditingController();
  final challanController = TextEditingController();
  final noteController = TextEditingController();

  bool isSubmitting = false;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 10),
                Text("Complete Production"),
              ],
            ),

            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Job Work: ${item["jobwork_no"]}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: qtyController,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: "Finish Qty",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.production_quantity_limits),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller: challanController,
                    decoration: const InputDecoration(
                      labelText: "Challan No",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.receipt_long),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextField(
                    controller: noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: "Remarks",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
                ],
              ),
            ),

            actions: [
              TextButton(
                onPressed: isSubmitting
                    ? null
                    : () => Navigator.pop(dialogContext),
                child: const Text("Cancel"),
              ),

              ElevatedButton.icon(
                icon: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check),

                label: Text(
                  isSubmitting ? "Submitting..." : "Submit",
                ),

                onPressed: isSubmitting
                    ? null
                    : () async {
                        final issueId = int.tryParse(
                          item["issue_id"].toString(),
                        ) ?? 0;

                        final qty = qtyController.text.trim();
                        final challan =
                            challanController.text.trim();

                        final parsedQty = double.tryParse(qty);

                        if (issueId <= 0) {
                          Get.snackbar("Error", "Invalid Issue ID");
                          return;
                        }

                        if (parsedQty == null || parsedQty <= 0) {
                          Get.snackbar(
                            "Validation",
                            "Enter valid Finish Qty",
                          );
                          return;
                        }

                        setDialogState(() {
                          isSubmitting = true;
                        });

                        try {
                          debugPrint("========== COMPLETE JOBWORK ==========");
                          debugPrint("Issue ID: $issueId");
                          debugPrint("Finish Qty: $qty");
                          debugPrint("Challan: $challan");

                          final result =
                              await JobWorkService.completeJobWork(
                            issueId: issueId,
                            finishQty: qty,
                            challanNo: challan,
                            remarks: noteController.text.trim(),
                          );

                          debugPrint("COMPLETE RESULT: $result");

                          if (!dialogContext.mounted) {
                            return;
                          }

                          if (result["success"] == true) {
                            Navigator.pop(dialogContext);

                            await fetchJobWorkData();

                            Get.snackbar(
                              "Success",
                              result["message"]?.toString() ??
                                  "Production Completed Successfully",
                              backgroundColor: Colors.green,
                              colorText: Colors.white,
                            );
                          } else {
                            setDialogState(() {
                              isSubmitting = false;
                            });

                            Get.snackbar(
                              "Complete Failed",
                              result["message"]?.toString() ??
                                  "Unable to Complete Production",
                              backgroundColor: Colors.red,
                              colorText: Colors.white,
                            );
                          }
                        } catch (e) {
                          debugPrint("COMPLETE ERROR: $e");

                          setDialogState(() {
                            isSubmitting = false;
                          });

                          Get.snackbar(
                            "Error",
                            e.toString(),
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      },
              ),
            ],
          );
        },
      );
    },
  ).then((_) {
    qtyController.dispose();
    challanController.dispose();
    noteController.dispose();
  });
}
void showIssueDialog(dynamic item) {

  final noteController =
      TextEditingController();

  showDialog(
    context: context,
    builder: (_) => AlertDialog(

      title: const Text(
        "Raise Query / Problem",
      ),

      content: TextField(
        controller: noteController,
        maxLines: 5,
        decoration: const InputDecoration(
          hintText:
              "Describe your problem...",
          border:
              OutlineInputBorder(),
        ),
      ),

      actions: [

        TextButton(
          onPressed: () =>
              Navigator.pop(context),
          child: const Text("Cancel"),
        ),

        ElevatedButton(
          onPressed: () async {

            // Backend API currently has no /jobworks/issue endpoint.
            // Keep the dialog, but do not call the removed old API.
            Navigator.pop(context);

            Get.snackbar(
              "Info",
              "Raise Issue API is not available yet.",
              backgroundColor: Colors.orange,
              colorText: Colors.white,
            );
          },
          child: const Text(
            "Submit",
          ),
        ),
      ],
    ),
  );
}
}