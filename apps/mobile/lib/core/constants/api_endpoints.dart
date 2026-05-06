/// Nagaw Business AI - API Endpoints
/// Base URL: NestJS backend at /api/v1/
abstract class ApiEndpoints {
  // ── Base ───────────────────────────────────────────────────────────────────
  static const String baseUrl = 'https://api.nagaw.sn/api/v1';
  static const int connectTimeout = 30000; // 30 seconds
  static const int receiveTimeout = 30000;

  // ── Auth ───────────────────────────────────────────────────────────────────
  static const String authSendOtp = '/auth/send-otp';
  static const String authVerifyOtp = '/auth/verify-otp';
  static const String authRefresh = '/auth/refresh';
  static const String authLogout = '/auth/logout';
  static const String authMe = '/auth/me';

  // ── Chat / Conversations ───────────────────────────────────────────────────
  static const String conversationsBase = '/conversations';
  static String conversationById(String id) => '/conversations/$id';
  static String conversationMessages(String id) => '/conversations/$id/messages';
  static const String chatSendMessage = '/chat/message';
  static const String chatSessions = '/chat/sessions';
  static String chatSessionById(String id) => '/chat/sessions/$id';

  // ── Invoices ───────────────────────────────────────────────────────────────
  static const String invoicesBase = '/invoices';
  static String invoiceById(String id) => '/invoices/$id';
  static String invoiceMarkPaid(String id) => '/invoices/$id/mark-paid';
  static String invoiceSend(String id) => '/invoices/$id/send';
  static String invoicePdf(String id) => '/invoices/$id/pdf';

  // ── Quotes ────────────────────────────────────────────────────────────────
  static const String quotesBase = '/quotes';
  static String quoteById(String id) => '/quotes/$id';

  // ── Customers ─────────────────────────────────────────────────────────────
  static const String customersBase = '/customers';
  static String customerById(String id) => '/customers/$id';
  static String customerInvoices(String id) => '/customers/$id/invoices';

  // ── Products ──────────────────────────────────────────────────────────────
  static const String productsBase = '/products';
  static String productById(String id) => '/products/$id';

  // ── Payments ──────────────────────────────────────────────────────────────
  static const String paymentsBase = '/payments';
  static String paymentById(String id) => '/payments/$id';

  // ── Dashboard ─────────────────────────────────────────────────────────────
  static const String dashboardStats = '/dashboard/stats';
  static const String dashboardRecent = '/dashboard/recent';

  // ── Reminders ─────────────────────────────────────────────────────────────
  static const String remindersBase = '/reminders';
}
