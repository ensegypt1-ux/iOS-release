import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/owner_api_client.dart';
import '../models/voucher_models.dart';
import '../widgets/pro_billing_toggle.dart';

class VoucherRepository {
  VoucherRepository(this._client);

  final OwnerApiClient _client;

  Future<VoucherValidationResult?> validateVoucher({
    required String code,
    required ProBillingChoice billingCycle,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/vouchers/validate',
        data: {
          'code': code.trim(),
          'billingCycle': billingCycle == ProBillingChoice.monthly
              ? 'monthly'
              : 'yearly',
        },
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return VoucherValidationResult.fromJson(data);
      }
      return null;
    } on DioException catch (e) {
      if (_isServiceDown(e)) {
        throw VoucherServiceUnavailableException();
      }
      _client.throwApi(e, fallback: 'Invalid code');
    }
  }

  Future<VoucherRedeemResult> redeemDurationVoucher({
    required String code,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/vouchers/redeem-duration',
        data: {'code': code.trim()},
      );
      final payload = response.data;
      final data = payload?['data'];
      final extended = data is Map<String, dynamic> && data['extended'] == true;
      return VoucherRedeemResult(
        success: payload?['success'] != false,
        extended: extended,
        message: payload?['message']?.toString(),
      );
    } on DioException catch (e) {
      if (_isServiceDown(e)) {
        throw VoucherServiceUnavailableException();
      }
      if (e.response?.data != null) {
        final api = ApiException.fromResponse(
          e.response!.data,
          statusCode: e.response?.statusCode,
          fallback: 'Invalid code',
        );
        return VoucherRedeemResult(success: false, message: api.message);
      }
      _client.throwApi(e, fallback: 'Failed to activate free period');
    }
  }

  /// Only true infrastructure outages — not invalid voucher codes (often 404).
  bool _isServiceDown(DioException e) {
    if (e.response == null) {
      return e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout;
    }
    final status = e.response?.statusCode;
    return status == 501 || status == 503;
  }
}

class VoucherServiceUnavailableException implements Exception {
  const VoucherServiceUnavailableException();
}
