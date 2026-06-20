import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../data/voucher_repository.dart';

final voucherRepositoryProvider = Provider<VoucherRepository>((ref) {
  return VoucherRepository(ref.watch(apiClientProvider));
});
