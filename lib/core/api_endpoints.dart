class ApiEndpoints {
  ApiEndpoints._();

  // ==========================================================
  // SYSTEM
  // ==========================================================

  static const String health = '/health';

  // ==========================================================
  // AUTH
  // ==========================================================

  static const String login = '/login';

  static const String refresh = '/auth/refresh';

  static const String logout = '/auth/logout';

  static const String changePassword = '/change-password';

  // ==========================================================
  // DASHBOARD
  // ==========================================================

  static const String dashboard = '/dashboard';

  // ==========================================================
  // VENDOR
  // ==========================================================

  static String vendor(int id) {
    return '/vendors/$id';
  }

  static const String planning = '/planning';

  static const String planningAccept = '/planning/accept';

  static const String planningReject = '/planning/reject';

  static const String planningExcel = '/planning/excel';

  static const String planningDelayPrioritySummary =
      '/planning/delay-priority-summary';


  // ==========================================================
  // JOB WORK
  // ==========================================================

  static String jobWorkList(String vendorCode) {
    return '/jobwork-list?partycode=$vendorCode';
  }

  static String jobWorkDetail(int issueId) {
    return '/jobworks/$issueId';
  }

  static const String approveJobWork =
      '/jobworks/approve';

  static const String startJobWork =
      '/jobworks/start';

  static const String completeJobWork =
      '/jobworks/complete';

  static const String dispatchJobWork =
      '/jobworks/dispatch';

  // ==========================================================
  // PURCHASE ORDER
  // ==========================================================

  static String purchaseOrders(String vendorCode) {
    return '/purchase-orders?partycode=$vendorCode';
  }

  static String purchaseOrderDetail(int issueId) {
    return '/purchase-orders/$issueId';
  }

  static const String approvePurchaseOrder =
      '/purchase-orders/approve';

  static const String startPurchaseOrder =
      '/purchase-orders/start';

  static const String completePurchaseOrder =
      '/purchase-orders/complete';

  static const String dispatchPurchaseOrder =
      '/purchase-orders/dispatch';

  // ==========================================================
  // NOTIFICATIONS
  // ==========================================================

  static const String notifications =
      '/notifications';

  static const String notificationCount =
      '/notifications/count';

  static const String notificationRead =
      '/notifications/read';

  // ==========================================================
  // READY STOCK
  // ==========================================================

  static const String readyStock = '/ready-stock';

  // ==========================================================
  // DISPATCH
  // ==========================================================

  static const String dispatch = '/dispatch';

  // ==========================================================
  // PAYMENTS
  // ==========================================================

  static const String payments = '/payments';

  // ==========================================================
  // FIREBASE
  // ==========================================================

  static const String saveFirebaseToken =
      '/firebase-token';

  // ==========================================================
  // CHAT
  // ==========================================================

  static const String chatDepartments = '/chat/departments';
static const String chatRooms = '/chat/rooms';
static const String chatCreateRoom = '/chat/rooms';

static String chatMessages(int roomId) =>
    '/chat/rooms/$roomId/messages';

static String chatRead(int roomId) =>
    '/chat/rooms/$roomId/read';

}
