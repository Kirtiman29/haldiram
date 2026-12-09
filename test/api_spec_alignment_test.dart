import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:haldiram/core/network/api_client.dart';
import 'package:haldiram/core/network/api_constants.dart';
import 'package:haldiram/data/datasources/haldiram_remote_data_source.dart';
import 'package:haldiram/data/datasources/mock_haldiram_data.dart';
import 'package:haldiram/domain/models/cart_item.dart';
import 'package:haldiram/domain/models/cart_validation.dart';
import 'package:haldiram/domain/models/loyalty_profile.dart';
import 'package:haldiram/domain/models/order_receipt.dart';
import 'package:haldiram/domain/models/order_tracking_details.dart';
import 'package:haldiram/domain/models/product.dart';
import 'package:haldiram/domain/models/restaurant_outlet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('API Live OpenAPI & Spec v3.0.0 (/api/v1/ma) Alignment Tests', () {
    test('verifyOtp sends otp_code and name keys per live OpenAPI schema', () async {
      late Map<String, dynamic> capturedBody;
      late Uri capturedUri;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'token_type': 'bearer',
            'access_token': 'jwt_abc_123',
            'customer': {
              'id': 'cust-88219',
              'name': 'Priya Sen',
              'phone': '+919876543210',
              'loyalty_coins': 50,
              'selected_store_code': 'MC-01',
            },
          }),
          200,
        );
      });

      final ds = HaldiramRemoteDataSourceImpl(
        client: ApiClient(client: mockClient),
      );
      final res = await ds.verifyOtp(
        phone: '+91-9876543210',
        otpCode: '654321',
        name: 'Priya Sen',
      );

      expect(capturedUri.path, ApiConstants.authVerifyOtp);
      expect(capturedBody['phone'], '9876543210');
      expect(capturedBody['otp_code'], '654321');
      expect(capturedBody['name'], 'Priya Sen');
      expect(res['access_token'], 'jwt_abc_123');
    });

    test('getMenu and getCategories send store_id and parse both live and spec shapes', () async {
      late Uri capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'store_id': '01a22c35-ae16-773c-bd0b-6f93a8ddc67a',
            'currency': 'INR',
            'categories': [
              {
                'category_id': 'mithai',
                'category_title': 'Mithai',
                'items_count': 1,
                'items': [
                  {
                    'product_id': 'prod-kaju-katli',
                    'sku': 'SWT-KJ-500',
                    'name': 'Special Kaju Katli (500g)',
                    'price': 550.0,
                    'mrp': 600.0,
                    'is_veg': true,
                    'in_stock': true,
                    'stock_qty': 45,
                    'description': 'Authentic cashew delicacy.',
                  },
                ],
              },
            ],
          }),
          200,
        );
      });

      final ds = HaldiramRemoteDataSourceImpl(
        client: ApiClient(client: mockClient),
      );
      final categories = await ds.getCategories(storeId: '01a22c35-ae16-773c-bd0b-6f93a8ddc67a');
      expect(capturedUri.queryParameters['store_id'], '01a22c35-ae16-773c-bd0b-6f93a8ddc67a');
      expect(categories.length, 1);
      expect(categories.first.name, 'Mithai');
      expect(categories.first.itemCount, 1);

      final products = await ds.getMenu(storeId: '01a22c35-ae16-773c-bd0b-6f93a8ddc67a');
      expect(products.length, 1);
      expect(products.first.id, 'prod-kaju-katli');
      expect(products.first.sku, 'SWT-KJ-500');
      expect(products.first.price, 550.0);
      expect(products.first.inStock, true);
      expect(products.first.stockQty, 45);
    });

    test('ProductModel resolves relative imageUrl with ApiConstants.baseUrl', () {
      final prod = ProductModel.fromJson({
        'id': 'prod-1',
        'name': 'Kaju Katli',
        'unit_price': 550.0,
        'image_url': '/static/kaju.jpg',
      });
      expect(prod.imageUrl, '${ApiConstants.baseUrl}/static/kaju.jpg');
      expect(prod.price, 550.0);
    });

    test('CartValidationModel parses spec gst_details, discount, coin_redemption_discount, packaging_charge', () {
      final model = CartValidationModel.fromJson({
        'status': 'valid',
        'store_code': 'HLD-DL-001',
        'subtotal': 1280.0,
        'discount': 50.0,
        'coin_redemption_discount': 50.0,
        'taxable_amount': 1180.0,
        'gst_details': {
          'rate_percent': 5.0,
          'cgst_percent': 2.5,
          'cgst_amount': 29.5,
          'sgst_percent': 2.5,
          'sgst_amount': 29.5,
          'total_gst': 59.0,
        },
        'delivery_charge': 0.0,
        'packaging_charge': 25.0,
        'grand_total': 1264.0,
        'loyalty_coins_earned': 63,
      });

      expect(model.subtotal, 1280.0);
      expect(model.promoDiscount, 50.0);
      expect(model.loyaltyDiscount, 50.0);
      expect(model.taxes.cgstAmount, 29.5);
      expect(model.taxes.sgstAmount, 29.5);
      expect(model.taxes.totalGst, 59.0);
      expect(model.packingCharge, 25.0);
      expect(model.grandTotal, 1264.0);
      expect(model.pointsToBeEarned, 63);
    });

    test('placeOrder sends MAOrderCreateRequest with nested customer + Bearer token', () async {
      late Map<String, dynamic> capturedBody;
      late Map<String, String> capturedHeaders;

      final mockClient = MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        capturedHeaders = request.headers;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'order_id': '01936c5b-4e89-7032-9571-000000000002',
            'order_number': 'ORD-20261130-1043',
            'token_number': 'Order #43',
            'store_code': 'MC-01',
            'grand_total': 1264.0,
            'payment_status': 'PENDING',
            'payment_gateway_payload': {
              'gateway': 'RAZORPAY',
              'gateway_order_id': 'order_Hlz99182371',
              'amount_paise': 126400,
              'currency': 'INR',
              'key_id': 'rzp_live_haldirams',
            },
          }),
          201,
        );
      });

      final ds = HaldiramRemoteDataSourceImpl(
        client: ApiClient(client: mockClient, tokenProvider: () async => 'test_jwt'),
      );
      final prod = MockHaldiramData.products.first;
      final res = await ds.placeOrder(
        storeId: '01a22c35-ae16-773c-bd0b-6f93a8ddc67a',
        customerName: 'Priya Sen',
        customerPhone: '+91-9876543210',
        customerEmail: 'priya@example.com',
        orderMode: 'DELIVERY',
        items: [CartItemModel(product: prod, quantity: 2, weightOption: prod.weightOptions.first)],
        subtotal: 1280,
        discount: 50,
        tax: 59,
        packing: 25,
        finalAmount: 1264,
        deliveryAddress: 'Connaught Place',
        couponCode: 'HALDIRAM50',
        specialInstructions: 'Ring bell',
      );

      expect(capturedHeaders['Authorization'], 'Bearer test_jwt');
      expect(capturedBody['store_id'], '01a22c35-ae16-773c-bd0b-6f93a8ddc67a');
      expect(capturedBody['order_type'], 'delivery');
      expect(capturedBody['customer'], isA<Map<String, dynamic>>());
      expect(capturedBody['customer']['name'], 'Priya Sen');
      expect(capturedBody['customer']['phone'], '9876543210');
      expect(capturedBody['customer']['delivery_address'], 'Connaught Place');
      expect(capturedBody['payment_method'], 'upi');
      expect(capturedBody['items'][0]['special_notes'], 'Ring bell');
      expect(res.paymentRequest, isNotNull);
      expect(res.paymentRequest!.gateway, 'RAZORPAY');
      expect(res.paymentRequest!.keyId, 'rzp_live_haldirams');
      expect(res.paymentRequest!.amountPaise, 126400);
    });

    test('OrderTrackingDetails parses spec label, timestamp, and estimated_ready_time', () {
      final tracking = OrderTrackingDetails.fromJson({
        'status': 'success',
        'order_id': '01936c5b-4e89-7032-9571-000000000002',
        'order_number': 'ORD-20261130-1043',
        'token_number': 'Order #43',
        'store_name': 'Haldiram Connaught Place',
        'current_stage': 'PREPARING',
        'current_stage_index': 2,
        'estimated_ready_time': '2026-11-30T19:05:00Z',
        'stages': [
          {'stage': 'ORDER_PLACED', 'label': 'Order Placed', 'completed': true, 'timestamp': '2026-11-30T18:45:00Z'},
          {'stage': 'ACCEPTED_BY_STORE', 'label': 'Accepted by Store', 'completed': true, 'timestamp': '2026-11-30T18:46:12Z'},
          {'stage': 'PREPARING', 'label': 'Cooking in Pure Desi Ghee', 'completed': true, 'timestamp': '2026-11-30T18:48:00Z'},
          {'stage': 'FOOD_READY', 'label': 'Packed & Quality Checked', 'completed': false, 'timestamp': null},
          {'stage': 'OUT_FOR_DELIVERY', 'label': 'Out for Delivery', 'completed': false, 'timestamp': null},
        ],
      });

      expect(tracking.storeName, 'Haldiram Connaught Place');
      expect(tracking.currentStageIndex, 2);
      expect(tracking.estimatedPickupTime, '2026-11-30T19:05:00Z');
      expect(tracking.stages.length, 5);
      expect(tracking.stages[2].displayTitle, 'Cooking in Pure Desi Ghee');
      expect(tracking.stages[2].time, '2026-11-30T18:48:00Z');
    });

    test('OrderReceiptModel parses both live nested receipt and flat spec invoice', () {
      final liveReceipt = OrderReceiptModel.fromJson({
        'receipt_header': {
          'brand': 'MA FOODS INTERNATIONAL PVT. LTD.',
          'outlet': 'Thane Outlet - Counter 01',
          'gstin': '27AABCH1937F1Z5',
          'fssai_license': '10012022000234',
          'invoice_number': 'HLD-SWIG-20261130-2AAF7F',
          'date': '30-Nov-2026 12:15 PM',
        },
        'customer': {'name': 'Aakash Verma', 'phone': '9876543210'},
        'items': [
          {'item_name': 'MA Rasgulla Tin 1kg', 'quantity': 1.0, 'unit_price': 240.0, 'tax_amount': 12.0, 'line_total': 252.0},
        ],
        'financial_summary': {
          'subtotal': 240.0,
          'cgst_2_5': 6.0,
          'sgst_2_5': 6.0,
          'total_gst': 12.0,
          'discount_applied': 0.0,
          'grand_total': 252.0,
          'tender_paid': 'UPI',
        },
        'footer_message': "Thank You for Dining with MA's! Taste the Tradition.",
      });

      expect(liveReceipt.company, 'MA FOODS INTERNATIONAL PVT. LTD.');
      expect(liveReceipt.outlet, 'Thane Outlet - Counter 01');
      expect(liveReceipt.customerName, 'Aakash Verma');
      expect(liveReceipt.items.first.name, 'MA Rasgulla Tin 1kg');
      expect(liveReceipt.cgst, 6.0);
      expect(liveReceipt.sgst, 6.0);
      expect(liveReceipt.netPayable, 252.0);
      expect(liveReceipt.modeOfPayment, 'UPI');

      final receipt = OrderReceiptModel.fromJson({
        'invoice_title': 'TAX INVOICE / CASH MEMO',
        'brand_name': 'HALDIRAM FOODS INTERNATIONAL',
        'store_name': 'Haldiram Connaught Place',
        'fssai_license': '10014011001234',
        'gstin': '07AAACH1234F1Z5',
        'invoice_number': 'INV-20261130-1043',
        'date_time': '30 Nov 2026, 06:45 PM',
        'token_number': 'Order #43',
        'customer_name': 'Priya Sen',
        'items': [
          {'name': 'Special Kaju Katli (500g)', 'hsn': '2106', 'qty': 2, 'rate': 550.0, 'amount': 1100.0},
        ],
        'subtotal': 1280.0,
        'discount': 100.0,
        'taxable_value': 1180.0,
        'cgst_2_5_percent': 29.5,
        'sgst_2_5_percent': 29.5,
        'packaging_charge': 25.0,
        'grand_total': 1264.0,
        'payment_mode': 'ONLINE PREPAID',
        'footer_note': 'Thank you for dining with Haldiram. All items 100% Pure Vegetarian.',
      });

      expect(receipt.company, 'HALDIRAM FOODS INTERNATIONAL');
      expect(receipt.outlet, 'Haldiram Connaught Place');
      expect(receipt.fssaiLicence, '10014011001234');
      expect(receipt.date, '30 Nov 2026, 06:45 PM');
      expect(receipt.tokenNo, 'Order #43');
      expect(receipt.cgst, 29.5);
      expect(receipt.sgst, 29.5);
      expect(receipt.packingCharge, 25.0);
      expect(receipt.netPayable, 1264.0);
      expect(receipt.modeOfPayment, 'ONLINE PREPAID');
    });

    test('LoyaltyProfileModel and RestaurantOutletModel parse live nested and flat schemas', () {
      final liveLoyalty = LoyaltyProfileModel.fromJson({
        'status': 'success',
        'phone': '9876543210',
        'club_membership': {
          'program_name': 'MA Club Rewards',
          'tier': 'Gold Member',
          'available_points': 350,
          'points_value_inr': 350.0,
          'exclusive_perks': ['Free priority delivery'],
        },
      });
      expect(liveLoyalty.tier, 'Gold Member');
      expect(liveLoyalty.availablePoints, 350);
      expect(liveLoyalty.pointsValueInr, 350.0);
      expect(liveLoyalty.benefits, ['Free priority delivery']);

      final store = RestaurantOutletModel.fromJson({
        'store_id': '01a22c35-ae16-773c-bd0b-6f93a8ddc67a',
        'store_code': 'MC-01',
        'name': 'my company-01',
        'full_address': 'MA Retail Outlet, Gokhale Road, Naupada',
        'latitude': 19.1868,
        'longitude': 72.9757,
        'distance_km': 1.2,
        'delivery_radius_km': 10.0,
        'is_online': true,
        'can_order': true,
      });
      expect(store.id, '01a22c35-ae16-773c-bd0b-6f93a8ddc67a');
      expect(store.storeCode, 'MC-01');
      expect(store.name, 'my company-01');
    });
  });
}
