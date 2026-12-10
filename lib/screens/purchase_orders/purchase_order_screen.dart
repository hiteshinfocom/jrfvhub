import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../services/po_service.dart';
import '../../services/auth_service.dart';

class PurchaseOrderScreen extends StatefulWidget {

  final String? status;
  final bool todayOnly;

  const PurchaseOrderScreen({
    super.key,
    this.status,
    this.todayOnly = false,
  });

  @override
  State<PurchaseOrderScreen> createState() =>
      _PurchaseOrderScreenState();
}

class _PurchaseOrderScreenState
    extends State<PurchaseOrderScreen> {

  // ================= LOADING =================

  bool isLoading = true;

  // ================= ALL DATA =================

  List<dynamic> poList = [];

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

    fetchPurchaseData();
  }

  // ================= FETCH DATA =================

  Future<void> fetchPurchaseData() async {
  if (!mounted) return;

  setState(() {
    isLoading = true;
  });

  try {
    final data = await PurchaseOrderService.getPurchaseOrders(
      vendorCode,
    );

    if (!mounted) return;

    assignedCount = 0;
    acceptedCount = 0;
    processCount = 0;
    completedCount = 0;

    for (final item in data) {
      switch ((item["status"] ?? "").toString().toLowerCase().trim()) {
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
      poList = data;
      isLoading = false;
    });

    // Current search and selected status remain unchanged.
    applyFilters();

  } catch (e) {
    if (!mounted) return;

    setState(() {
      isLoading = false;
    });

    Get.snackbar("Error", e.toString());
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

  void searchPO(String value) {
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

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xff1E40AF);
    const blue = Color(0xff2563EB);

    return Scaffold(
      backgroundColor: const Color(0xffF4F7FC),
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Purchase Orders",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              "Track order status and production",
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [blue, navy],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: isLoading ? null : fetchPurchaseData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildPoOverview(),
            _buildPoSearch(),
            _buildPoStatusFilters(),
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: blue),
                    )
                  : filteredList.isEmpty
                      ? _buildPoEmptyState()
                      : RefreshIndicator(
                          onRefresh: fetchPurchaseData,
                          color: blue,
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
                            itemCount: filteredList.length,
                            itemBuilder: (context, index) {
                              final item = filteredList[index];
                              return _buildPurchaseOrderCard(item);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPoOverview() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff2563EB), Color(0xff1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff2563EB).withValues(alpha: .18),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Purchase Order Overview",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Your order activity",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "${filteredList.length}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    "Showing",
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              _poMetric("Assigned", assignedCount, "assigned"),
              _poMetric("Accepted", acceptedCount, "accepted"),
              _poMetric("Process", processCount, "in process"),
              _poMetric("Completed", completedCount, "completed"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _poMetric(String label, int count, String status) {
    final active = selectedStatus.toLowerCase() == status.toLowerCase();
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          setState(() => selectedStatus = active ? "All" : status);
          applyFilters();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
          decoration: BoxDecoration(
            color: active ? Colors.white.withValues(alpha: .22) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Text(
                "$count",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 9.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPoSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 1, 12, 8),
      child: TextField(
        controller: searchController,
        onChanged: searchPO,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          hintText: "Search PO no, item, drawing...",
          hintStyle: TextStyle(color: Colors.blueGrey.shade300, fontSize: 12),
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: searchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: "Clear search",
                  onPressed: () {
                    searchController.clear();
                    applyFilters();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: const Color(0xffE4EAF3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xff93B4F8)),
          ),
        ),
      ),
    );
  }

  Widget _buildPoStatusFilters() {
    const filters = [
      ("All", "All"),
      ("Assigned", "assigned"),
      ("Accepted", "accepted"),
      ("In Process", "in process"),
      ("Partial", "partially completed"),
      ("Completed", "completed"),
    ];

    return SizedBox(
      height: 43,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final label = filters[index].$1;
          final value = filters[index].$2;
          final selected = selectedStatus.toLowerCase() == value.toLowerCase();
          final color = value == "All" ? const Color(0xff2563EB) : statusColor(value);
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            onSelected: (_) {
              setState(() => selectedStatus = value);
              applyFilters();
            },
            showCheckmark: false,
            labelStyle: TextStyle(
              color: selected ? Colors.white : const Color(0xff526176),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            selectedColor: color,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected ? color : const Color(0xffE4EAF3),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 0),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          );
        },
      ),
    );
  }

  Widget _buildPoEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 75),
        Icon(Icons.inbox_rounded, size: 58, color: Colors.blueGrey.shade200),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            "No Purchase Orders Found",
            style: TextStyle(
              color: Color(0xff334155),
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Center(
          child: Text(
            "Try changing the search or status filter",
            style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: TextButton.icon(
            onPressed: () {
              searchController.clear();
              setState(() => selectedStatus = "All");
              applyFilters();
            },
            icon: const Icon(Icons.filter_alt_off_rounded, size: 17),
            label: const Text("Clear Filters"),
          ),
        ),
      ],
    );
  }

  Widget _buildPurchaseOrderCard(dynamic item) {
    final status = (item["status"] ?? "Unknown").toString();
    final color = statusColor(status);
    final issueQty = double.tryParse("${item["issue_qty"] ?? 0}") ?? 0;
    final completeQty = double.tryParse("${item["complete_qty"] ?? 0}") ?? 0;
    final progress = issueQty <= 0 ? 0.0 : (completeQty / issueQty).clamp(0.0, 1.0).toDouble();
    final poNo = (item["po_no"] ?? "-").toString();
    final challan = (item["challan_no"] ?? "-").toString();
    final drawingNo = (item["drawing_no"] ?? "").toString();

    return Container(
      margin: const EdgeInsets.only(top: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffE9EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff1E293B).withValues(alpha: .035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 8, 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xffEFF6FF),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.receipt_outlined,
                    color: Color(0xff2563EB),
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poNo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xff172B4D),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "Challan: $challan",
                        style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade400),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert_rounded, color: Color(0xff64748B), size: 20),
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
                          pdfUrl: (item["drawing_pdf"] ?? "").toString(),
                          drawingNo: drawingNo.isEmpty ? "drawing" : drawingNo,
                        );
                        break;
                      case "dispatch":
                        showDispatchDialog(item);
                        break;
                    }
                  },
                  itemBuilder: (context) {
                    final menus = <PopupMenuEntry<String>>[];
                    final normalized = status.toLowerCase();
                    if (normalized == "assigned") {
                      menus.add(const PopupMenuItem(
                        value: "approve",
                        child: _PoMenuLabel(
                          icon: Icons.check_circle_outline,
                          color: Colors.green,
                          text: "Accept PO",
                        ),
                      ));
                    }
                    menus.add(const PopupMenuItem(
                      value: "issue",
                      child: _PoMenuLabel(
                        icon: Icons.report_problem_outlined,
                        color: Colors.deepOrange,
                        text: "Raise Issue",
                      ),
                    ));
                    menus.add(const PopupMenuItem(
                      value: "drawing",
                      child: _PoMenuLabel(
                        icon: Icons.picture_as_pdf_outlined,
                        color: Colors.red,
                        text: "Drawing PDF",
                      ),
                    ));
                    if (normalized == "accepted" ||
                        normalized == "in process" ||
                        normalized == "partially completed") {
                      menus.add(const PopupMenuItem(
                        value: "dispatch",
                        child: _PoMenuLabel(
                          icon: Icons.local_shipping_outlined,
                          color: Colors.blue,
                          text: "Dispatch Material",
                        ),
                      ));
                    }
                    return menus;
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xffEEF2F7)),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (item["item_name"] ?? "-").toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xff26364A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    _poSmallInfo("Item Code", (item["item_code"] ?? "-").toString()),
                    _poSmallInfo("Drawing", drawingNo.isEmpty ? "-" : drawingNo),
                    _poSmallInfo("Rev", (item["revision"] ?? "-").toString()),
                  ],
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    _poQtyTile("Issued", item["issue_qty"] ?? 0, const Color(0xff2563EB)),
                    const SizedBox(width: 7),
                    _poQtyTile("Finished", item["complete_qty"] ?? 0, const Color(0xff16A34A)),
                    const SizedBox(width: 7),
                    _poQtyTile("Balance", item["pending_qty"] ?? 0, const Color(0xffEA580C)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 13, color: Colors.blueGrey.shade400),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        "Issue: ${(item["issue_date"] ?? "-").toString()}",
                        style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade500),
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
                    minHeight: 6,
                    backgroundColor: const Color(0xffEDF1F7),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress >= 1 ? const Color(0xff16A34A) : const Color(0xff3B82F6),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Icon(Icons.event_available_outlined, size: 13, color: Colors.blueGrey.shade400),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        "Return: ${(item["return_date"] ?? "-").toString()}",
                        style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade500),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                buildStatusActions(item),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _poSmallInfo(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text("$label: ", style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade400)),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 130),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: Color(0xff526176), fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _poQtyTile(String label, dynamic value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .065),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: .10)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 9, color: color.withValues(alpha: .85), fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 3),
            Text(
              "$value",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, color: color, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  void applyFilters() {

  List<dynamic> data = List.from(poList);

  // Search

  if(searchController.text.isNotEmpty){

    final search =
        searchController.text
        .toLowerCase();

    data = data.where((item){

      return item["po_no"]
          .toString()
          .toLowerCase()
          .contains(search)

      ||

      item["item_name"]
          .toString()
          .toLowerCase()
          .contains(search)

      ||

      item["drawing_no"]
          .toString()
          .toLowerCase()
          .contains(search);

    }).toList();
  }

  // Status

  if(selectedStatus != "All"){

    data = data.where((item){

      return item["status"]
          .toString()
          .trim()
          .toLowerCase()

      ==

      selectedStatus
          .trim()
          .toLowerCase();

    }).toList();
  }

  // Today

  if(widget.todayOnly){

    final today =
        DateTime.now();

    final todayDate =

        "${today.day.toString().padLeft(2,'0')}-"
        "${_month(today.month)}-"
        "${today.year}";

    data = data.where((item){

      return item["issue_date"]
          .toString()
          .startsWith(todayDate);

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

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {

      return StatefulBuilder(
        builder: (context, setDialogState) {

          return Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom:
                  MediaQuery.of(context)
                      .viewInsets
                      .bottom +
                  20,
            ),

            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.vertical(
                top: Radius.circular(25),
              ),
            ),

            child: SingleChildScrollView(
              child: Column(
                mainAxisSize:
                    MainAxisSize.min,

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
                    "Accept PO",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    item["po_no"]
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
                        "Accept PO",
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

                          final result =
                              await PurchaseOrderService.approvePurchaseOrder(
                            issueId: int.tryParse(
                                  item["issue_id"].toString(),
                                ) ??
                                0,
                            remark: remarkController.text,
                            returnDate: returnDate!
                                .toIso8601String()
                                .split('T')
                                .first,
                          );

                          if (result["success"] != true) {
                            throw Exception(
                              result["message"] ??
                                  "Purchase Order Accept Failed",
                            );
                          }

                          Navigator.pop(
                              context);

                          await fetchPurchaseData();

                          Get.snackbar(
                            "Success",
                            "Purchase Order Accepted Successfully",
                            backgroundColor:
                                Colors.green,
                            colorText:
                                Colors.white,
                          );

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
                "PO No : ${item["po_no"] ?? "-"}",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text("Finish Qty : ${item["complete_qty"] ?? 0}"),
              const SizedBox(height: 12),
              TextField(
                controller: qtyController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: "Dispatch Qty",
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
              final qty = qtyController.text.trim();
              final challan = challanController.text.trim();

              if (qty.isEmpty) {
                Get.snackbar("Validation", "Enter Dispatch Qty");
                return;
              }

              if ((double.tryParse(qty) ?? 0) <= 0) {
                Get.snackbar("Validation", "Enter valid Dispatch Qty");
                return;
              }

              if (challan.isEmpty) {
                Get.snackbar("Validation", "Enter Challan No");
                return;
              }

              final result =
                  await PurchaseOrderService.dispatchPurchaseOrder(
                issueId: int.tryParse(
                      item["issue_id"].toString(),
                    ) ??
                    0,
                qty: qty,
                challanNo: challan,
                vehicleNo: vehicleController.text.trim(),
                driverName: driverController.text.trim(),
              );

              if (result["success"] == true) {
                Navigator.pop(context);
                await fetchPurchaseData();

                Get.snackbar(
                  "Success",
                  result["message"] ??
                      "Material Dispatched Successfully",
                  backgroundColor: Colors.green,
                  colorText: Colors.white,
                );
              } else {
                Get.snackbar(
                  "Error",
                  result["message"] ?? "Dispatch Failed",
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

  // ================= TEXT BOX =================


  static Widget tableHeader(
  String text,
) {
  return Padding(
    padding: EdgeInsets.all(8),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    ),
  );
}

static Widget tableValue(
  String text,
) {
  return Padding(
    padding: EdgeInsets.all(8),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 12,
      ),
    ),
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
        "Accept Purchase Order",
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

        final result =
            await PurchaseOrderService.startPurchaseOrder(
          issueId: int.tryParse(
                item["issue_id"].toString(),
              ) ??
              0,
        );

        if (result["success"] == true) {

          await fetchPurchaseData();

          Get.snackbar(
            "Success",
            result["message"],
            backgroundColor:
                Colors.green,
            colorText:
                Colors.white,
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
        color: Colors.green
            .withOpacity(0.1),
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

  final qtyController =
      TextEditingController();

  final noteController =
      TextEditingController();

  showDialog(
    context: context,
    builder: (_) => AlertDialog(

      title: const Text(
        "Complete Production",
      ),

      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            const SizedBox(height: 10),

            TextField(
              controller: qtyController,
              keyboardType:
                  TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Finish Qty",
              ),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Remarks",
              ),
            ),
          ],
        ),
      ),

      actions: [

        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text("Cancel"),
        ),

        ElevatedButton(
          onPressed: () async {

            final result =
                await PurchaseOrderService.completePurchaseOrder(
              issueId: int.tryParse(
                    item["issue_id"].toString(),
                  ) ??
                  0,
              finishQty: qtyController.text,
              challanNo: '',
              remarks: noteController.text,
            );

            if (result["success"] == true) {

              Navigator.pop(context);

              await fetchPurchaseData();

              Get.snackbar(
                "Success",
                result["message"],
                backgroundColor:
                    Colors.green,
                colorText:
                    Colors.white,
              );
            }
          },
          child: const Text(
            "Submit",
          ),
        ),
      ],
    ),
  );
}
void showIssueDialog(dynamic item) {
  final noteController = TextEditingController();

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text("Raise Query / Problem"),
      content: TextField(
        controller: noteController,
        maxLines: 5,
        decoration: const InputDecoration(
          hintText: "Describe your problem...",
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: () async {
            if (noteController.text.trim().isEmpty) {
              Get.snackbar(
                "Validation",
                "Please describe your problem",
              );
              return;
            }

            Navigator.pop(context);

            Get.snackbar(
              "Info",
              "Raise Issue API is not available yet.",
              backgroundColor: Colors.orange,
              colorText: Colors.white,
            );
          },
          child: const Text("Submit"),
        ),
      ],
    ),
  );
}
}

class _PoMenuLabel extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _PoMenuLabel({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 9),
        Text(text),
      ],
    );
  }
}
