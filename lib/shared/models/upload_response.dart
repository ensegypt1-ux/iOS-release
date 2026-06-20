class UploadResponse {
  const UploadResponse({
    this.url,
    this.filename,
    this.message,
    this.size,
    this.type,
  });

  final String? url;
  final String? filename;
  final String? message;
  final int? size;
  final String? type;

  factory UploadResponse.fromJson(Map<String, dynamic> json) {
    return UploadResponse(
      url: json['url']?.toString(),
      filename: json['filename']?.toString(),
      message: json['message']?.toString(),
      size: (json['size'] as num?)?.toInt(),
      type: json['type']?.toString(),
    );
  }
}
