class PlanningModel {
  final int id;

  final String drawingNo;
  final String drawingVersion;
  final String itemDesc;
  final String vendorName;
  final String pCode;

  final String monthOfPlanning;
  final String weekOfPlanning;
  final DateTime? weekStartDate;
  final DateTime? weekEndDate;

  final double departmentQty;
  final double woQty;
  final double remainStock;

  final String priorityStatus;
  final String currentStatus;

  final String departmentProcess;
  final DateTime? departmentAssignedDate;
  final DateTime? departmentCompletedDate;

  final String vendorStatus;
  final DateTime? vendorDate;

  final String drawingPdf;

  PlanningModel({
    required this.id,
    required this.drawingNo,
    required this.drawingVersion,
    required this.itemDesc,
    required this.vendorName,
    required this.pCode,
    required this.monthOfPlanning,
    required this.weekOfPlanning,
    required this.weekStartDate,
    required this.weekEndDate,
    required this.departmentQty,
    required this.woQty,
    required this.remainStock,
    required this.priorityStatus,
    required this.currentStatus,
    required this.departmentProcess,
    required this.departmentAssignedDate,
    required this.departmentCompletedDate,
    required this.vendorStatus,
    required this.vendorDate,
    required this.drawingPdf,
  });

  // SAFE JSON HELPERS

  static String _stringValue(
    dynamic value, [
    String fallback = '',
  ]) {
    if (value == null) return fallback;

    final result = value.toString().trim();

    return result.isEmpty ? fallback : result;
  }

  static int _intValue(dynamic value) {
    if (value == null) return 0;

    if (value is num) return value.toInt();

    final text = value.toString().trim().replaceAll(',', '');

    return int.tryParse(text) ??
        double.tryParse(text)?.toInt() ??
        0;
  }

  static double _doubleValue(dynamic value) {
    if (value == null) return 0;

    if (value is num) return value.toDouble();

    final text = value.toString().trim().replaceAll(',', '');

    return double.tryParse(text) ?? 0;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) return value;

    final text = value.toString().trim();

    if (text.isEmpty ||
        text.startsWith('0000-00-00') ||
        text == '0000' ||
        text.toLowerCase() == 'null') {
      return null;
    }

    return DateTime.tryParse(text);
  }

  static dynamic _getValue(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        return json[key];
      }
    }

    return null;
  }

  // FROM JSON

  factory PlanningModel.fromJson(Map<String, dynamic> json) {
    return PlanningModel(
      id: _intValue(
        _getValue(json, ['id', 'ID', 'PlanningID']),
      ),

      drawingNo: _stringValue(json['DrawingNo']),
      drawingVersion: _stringValue(json['DrawingVersion']),
      itemDesc: _stringValue(json['ItemDesc']),
      vendorName: _stringValue(json['VendorName']),
      pCode: _stringValue(json['PCode']),

      monthOfPlanning: _stringValue(json['MonthOfPlaning']),
      weekOfPlanning: _stringValue(json['WeekOfPlanning']),

      weekStartDate: _parseDate(json['WeekStartDate']),
      weekEndDate: _parseDate(json['WeekEndDate']),

      departmentQty: _doubleValue(json['DepartmentQty']),
      woQty: _doubleValue(json['WoQty']),
      remainStock: _doubleValue(json['RemainStock']),

      priorityStatus: _stringValue(
        json['PriorityStatus'],
        'Planned',
      ),

      currentStatus: _stringValue(
        json['CurrentStatus'],
        'Pending',
      ),

      departmentProcess: _stringValue(
        json['DepartmentProcess'],
      ),

      departmentAssignedDate: _parseDate(
        json['DepartmentAssignedDate'],
      ),

      departmentCompletedDate: _parseDate(
        json['DepartmentCompletedDate'],
      ),

      vendorStatus: _stringValue(
        json['VendorStatus'],
        'Pending',
      ),

      vendorDate: _parseDate(json['VendorDate']),

      drawingPdf: _stringValue(json['DrawingPdf']),
    );
  }

  // TO JSON

  Map<String, dynamic> toJson() {
    return {
      'id': id,

      'DrawingNo': drawingNo,
      'DrawingVersion': drawingVersion,
      'ItemDesc': itemDesc,
      'VendorName': vendorName,
      'PCode': pCode,

      'MonthOfPlaning': monthOfPlanning,
      'WeekOfPlanning': weekOfPlanning,

      'WeekStartDate': weekStartDate?.toIso8601String(),
      'WeekEndDate': weekEndDate?.toIso8601String(),

      'DepartmentQty': departmentQty,
      'WoQty': woQty,
      'RemainStock': remainStock,

      'PriorityStatus': priorityStatus,
      'CurrentStatus': currentStatus,

      'DepartmentProcess': departmentProcess,
      'DepartmentAssignedDate':
          departmentAssignedDate?.toIso8601String(),
      'DepartmentCompletedDate':
          departmentCompletedDate?.toIso8601String(),

      'VendorStatus': vendorStatus,
      'VendorDate': vendorDate?.toIso8601String(),

      'DrawingPdf': drawingPdf,
    };
  }

  // DEPARTMENT CLASSIFICATION

  static const Set<String> vendorDepartments = {
    'V1',
    'V2',
    'PUR',
  };

  bool get isVendorDepartment {
    final department = departmentProcess.trim().toUpperCase();

    return vendorDepartments.contains(department);
  }

  bool get isCompanyMaterial {
    return !isVendorDepartment;
  }

  // VENDOR STATUS

  bool get isPending {
    return isVendorDepartment &&
        vendorStatus.trim().toLowerCase() == 'pending';
  }

  bool get isAccepted {
    return isVendorDepartment &&
        vendorStatus.trim().toLowerCase() == 'accept';
  }

  bool get isRejected {
    return isVendorDepartment &&
        vendorStatus.trim().toLowerCase() == 'reject';
  }

  // DISPLAY HELPERS

  double get displayQty {
    return isVendorDepartment ? departmentQty : woQty;
  }

  String get displayDepartment {
    return departmentProcess.trim().isEmpty
        ? '-'
        : departmentProcess.trim().toUpperCase();
  }

  DateTime? get displayPlanningDate {
    return isVendorDepartment
        ? vendorDate
        : departmentCompletedDate;
  }

  String get displayPlanningDateLabel {
    return isVendorDepartment
        ? 'Vendor Completion Date'
        : 'Company Material Date';
  }
}
