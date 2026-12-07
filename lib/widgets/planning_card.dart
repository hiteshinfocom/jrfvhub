import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/planning_model.dart';

class PlanningCard extends StatelessWidget {
  final PlanningModel planning;
  final String type;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback onPdf;

  const PlanningCard({
    super.key,
    required this.planning,
    required this.type,
    required this.onAccept,
    required this.onReject,
    required this.onPdf,
  });

  // ==========================================================
  // DATE FORMAT
  // ==========================================================

  String _formatDate(DateTime? date) {
  if (date == null) return '-';

    return DateFormat('dd MMM yyyy').format(date);
  }

  String _formatMonth(String value) {
  final text = value.trim();

  if (text.isEmpty) return '-';

  final formats = [
    DateFormat('yyyy-MM-dd'),
    DateFormat('yyyy-MM'),
    DateFormat('MMM yyyy'),
    DateFormat('MMMM yyyy'),
  ];

  for (final format in formats) {
    try {
      return DateFormat('MMM yyyy').format(
        format.parseStrict(text),
      );
    } catch (_) {}
  }

  return text;
}

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isVendor = planning.isVendorDepartment;
    final isPending = planning.isPending;

    final normalizedStatus = planning.vendorStatus.trim().toLowerCase();

    final status = normalizedStatus.isEmpty
        ? 'Pending'
        : normalizedStatus == 'accept' || normalizedStatus == 'accepted'
            ? 'Accepted'
            : normalizedStatus == 'reject' || normalizedStatus == 'rejected'
                ? 'Rejected'
                : planning.vendorStatus.trim();

    final displayDate = planning.displayPlanningDate;
    final displayDateLabel = planning.displayPlanningDateLabel;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      elevation: 0.8,
      color: theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Colors.grey.shade200,
          width: 0.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================================================
            // DRAWING DETAILS
            // ==================================================

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.precision_manufacturing_outlined,
                    size: 19,
                    color: Colors.blue.shade700,
                  ),
                ),

                const SizedBox(width: 9),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              planning.drawingNo.isEmpty
                                  ? 'Unknown Drawing'
                                  : planning.drawingNo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ),

                          if (planning.drawingVersion.isNotEmpty) ...[
                            const SizedBox(width: 6),

                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'REV ${planning.drawingVersion}',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.orange.shade900,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 3),

                      Text(
                        planning.itemDesc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.2,
                          color: theme.textTheme.bodyMedium?.color
                              ?.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Divider(
              height: 1,
              thickness: 0.7,
              color: Colors.grey.shade200,
            ),

            const SizedBox(height: 8),

            // ==================================================
            // PLANNING DETAILS
            // ==================================================

            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 370;
                final columns = compact ? 2 : 3;

                final itemWidth =
                    (constraints.maxWidth - (columns - 1) * 8) /
                        columns;

                final details = [
                  _DetailData(
                    icon: Icons.calendar_month_outlined,
                    label: 'Month',
                    value: _formatMonth(planning.monthOfPlanning),
                  ),

                  _DetailData(
                    icon: Icons.view_week_outlined,
                    label: 'Week',
                    value: planning.weekOfPlanning.isEmpty
                        ? '-'
                        : planning.weekOfPlanning,
                  ),

                  _DetailData(
                    icon: Icons.apartment_outlined,
                    label: 'Department',
                    value: planning.displayDepartment,
                  ),

                  _DetailData(
                    icon: Icons.event_outlined,
                    label: displayDateLabel,
                    value: _formatDate(displayDate),
                  ),

                  _DetailData(
                    icon: Icons.inventory_2_outlined,
                    label: type == 'delay' ? 'WO Qty' : 'Qty',
                    value: type.toLowerCase() == 'delay'
                    ? '${planning.woQty.toStringAsFixed(3)} PCS'
                    : '${planning.departmentQty.toStringAsFixed(3)} PCS',
                  ),

                  _DetailData(
                    icon: Icons.warehouse_outlined,
                    label: 'Remaining Stock',
                    value:
                        '${planning.remainStock.toStringAsFixed(0)} PCS',
                  ),
                ];

                return Wrap(
                  spacing: 8,
                  runSpacing: 9,
                  children: details.map((detail) {
                    return SizedBox(
                      width: itemWidth,
                      child: _detailItem(
                        icon: detail.icon,
                        label: detail.label,
                        value: detail.value,
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 8),

            Divider(
              height: 1,
              thickness: 0.7,
              color: Colors.grey.shade200,
            ),

            const SizedBox(height: 7),

            // ==================================================
            // STATUS + ACTIONS
            // ==================================================

            Row(
              children: [
                // Vendor department: actual vendor status
                // Company material: neutral label only

                if (isVendor)
                  _statusBadge(status)
                else
                  _companyMaterialBadge(),

                const Spacer(),

                // PDF available for all departments

                _iconAction(
                  tooltip: 'Open drawing PDF',
                  icon: Icons.picture_as_pdf_outlined,
                  color: Colors.red.shade600,
                  onPressed: onPdf,
                ),

                // Accept / Reject only for vendor pending planning

                if (isVendor && isPending) ...[
                  const SizedBox(width: 5),

                  _iconAction(
                    tooltip: 'Accept planning',
                    icon: Icons.check_circle_outline,
                    color: Colors.green.shade700,
                    onPressed: onAccept,
                  ),

                  const SizedBox(width: 5),

                  _iconAction(
                    tooltip: 'Reject planning',
                    icon: Icons.cancel_outlined,
                    color: Colors.red.shade700,
                    onPressed: onReject,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // COMPANY MATERIAL BADGE
  // ==========================================================

  Widget _companyMaterialBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 13,
            color: Colors.blueGrey.shade700,
          ),

          const SizedBox(width: 4),

          Text(
            'Company Material',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.blueGrey.shade800,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // DETAIL ITEM
  // ==========================================================

  Widget _detailItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 15,
          color: Colors.blue.shade600,
        ),

        const SizedBox(width: 5),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.grey.shade600,
                  height: 1.1,
                ),
              ),

              const SizedBox(height: 2),

              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // VENDOR STATUS BADGE
  // ==========================================================

  Widget _statusBadge(String status) {
    final normalized = status.toLowerCase();

    final Color foreground;
    final Color background;
    final IconData icon;

    if (normalized == 'accept' || normalized == 'accepted') {
      foreground = Colors.green.shade800;
      background = Colors.green.shade50;
      icon = Icons.check_circle;
    } else if (normalized == 'reject' || normalized == 'rejected') {
      foreground = Colors.red.shade800;
      background = Colors.red.shade50;
      icon = Icons.cancel;
    } else {
      foreground = Colors.orange.shade900;
      background = Colors.orange.shade50;
      icon = Icons.pending;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: foreground,
          ),

          const SizedBox(width: 4),

          Text(
            status,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // ACTION BUTTON
  // ==========================================================

  Widget _iconAction({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 34,
        height: 32,
        child: IconButton(
          onPressed: onPressed,
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(
            width: 34,
            height: 32,
          ),
          icon: Icon(
            icon,
            size: 20,
            color: color,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DETAIL MODEL
// ============================================================

class _DetailData {
  final IconData icon;
  final String label;
  final String value;

  const _DetailData({
    required this.icon,
    required this.label,
    required this.value,
  });
}
