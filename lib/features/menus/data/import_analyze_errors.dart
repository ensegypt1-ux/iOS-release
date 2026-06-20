import '../../../core/network/api_exception.dart';

/// Maps analyze/import API failures to user-facing copy.
class ImportAnalyzeFailure {
  const ImportAnalyzeFailure({
    required this.title,
    required this.message,
    this.help,
    this.code,
  });

  final String title;
  final String message;
  final String? help;
  final String? code;

  static ImportAnalyzeFailure fromException(
    Object error,
    String Function(String key) t,
  ) {
    if (error is ApiException) {
      final code = error.errorType;
      return ImportAnalyzeFailure(
        title: t('importErrorTitle'),
        message: error.message,
        help: _helpForCode(code, t) ?? t('importErrorHelp'),
        code: code,
      );
    }

    final raw = error.toString();
    if (raw.contains('No categories') || raw.contains('empty_result')) {
      return ImportAnalyzeFailure(
        title: t('importErrorTitle'),
        message: t('importErrorNoItems'),
        help: t('importErrorHelp'),
        code: 'empty_result',
      );
    }

    return ImportAnalyzeFailure(
      title: t('importErrorTitle'),
      message: raw,
      help: t('importErrorHelp'),
    );
  }

  static String? _helpForCode(String? code, String Function(String key) t) {
    return switch (code) {
      'IMPORT_TIMEOUT' || 'timeout' => t('importErrorTimeoutHelp'),
      'IMPORT_INVALID_RESPONSE' ||
      'invalid_response' ||
      'empty_result' =>
        t('importErrorHelp'),
      'IMPORT_WEBHOOK_FAILED' ||
      'IMPORT_ANALYZE_FAILED' ||
      'network' =>
        t('importErrorConnectionHelp'),
      _ => null,
    };
  }

  /// Short label for stepper status line (max ~24 chars).
  String stepperStatus(String Function(String key) t) {
    if (code == 'IMPORT_TIMEOUT' || code == 'timeout') {
      return t('importStepStatusTimeout');
    }
    if (code == 'empty_result' ||
        code == 'IMPORT_INVALID_RESPONSE' ||
        code == 'invalid_response') {
      return t('importStepStatusNoItems');
    }
    if (code == 'IMPORT_WEBHOOK_FAILED' ||
        code == 'network' ||
        code == 'IMPORT_ANALYZE_FAILED') {
      return t('importStepStatusConnection');
    }
    return message.length > 28 ? '${message.substring(0, 28)}…' : message;
  }
}
