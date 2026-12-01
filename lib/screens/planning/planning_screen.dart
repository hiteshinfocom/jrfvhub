import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';

import '../../dialogs/accept_dialog.dart';
import '../../models/planning_model.dart';
import '../../services/planning_service.dart';
import '../../widgets/planning_card.dart';

class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  // ==========================================================
  // CONTROLLERS
  // ==========================================================

  final TextEditingController searchController =
      TextEditingController();

  // ==========================================================
  // DATA
  // ==========================================================

  List<PlanningModel> planningList = [];

  List<PlanningModel> filteredList = [];

  // ==========================================================
  // FILTERS
  // ==========================================================

  String selectedStatus = 'All';
  String selectedMonth = 'All';
  String selectedWeek = 'All';

  // ==========================================================
  // STATES
  // ==========================================================

  bool loading = true;
  bool filterLoading = false;

  // ==========================================================
  // STATUS OPTIONS
  // ==========================================================

  final List<String> statusOptions = [
    'All',
    'Pending',
    'Accept',
    'Reject',
  ];

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    searchController.addListener(_onSearchChanged);

    loadPlanning();
  }

  // ==========================================================
  // LOAD PLANNING
  // ==========================================================

  Future<void> loadPlanning() async {
    if (!mounted) return;

    setState(() {
      loading = planningList.isEmpty;
      filterLoading = planningList.isNotEmpty;
    });

    try {
      final data = await PlanningService.getPlanning(
        search: searchController.text.trim(),
        status: selectedStatus,
        month: selectedMonth == 'All'
            ? ''
            : selectedMonth,
        week: selectedWeek == 'All'
            ? ''
            : selectedWeek,
      );

      if (!mounted) return;

      setState(() {
        planningList = data;
        filteredList = data;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          filterLoading = false;
        });
      }
    }
  }

  // ==========================================================
  // SEARCH
  // ==========================================================

  void _onSearchChanged() {
    _applyFilters();
  }

  void _applyFilters() {
  final keyword = searchController.text.trim().toLowerCase();

  if (keyword.isEmpty) {
    setState(() {
      filteredList = planningList;
    });
    return;
  }

  setState(() {
    filteredList = planningList.where((item) {
      return item.drawingNo.toLowerCase().contains(keyword) ||
          item.itemDesc.toLowerCase().contains(keyword) ||
          item.drawingVersion.toLowerCase().contains(keyword) ||
          item.vendorName.toLowerCase().contains(keyword) ||
          item.departmentProcess.toLowerCase().contains(keyword) ||
          item.vendorStatus.toLowerCase().contains(keyword);
    }).toList();
  });
}

  // ==========================================================
  // STATUS CHANGE
  // ==========================================================

  Future<void> onStatusChanged(String? value) async {
    if (value == null) return;

    setState(() {
      selectedStatus = value;
    });

    await loadPlanning();
  }

  // ==========================================================
  // MONTH CHANGE
  // ==========================================================

  Future<void> onMonthChanged(String? value) async {
    if (value == null) return;

    setState(() {
      selectedMonth = value;

      // Month changes => reset week
      selectedWeek = 'All';
    });

    await loadPlanning();
  }

  // ==========================================================
  // WEEK CHANGE
  // ==========================================================

  Future<void> onWeekChanged(String? value) async {
    if (value == null) return;

    setState(() {
      selectedWeek = value;
    });

    await loadPlanning();
  }

  // ==========================================================
  // CLEAR FILTERS
  // ==========================================================

  Future<void> clearFilters() async {
    searchController.clear();

    setState(() {
      selectedStatus = 'All';
      selectedMonth = 'All';
      selectedWeek = 'All';
    });

    await loadPlanning();
  }

  // ==========================================================
  // GET MONTH OPTIONS
  // ==========================================================

  List<String> get monthOptions {
    final values = <String>{};

    for (final item in planningList) {
      final value = item.monthOfPlanning.trim();

      if (value.isNotEmpty) {
        values.add(value);
      }
    }

    final list = values.toList();

    list.sort((a, b) {
      try {
        return DateTime.parse(a)
            .compareTo(DateTime.parse(b));
      } catch (_) {
        return a.compareTo(b);
      }
    });

    return [
      'All',
      ...list,
    ];
  }

  // ==========================================================
  // GET WEEK OPTIONS
  // ==========================================================

  List<String> get weekOptions {
    final values = <String>{};

    for (final item in planningList) {
      // If month selected, only show weeks of that month.
      if (selectedMonth != 'All' &&
          item.monthOfPlanning.trim() !=
              selectedMonth.trim()) {
        continue;
      }

      final value = item.weekOfPlanning.trim();

      if (value.isNotEmpty) {
        values.add(value);
      }
    }

    final list = values.toList();

    list.sort((a, b) {
      final aNumber =
          int.tryParse(
                RegExp(r'\d+')
                    .firstMatch(a)
                    ?.group(0) ??
                    '',
              ) ??
              9999;

      final bNumber =
          int.tryParse(
                RegExp(r'\d+')
                    .firstMatch(b)
                    ?.group(0) ??
                    '',
              ) ??
              9999;

      if (aNumber != bNumber) {
        return aNumber.compareTo(bNumber);
      }

      return a.compareTo(b);
    });

    return [
      'All',
      ...list,
    ];
  }

  // ==========================================================
  // MONTH DISPLAY
  // ==========================================================

  String displayMonth(String value) {
    if (value == 'All') {
      return 'All Months';
    }

    try {
      return DateFormat(
        'MMM yyyy',
      ).format(
        DateTime.parse(value),
      );
    } catch (_) {
      return value;
    }
  }

  // ==========================================================
  // MESSAGE DIALOG
  // ==========================================================

  void showMessageDialog({
    required String message,
    required bool success,
  }) {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(
                success
                    ? Icons.check_circle
                    : Icons.error,
                color: success
                    ? Colors.green
                    : Colors.red,
              ),
              const SizedBox(width: 10),
              Text(
                success
                    ? "Success"
                    : "સૂચના",
              ),
            ],
          ),
          content: Text(
            message,
            style: const TextStyle(
              fontSize: 16,
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text("બરાબર"),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // DOWNLOAD EXCEL
  // ==========================================================

  Future<void> downloadExcel() async {
    try {
      await PlanningService.downloadExcel();

      if (!mounted) return;

      showMessageDialog(
        success: true,
        message:
            "Planning Excel downloaded successfully.",
      );
    } catch (e) {
      if (!mounted) return;

      showMessageDialog(
        success: false,
        message: e.toString(),
      );
    }
  }

  // ==========================================================
  // ACCEPT PLANNING
  // ==========================================================

  Future<void> acceptPlanning(PlanningModel planning) async {
  // Company material cannot be accepted by vendor.
  if (!planning.isVendorDepartment) {
    showMessageDialog(
      success: false,
      message: 'Company material planning cannot be accepted by vendor.',
    );
    return;
  }

  if (!planning.isPending) {
    showMessageDialog(
      success: false,
      message: 'Only pending vendor planning can be accepted.',
    );
    return;
  }

  if (planning.weekStartDate == null ||
      planning.weekEndDate == null) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Planning Week Not Found'),
      ),
    );

    return;
  }

  final acceptResult = await AcceptDialog.show(
    context: context,
    weekStartDate: planning.weekStartDate!,
    weekEndDate: planning.weekEndDate!,
  );

  if (acceptResult == null) return;

  final result = await PlanningService.acceptPlanning(
    planningId: planning.id,
    completionDate: DateFormat('yyyy-MM-dd').format(
      acceptResult.date,
    ),
    reason: acceptResult.reason,
    isExtended: acceptResult.isExtended,
  );

  if (!mounted) return;

  showMessageDialog(
    message: result['message']?.toString() ?? '',
    success: result['success'] == true,
  );

  if (result['success'] == true) {
    await loadPlanning();
  }
}

  // ==========================================================
  // REJECT PLANNING
  // ==========================================================

  Future<void> rejectPlanning(PlanningModel planning) async {
  // Company material cannot be rejected by vendor.
  if (!planning.isVendorDepartment) {
    showMessageDialog(
      success: false,
      message: 'Company material planning cannot be rejected by vendor.',
    );
    return;
  }

  if (!planning.isPending) {
    showMessageDialog(
      success: false,
      message: 'Only pending vendor planning can be rejected.',
    );
    return;
  }

  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Reject Planning'),
        content: const Text(
          'Are you sure you want to reject this planning?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text(
              'Reject',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      );
    },
  );

  if (confirm != true) return;

  final result = await PlanningService.rejectPlanning(
    planningId: planning.id,
  );

  if (!mounted) return;

  showMessageDialog(
    message: result['message']?.toString() ?? '',
    success: result['success'] == true,
  );

  if (result['success'] == true) {
    await loadPlanning();
  }
}

  // ==========================================================
  // COMPACT FILTER BAR + FILTER BOTTOM SHEET
  // ==========================================================

  Future<void> showFilterSheet() async {
    String tempStatus = selectedStatus;
    String tempMonth = selectedMonth;
    String tempWeek = selectedWeek;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            Widget filterField({
              required String label,
              required String value,
              required List<String> options,
              required ValueChanged<String?> onChanged,
              String Function(String)? displayText,
            }) {
              return DropdownButtonFormField<String>(
                initialValue: options.contains(value) ? value : options.first,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: label,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: options.map((option) {
                  return DropdownMenuItem<String>(
                    value: option,
                    child: Text(
                      displayText?.call(option) ?? option,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  );
                }).toList(),
                onChanged: onChanged,
              );
            }

            final availableWeeks = <String>{
              'All',
              ...planningList
                  .where((item) =>
                      tempMonth == 'All' ||
                      item.monthOfPlanning.trim() == tempMonth.trim())
                  .map((item) => item.weekOfPlanning.trim())
                  .where((week) => week.isNotEmpty),
            }.toList()
              ..sort((a, b) {
                if (a == 'All') return -1;
                if (b == 'All') return 1;
                final an = int.tryParse(
                      RegExp(r'\d+').firstMatch(a)?.group(0) ?? '',
                    ) ??
                    9999;
                final bn = int.tryParse(
                      RegExp(r'\d+').firstMatch(b)?.group(0) ?? '',
                    ) ??
                    9999;
                return an.compareTo(bn);
              });

            return SafeArea(
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  16 + MediaQuery.of(context).viewInsets.bottom,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Planning Filters',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            sheetSetState(() {
                              tempStatus = 'All';
                              tempMonth = 'All';
                              tempWeek = 'All';
                            });
                          },
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    filterField(
                      label: 'Status',
                      value: tempStatus,
                      options: statusOptions,
                      onChanged: (value) {
                        if (value != null) {
                          sheetSetState(() => tempStatus = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    filterField(
                      label: 'Month',
                      value: tempMonth,
                      options: monthOptions,
                      displayText: displayMonth,
                      onChanged: (value) {
                        if (value != null) {
                          sheetSetState(() {
                            tempMonth = value;
                            tempWeek = 'All';
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    filterField(
                      label: 'Week',
                      value: tempWeek,
                      options: availableWeeks,
                      onChanged: (value) {
                        if (value != null) {
                          sheetSetState(() => tempWeek = value);
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              clearFilters();
                            },
                            child: const Text('Clear all'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1769AA),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                selectedStatus = tempStatus;
                                selectedMonth = tempMonth;
                                selectedWeek = tempWeek;
                              });
                              Navigator.pop(sheetContext);
                              loadPlanning();
                            },
                            child: const Text('Apply Filters'),
                          ),
                        ),
                      ],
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

  Widget buildFilters() {
    final activeFilters = <String>[];
    if (selectedStatus != 'All') activeFilters.add(selectedStatus);
    if (selectedMonth != 'All') activeFilters.add(displayMonth(selectedMonth));
    if (selectedWeek != 'All') activeFilters.add(selectedWeek);

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 3),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: showFilterSheet,
            icon: const Icon(Icons.tune_rounded, size: 17),
            label: Text(
              activeFilters.isEmpty
                  ? 'Filters'
                  : 'Filters (${activeFilters.length})',
              style: const TextStyle(fontSize: 12),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF245B87),
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 7,
              ),
              minimumSize: const Size(0, 34),
              side: BorderSide(color: Colors.blueGrey.shade100),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: activeFilters.isEmpty
                ? Text(
                    'Status · Month · Week',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: activeFilters
                          .map(
                            (filter) => Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: Chip(
                                label: Text(
                                  filter,
                                  style: const TextStyle(fontSize: 10),
                                ),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
          ),
          if (activeFilters.isNotEmpty)
            IconButton(
              tooltip: 'Clear filters',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 32,
              ),
              padding: EdgeInsets.zero,
              onPressed: clearFilters,
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
        ],
      ),
    );
  }

  // ==========================================================
  // BUILD BODY
  // ==========================================================

  Widget buildBody() {
    if (loading) {
      return const Center(
        child:
            CircularProgressIndicator(),
      );
    }

    if (filteredList.isEmpty) {
      return RefreshIndicator(
        onRefresh: loadPlanning,
        child: ListView(
          physics:
              const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 100),
            Center(
              child: Text(
                "No Planning Found",
                style: TextStyle(
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadPlanning,
      child: ListView.builder(
        padding:
            const EdgeInsets.only(
          bottom: 20,
        ),
        itemCount:
            filteredList.length,
        itemBuilder:
            (context, index) {
          final planning =
              filteredList[index];

          return PlanningCard(
          planning: planning,

          onPdf: () async {
            if (planning.drawingPdf.isEmpty) {
              Get.snackbar(
                'Error',
                'Drawing PDF Not Available',
              );
              return;
            }

            await PlanningService.openDrawingPdf(
              pdfUrl: planning.drawingPdf,
              drawingNo: planning.drawingNo,
            );
          },

          onAccept: planning.isVendorDepartment && planning.isPending
              ? () => acceptPlanning(planning)
              : null,

          onReject: planning.isVendorDepartment && planning.isPending
              ? () => rejectPlanning(planning)
              : null,
        );
        },
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        toolbarHeight: 46,
        title: const Text(
          "Planning",
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF263238),
        actions: [
          IconButton(
            tooltip: "Download Excel",
            visualDensity: VisualDensity.compact,
            onPressed: downloadExcel,
            icon: const Icon(
              Icons.file_download_outlined,
              color: Color(0xFF16834A),
              size: 21,
            ),
          ),
          IconButton(
            tooltip: "Refresh",
            visualDensity: VisualDensity.compact,
            onPressed: loadPlanning,
            icon: const Icon(Icons.refresh, size: 20),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 7, 10, 4),
            child: SizedBox(
              height: 38,
              child: TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: "Search drawing, item or vendor",
                  hintStyle: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                  prefixIcon: const Icon(Icons.search, size: 19),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: searchController.clear,
                          icon: const Icon(Icons.close, size: 16),
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 7,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9),
                    borderSide: const BorderSide(
                      color: Color(0xFF1976D2),
                      width: 1.1,
                    ),
                  ),
                ),
              ),
            ),
          ),
          buildFilters(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Row(
              children: [
                Text(
                  "${filteredList.length} records",
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF52616B),
                  ),
                ),
                const Spacer(),
                if (filterLoading)
                  const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 1.6),
                  ),
              ],
            ),
          ),
          Expanded(child: buildBody()),
        ],
      ),
    );
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    searchController
        .removeListener(
      _onSearchChanged,
    );

    searchController
        .dispose();

    super.dispose();
  }
}