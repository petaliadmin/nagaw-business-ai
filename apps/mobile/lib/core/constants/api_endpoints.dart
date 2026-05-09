/// Nagaw Business AI - API Endpoints
/// Base URL: NestJS backend at /api/v1/
abstract class ApiEndpoints {
  // ── Base ───────────────────────────────────────────────────────────────────
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000/api/v1',
  );
  static const int connectTimeout = 30000; // 30 seconds
  static const int receiveTimeout = 30000;

  // ── Auth ───────────────────────────────────────────────────────────────────
  static const String authSendOtp = '/auth/otp/request';
  static const String authVerifyOtp = '/auth/otp/verify';
  static const String authRefresh = '/auth/refresh';
  static const String authLogout = '/auth/logout';
  static const String authMe = '/auth/me';

  // ── Chat / Conversations ───────────────────────────────────────────────────
  static const String conversationsBase = '/conversations';
  static String conversationById(String id) => '/conversations/$id';
  static String conversationMessages(String id) => '/conversations/$id/messages';
  static const String chatSendMessage = '/conversations/message';
  static const String chatSessions = '/conversations/sessions';
  static String chatSessionConfirm(String id) => '/conversations/sessions/$id/confirm';

  // ── Invoices ───────────────────────────────────────────────────────────────
  static const String invoicesBase = '/invoices';
  static String invoiceById(String id) => '/invoices/$id';
  static String invoiceMarkPaid(String id) => '/invoices/$id/pay';
  static String invoicePrepareSend(String id) => '/invoices/$id/prepare-send';
  static String invoiceSend(String id) => '/invoices/$id/send';
  static String invoiceCancel(String id) => '/invoices/$id/cancel';

  // ── Quotes ────────────────────────────────────────────────────────────────
  static const String quotesBase = '/quotes';
  static String quoteById(String id) => '/quotes/$id';
  static String quoteSend(String id) => '/quotes/$id/send';
  static String quotePrepareSend(String id) => '/quotes/$id/prepare-send';
  static String quoteConvertToInvoice(String id) => '/quotes/$id/convert-to-invoice';
  static String quoteAccept(String id) => '/quotes/$id/accept';
  static String quoteReject(String id) => '/quotes/$id/reject';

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
  static const String dashboardSeries = '/dashboard/series';

  // ── Reminders ─────────────────────────────────────────────────────────────
  static const String remindersBase = '/reminders';
}
