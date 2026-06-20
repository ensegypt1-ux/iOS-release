import 'package:dio/dio.dart';

import '../../../shared/models/upload_response.dart';
import '../../../core/network/owner_api_client.dart';

class UploadRepository {
  UploadRepository(this._client);

  final OwnerApiClient _client;

  /// Upload types match web dashboard usage on owner routes.
  Future<UploadResponse> uploadFile({
    required String filePath,
    required String type,
    String? fileName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'type': type,
        'file': await MultipartFile.fromFile(
          filePath,
          filename: fileName,
        ),
      });
      final response = await _client.postMultipart<Map<String, dynamic>>(
        '/owner/upload',
        formData: formData,
      );
      final upload = UploadResponse.fromJson(response.data ?? {});
      return upload;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Upload failed');
    }
  }
}
