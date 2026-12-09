class ApiConstants {
  /// Base URL for Haldiram's Cloud Backend API.
  /// Cloud VM: http://187.6.167.160:8001
  /// Local Edge: http://192.168.1.124:8000
  static String get baseUrl {
    return 'http://187.6.167.160:8001';
  }

  // Fallback edge / local URL
  static const String localEdgeUrl = 'http://192.168.1.124:8000';
  static const String productionBaseUrl = 'http://187.6.167.160:8001';

  // Section 1: Authentication & WhatsApp Onboarding (/api/v1/ma)
  static const String authSendOtp = '/api/v1/ma/auth/send-otp';
  static const String authVerifyOtp = '/api/v1/ma/auth/verify-otp';

  // Section 2: Store Locator & Outlet Geolocation
  static const String stores = '/api/v1/ma/stores';
  static const String storesActive = '/api/v1/ma/stores/active';
  static const String storesAutoDetect = '/api/v1/ma/stores/auto-detect';
  static const String storesNearest = '/api/v1/ma/stores/nearest';
  static const String storesHeartbeat = '/api/v1/ma/stores/heartbeat';
  static const String customerSelectStore = '/api/v1/ma/customer/select-store';

  // Section 3: Menu Catalog
  static const String menu = '/api/v1/ma/menu';

  // Section 4: Wishlist & Favorites
  static const String favoritesToggle = '/api/v1/ma/favorites/toggle';
  static const String favorites = '/api/v1/ma/favorites';

  // Section 5: Cart Validation & GST
  static const String cartValidate = '/api/v1/ma/cart/validate';

  // Section 6: Orders & Live Tracking
  static const String orders = '/api/v1/ma/orders';
  static String orderTrack(dynamic orderId) => '/api/v1/ma/orders/$orderId/track';
  static const String verifyPayment = '/api/v1/ma/payments/verify';
  static String orderReceipt(dynamic orderId) => '/api/v1/ma/orders/$orderId/receipt';
  static String orderCancel(dynamic orderId) => '/api/v1/ma/orders/$orderId/cancel';
  static const String orderHistory = '/api/v1/ma/orders/history';

  // Section 7: Consumer Profile & Addresses
  static const String profile = '/api/v1/ma/profile';
  static const String profileAddresses = '/api/v1/ma/profile/addresses';

  // Section 8: Haldiram Club Loyalty
  static const String loyalty = '/api/v1/ma/loyalty';

  // Default Headers
  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
}
