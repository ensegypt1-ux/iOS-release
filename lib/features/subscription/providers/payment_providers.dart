import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../data/payment_repository.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(ref.watch(apiClientProvider));
});

final verifykitRepositoryProvider = Provider<VerifykitRepository>((ref) {
  return VerifykitRepository(ref.watch(apiClientProvider));
});
