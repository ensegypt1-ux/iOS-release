import 'package:dio/dio.dart';

import '../../../config/env.dart';
import '../../../core/network/owner_api_client.dart';
import '../models/payment_models.dart';
import '../widgets/pro_billing_toggle.dart';

class PaymentRepository {
  PaymentRepository(this._client);

  final OwnerApiClient _client;

  Future<PaymentInitiateResult> initiateProSubscription({
    required ProBillingChoice billing,
    required String name,
    required String mobile,
    String? email,
    String? voucherCode,
  }) async {
    final path = billing == ProBillingChoice.monthly
        ? '/owner/payment/subscription/pro-monthly/initiate'
        : '/owner/payment/subscription/pro-yearly/initiate';

    final body = <String, dynamic>{
      'name': name,
      'mobile': mobile,
      'currency': 'EGP',
      'email': email ?? '',
      'redirectUrl': kMobilePaymentRedirectUrl,
      if (voucherCode != null && voucherCode.isNotEmpty)
        'voucherCode': voucherCode,
    };

    try {
      final response =
          await _client.post<Map<String, dynamic>>(path, data: body);
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw Exception('Invalid payment initiate response');
      }
      return PaymentInitiateResult.fromJson(data);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to start payment');
    }
  }

  /// POST `/owner/payment/subscription/extra-menus/initiate` — buy extra
  /// menu slots on top of the current Pro plan (mirrors web extra-menus flow).
  Future<ExtraMenusPurchaseResult> purchaseExtraMenus({
    required int quantity,
    required String name,
    required String mobile,
    String? email,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'mobile': mobile,
      'quantity': quantity,
      'currency': 'EGP',
      'email': email ?? '',
      'redirectUrl': kMobilePaymentRedirectUrl,
    };

    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/payment/subscription/extra-menus/initiate',
        data: body,
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) {
        throw Exception('Invalid payment initiate response');
      }
      return ExtraMenusPurchaseResult.fromJson(data);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to start payment');
    }
  }

  Future<PaymentRedirectResult> handlePaymentRedirect(
    Map<String, String> queryParams,
  ) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/payment/redirect',
        queryParameters: queryParams,
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw Exception('Invalid redirect response');
      }
      return PaymentRedirectResult.fromApi(data);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to confirm payment');
    }
  }

  Future<void> recoverPayment({String? orderId}) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/user/subscription/recover-payment',
        data: {if (orderId != null && orderId.isNotEmpty) 'orderId': orderId},
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to recover payment');
    }
  }

  Future<String?> fetchPaymentStatus(String orderId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/payment/$orderId/status',
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return data['payment_status']?.toString();
      }
      return null;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load payment status');
    }
  }
}

class VerifykitRepository {
  VerifykitRepository(this._client);

  final OwnerApiClient _client;

  Future<VerifykitStartResult> start({required String lang}) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/verifykit/start',
        data: {'lang': lang, 'deeplink': true},
      );
      final result = response.data?['result'];
      if (result is! Map<String, dynamic>) {
        throw Exception('Invalid verifykit start response');
      }
      return VerifykitStartResult(
        reference: result['reference']?.toString() ?? '',
        deeplink: result['deeplink']?.toString() ?? '',
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to start phone verification');
    }
  }

  Future<VerifykitCheckResult> check({required String reference}) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/verifykit/check',
        data: {'reference': reference},
      );
      final data = response.data ?? {};
      return VerifykitCheckResult.fromJson(data);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to check verification');
    }
  }
}

class VerifykitStartResult {
  const VerifykitStartResult({
    required this.reference,
    required this.deeplink,
  });

  final String reference;
  final String deeplink;
}

class VerifykitCheckResult {
  const VerifykitCheckResult({
    required this.verified,
    this.userJson,
  });

  final bool verified;
  final Map<String, dynamic>? userJson;

  factory VerifykitCheckResult.fromJson(Map<String, dynamic> json) {
    final result = json['result'];
    final resultMap =
        result is Map<String, dynamic> ? result : <String, dynamic>{};
    final status = (json['status'] ?? resultMap['status'] ?? '')
        .toString()
        .toLowerCase();

    final verified = json['isPhoneVerified'] == true ||
        json['verified'] == true ||
        resultMap['validationStatus'] == true ||
        resultMap['isPhoneVerified'] == true ||
        resultMap['verified'] == true ||
        const {'verified', 'completed', 'success', 'approved'}.contains(status);

    final user = json['user'];
    return VerifykitCheckResult(
      verified: verified,
      userJson: user is Map<String, dynamic> ? user : null,
    );
  }
}
