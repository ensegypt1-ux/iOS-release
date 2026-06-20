import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/import_analyze_errors.dart';
import '../data/import_bulk_save_result.dart';
import '../data/import_currency_utils.dart';
import '../data/import_category_utils.dart';
import '../data/import_duplicate_utils.dart';
import '../data/import_image_quality.dart';
import '../data/import_issue_utils.dart';
import '../data/import_save_plan.dart';
import '../data/import_snapshot.dart';
import '../data/menu_display_name.dart';
import '../menu_health/menu_owner_refresh.dart';
import '../data/menu_import_repository.dart';
import '../widgets/import_flow_stepper.dart';
import '../widgets/import_image_preview.dart';
import '../widgets/import_review_panel.dart';

enum _ImportStep {
  upload,
  processing,
  review,
  saving,
  done,
  error,
  saveFailed,
}

class MenuImportScreen extends ConsumerStatefulWidget {
  const MenuImportScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuImportScreen> createState() => _MenuImportScreenState();
}

class _MenuImportScreenState extends ConsumerState<MenuImportScreen> {
  _ImportStep _step = _ImportStep.upload;
  String? _previewPath;
  ImportImageQualityReport? _qualityReport;
  bool _checkingQuality = false;
  ImportAnalyzeFailure? _analyzeFailure;
  List<ImportReviewCategory> _categories = [];
  String? _error;
  bool _saving = false;
  ImportBulkSaveResult? _saveResult;
  Timer? _processingTimer;
  Timer? _savingTimer;
  int _processingMsgIndex = 0;
  int _savingMsgIndex = 0;
  String _menuCurrency = kDefaultMenuCurrency;
  MenuModel? _menuDetail;
  MenuSnapshot? _menuSnapshot;
  int _skippedDuplicates = 0;
  final _reviewPanelKey = GlobalKey<ImportReviewPanelState>();

  static const _processingMsgKeys = [
    'importProcessingMsg1',
    'importProcessingMsg2',
    'importProcessingMsg3',
  ];

  static const _savingMsgKeys = [
    'importSavingMsg1',
    'importSavingMsg2',
    'importSavingMsg3',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMenuContext());
  }

  Future<void> _loadMenuContext() async {
    try {
      final detail = await ref
          .read(menusRepositoryProvider)
          .fetchMenuDetail(widget.menuId);
      if (!mounted) return;
      final menuCurrency = resolveMenuCurrency(detail.menu.currency);
      setState(() {
        _menuDetail = detail.menu;
        _menuCurrency = menuCurrency;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _menuCurrency = kDefaultMenuCurrency;
      });
    }
  }

  String _importTargetMenuName(String locale) {
    final menu = _menuDetail;
    if (menu == null) return '';
    return menuDisplayName(menu, locale);
  }

  @override
  void dispose() {
    _processingTimer?.cancel();
    _savingTimer?.cancel();
    super.dispose();
  }

  void _startProcessingMessages() {
    _processingTimer?.cancel();
    _processingMsgIndex = 0;
    _processingTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      if (!mounted) return;
      setState(() {
        _processingMsgIndex =
            (_processingMsgIndex + 1) % _processingMsgKeys.length;
      });
    });
  }

  void _stopProcessingMessages() {
    _processingTimer?.cancel();
    _processingTimer = null;
  }

  void _startSavingMessages() {
    _savingTimer?.cancel();
    _savingMsgIndex = 0;
    _savingTimer = Timer.periodic(const Duration(milliseconds: 2400), (_) {
      if (!mounted) return;
      setState(() {
        _savingMsgIndex = (_savingMsgIndex + 1) % _savingMsgKeys.length;
      });
    });
  }

  void _stopSavingMessages() {
    _savingTimer?.cancel();
    _savingTimer = null;
  }

  bool get _supportsCamera =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _pickImage(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 92,
    );
    if (file == null) return;
    setState(() {
      _previewPath = file.path;
      _qualityReport = null;
      _checkingQuality = true;
      _error = null;
      _step = _ImportStep.upload;
    });
    final report = await analyzeImportImageQuality(file.path);
    if (!mounted) return;
    setState(() {
      _qualityReport = report;
      _checkingQuality = false;
    });
  }

  void _clearFile() {
    setState(() {
      _previewPath = null;
      _qualityReport = null;
      _checkingQuality = false;
      _analyzeFailure = null;
      _categories = [];
      _error = null;
      _menuSnapshot = null;
      _skippedDuplicates = 0;
      _saveResult = null;
      _step = _ImportStep.upload;
    });
  }

  Future<void> _analyze() async {
    if (_previewPath == null) return;
    setState(() {
      _step = _ImportStep.processing;
      _error = null;
      _analyzeFailure = null;
    });
    _startProcessingMessages();
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    try {
      final result =
          await ref.read(menuImportRepositoryProvider).analyzeMenuImage(
                menuId: widget.menuId,
                filePath: _previewPath!,
                locale: locale,
              );
      _stopProcessingMessages();
      var categories = consolidateImportCategories(result.categories);
      final snapshot = await fetchMenuSnapshot(
        ref,
        menuId: widget.menuId,
        locale: locale,
      );
      annotateImportDuplicates(
        categories: categories,
        snapshot: snapshot,
      );
      sortCategoriesByIssues(categories);
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _menuSnapshot = snapshot;
        _step = _ImportStep.review;
      });
    } catch (e) {
      _stopProcessingMessages();
      final failure = ImportAnalyzeFailure.fromException(e, s.t);
      setState(() {
        _analyzeFailure = failure;
        _error = failure.message;
        _step = _ImportStep.error;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;

    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final skippedBefore = countSkippedDuplicates(_categories);

    setState(() {
      _step = _ImportStep.saving;
      _saving = true;
      _error = null;
    });
    _startSavingMessages();

    try {
      final plan = buildImportSavePlan(_categories);
      if (plan.bulkCategories.isEmpty && plan.existingCategoryItems.isEmpty) {
        throw Exception(s.t('importNoItems'));
      }

      final result = await ref.read(menuImportRepositoryProvider).saveImport(
            menuId: widget.menuId,
            categories: _categories,
            locale: locale,
            skippedDuplicates: skippedBefore,
          );

      if (!mounted) return;

      _stopSavingMessages();
      refreshMenuOwnerData(ref, widget.menuId);

      setState(() {
        _saveResult = result;
        _skippedDuplicates = result.itemsSkipped;
        _step = _ImportStep.done;
        _saving = false;
      });
    } catch (e) {
      if (!mounted) return;
      _stopSavingMessages();
      final message = e is ApiException ? e.message : e.toString();
      setState(() {
        _error = message;
        _step = _ImportStep.saveFailed;
        _saving = false;
      });
    }
  }

  void _backToReview() {
    setState(() {
      _step = _ImportStep.review;
      _error = null;
    });
  }

  List<ImportStepData> _stepperSteps(AppStrings s) {
    ImportStepVisualState uploadState;
    ImportStepVisualState analyzeState;
    ImportStepVisualState reviewState;
    ImportStepVisualState saveState;

    switch (_step) {
      case _ImportStep.upload:
        uploadState = ImportStepVisualState.active;
        analyzeState = ImportStepVisualState.pending;
        reviewState = ImportStepVisualState.pending;
        saveState = ImportStepVisualState.pending;
      case _ImportStep.processing:
        uploadState = ImportStepVisualState.complete;
        analyzeState = ImportStepVisualState.loading;
        reviewState = ImportStepVisualState.pending;
        saveState = ImportStepVisualState.pending;
      case _ImportStep.error:
        uploadState = ImportStepVisualState.complete;
        analyzeState = ImportStepVisualState.error;
        reviewState = ImportStepVisualState.pending;
        saveState = ImportStepVisualState.pending;
      case _ImportStep.review:
        uploadState = ImportStepVisualState.complete;
        analyzeState = ImportStepVisualState.complete;
        reviewState = ImportStepVisualState.active;
        saveState = ImportStepVisualState.pending;
      case _ImportStep.saving:
        uploadState = ImportStepVisualState.complete;
        analyzeState = ImportStepVisualState.complete;
        reviewState = ImportStepVisualState.complete;
        saveState = ImportStepVisualState.loading;
      case _ImportStep.saveFailed:
        uploadState = ImportStepVisualState.complete;
        analyzeState = ImportStepVisualState.complete;
        reviewState = ImportStepVisualState.complete;
        saveState = ImportStepVisualState.error;
      case _ImportStep.done:
        uploadState = ImportStepVisualState.complete;
        analyzeState = ImportStepVisualState.complete;
        reviewState = ImportStepVisualState.complete;
        saveState = ImportStepVisualState.complete;
    }

    return [
      ImportStepData(
        title: s.t('importStepUpload'),
        state: uploadState,
      ),
      ImportStepData(
        title: s.t('importStepProcessing'),
        state: analyzeState,
      ),
      ImportStepData(
        title: s.t('importStepReview'),
        state: reviewState,
      ),
      ImportStepData(
        title: s.t('importStepSave'),
        state: saveState,
      ),
    ];
  }

  Widget _buildFlowStepper(AppStrings s) {
    final steps = _stepperSteps(s);
    final showProgress = _step == _ImportStep.processing || _step == _ImportStep.saving;
    return ImportFlowStepper(steps: steps, showProgress: showProgress);
  }

  void _goToItems() {
    refreshMenuOwnerData(ref, widget.menuId);
    context.go('/menus/${widget.menuId}/items');
  }

  void _goToCategories() {
    refreshMenuOwnerData(ref, widget.menuId);
    context.go('/menus/${widget.menuId}/categories');
  }

  Widget _buildSaving(AppStrings s) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.accentPurple.withValues(alpha: 0.22),
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3FF),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accentPurple.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Icon(
                    Icons.cloud_upload_rounded,
                    color: AppColors.accentPurple,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              s.t('importSavingTitle'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                s.t(_savingMsgKeys[_savingMsgIndex]),
                key: ValueKey(_savingMsgIndex),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentPurple,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.t('importSavingHint'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSubtle,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: const LinearProgressIndicator(minHeight: 4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveFailed(AppStrings s) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 48,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                s.t('importSaveFailedTitle'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                s.t('importSaveFailedSubtitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.error,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          label: s.t('importRetrySave'),
          onPressed: _save,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSecondaryButton(
          label: s.t('importBackToReview'),
          onPressed: _backToReview,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: _clearFile,
          child: Text(s.t('importNewUpload')),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    if (_error == null ||
        (_step != _ImportStep.review && _step != _ImportStep.saveFailed)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.error.withValues(alpha: 0.25),
          ),
        ),
        child: Text(
          _error!,
          style: const TextStyle(fontSize: 12, color: AppColors.error),
        ),
      ),
    );
  }

  Widget _buildUpload(AppStrings s) {
    const sectionGap = 20.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.t('importUploadTitle'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          s.t('importUploadDescription'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary.withValues(alpha: 0.9),
            height: 1.45,
          ),
        ),
        const SizedBox(height: sectionGap),
        if (_previewPath == null)
          _ImportUploadDropzone(
            s: s,
            supportsCamera: _supportsCamera,
            onPickGallery: () => _pickImage(ImageSource.gallery),
            onPickCamera: () => _pickImage(ImageSource.camera),
          )
        else ...[
          ImportImagePreview(
            imagePath: _previewPath!,
            zoomHint: s.t('importPinchToZoom'),
            removeLabel: s.t('importNewUpload'),
            onRemove: _clearFile,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.image_outlined,
                size: 16,
                color: AppColors.textSubtle,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _fileName(_previewPath!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _pickImage(ImageSource.gallery),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  s.t('importReplaceImage'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (_supportsCamera) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ImportSourceButton(
                    icon: Icons.photo_library_outlined,
                    label: s.t('pickFromGallery'),
                    onTap: () => _pickImage(ImageSource.gallery),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ImportSourceButton(
                    icon: Icons.photo_camera_outlined,
                    label: s.t('pickFromCamera'),
                    onTap: () => _pickImage(ImageSource.camera),
                  ),
                ),
              ],
            ),
          ],
        ],
        if (_checkingQuality) ...[
          const SizedBox(height: sectionGap),
          const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ],
        if (_qualityReport?.hasWarnings == true) ...[
          const SizedBox(height: sectionGap),
          _ImportQualityWarnings(
            s: s,
            report: _qualityReport!,
          ),
        ],
        const SizedBox(height: sectionGap),
        Column(
          children: [
            _ImportTipChip(text: s.t('importUploadTip1')),
            const SizedBox(height: 8),
            _ImportTipChip(text: s.t('importUploadTip2')),
            const SizedBox(height: 8),
            _ImportTipChip(text: s.t('importUploadTip3')),
          ],
        ),
        const SizedBox(height: sectionGap),
        AppPrimaryButton(
          label: s.t('importStartAnalysis'),
          onPressed: _previewPath == null || _checkingQuality ? null : _analyze,
        ),
      ],
    );
  }

  String _fileName(String path) {
    final parts = path.replaceAll('\\', '/').split('/');
    return parts.isNotEmpty ? parts.last : path;
  }

  Widget _buildProcessing(AppStrings s) {
    return Column(
      children: [
        const SizedBox(
          width: 40,
          height: 40,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.accentPurple,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          s.t('importProcessingTitle'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            s.t(_processingMsgKeys[_processingMsgIndex]),
            key: ValueKey(_processingMsgIndex),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.t('importProcessingHint'),
          style: const TextStyle(fontSize: 11, color: AppColors.textSubtle),
        ),
        if (_previewPath != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Opacity(
            opacity: 0.85,
            child: ImportImagePreview(
              imagePath: _previewPath!,
              maxHeightFraction: 0.35,
              minHeight: 140,
              showZoomHint: false,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: const LinearProgressIndicator(minHeight: 4),
        ),
      ],
    );
  }

  Widget _buildDone(AppStrings s) {
    final result = _saveResult;
    final cats = result?.categoriesCreated ?? 0;
    final items = result?.itemsCreated ?? 0;
    final skipped = result?.itemsSkipped ?? _skippedDuplicates;
    final warnings = result?.warnings ?? const <String>[];
    final isPartial = result?.partial == true;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isPartial
                ? const Color(0xFFFFFBEB)
                : const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isPartial
                  ? const Color(0xFFFDE68A)
                  : const Color(0xFFA7F3D0),
            ),
          ),
          child: Column(
            children: [
              Icon(
                isPartial
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_rounded,
                color: isPartial
                    ? const Color(0xFFD97706)
                    : const Color(0xFF10B981),
                size: 48,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                isPartial ? s.t('importDonePartial') : s.t('importDone'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                isPartial
                    ? s.t('importDonePartialSubtitle')
                    : s.t('importDoneSubtitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _DoneStatRow(
          icon: Icons.category_outlined,
          text: s.t('importDoneCatsCreated').replaceAll('{n}', '$cats'),
        ),
        const SizedBox(height: 6),
        _DoneStatRow(
          icon: Icons.restaurant_rounded,
          text: s.t('importDoneItemsCreated').replaceAll('{n}', '$items'),
        ),
        if (skipped > 0) ...[
          const SizedBox(height: 6),
          _DoneStatRow(
            icon: Icons.content_copy_outlined,
            text: s.t('importDoneSkipped').replaceAll('{n}', '$skipped'),
            muted: true,
          ),
        ],
        if (warnings.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('importDoneWarningsTitle'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                ...warnings.take(5).map(
                      (w) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '\u2022 $w',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          label: s.t('importGoToItems'),
          onPressed: _goToItems,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSecondaryButton(
          label: s.t('importReviewCategoriesBtn'),
          onPressed: _goToCategories,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: _clearFile,
          child: Text(s.t('importNewUpload')),
        ),
      ],
    );
  }

  Widget _buildError(AppStrings s) {
    final failure = _analyzeFailure;
    final message = failure?.message ?? _error ?? s.t('importErrorSubtitle');
    final help = failure?.help ?? s.t('importErrorHelp');

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7F7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.error.withValues(alpha: 0.14),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.error.withValues(alpha: 0.85),
                  size: 22,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                help,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary.withValues(alpha: 0.9),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AppPrimaryButton(
          label: s.t('importRetry'),
          onPressed: _previewPath == null ? _clearFile : _analyze,
        ),
        const SizedBox(height: 10),
        AppSecondaryButton(
          label: s.t('importNewUpload'),
          onPressed: _clearFile,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final usesExpandedBody =
        _step == _ImportStep.review || _step == _ImportStep.saving;

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('importTitle'),
      backEnabled: false,
      body: Padding(
        padding: shellTabContentPadding(context).copyWith(
          top: 24,
          bottom: usesExpandedBody
              ? 0
              : catalogScrollBottomPadding(context, hasFab: false) + 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildFlowStepper(s),
            const SizedBox(height: 20),
            if (!usesExpandedBody &&
                _step != _ImportStep.done &&
                _step != _ImportStep.saveFailed &&
                _step != _ImportStep.error) ...[
              Text(
                s.t('importSubtitle'),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary.withValues(alpha: 0.88),
                    ),
              ),
              const SizedBox(height: 20),
            ],
            if (_step == _ImportStep.review) _buildErrorBanner(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: switch (_step) {
                  _ImportStep.review => ImportReviewPanel(
                      key: _reviewPanelKey,
                      categories: _categories,
                      locale: locale,
                      menuName: _importTargetMenuName(locale),
                      menuCurrency: _menuCurrency,
                      menuSnapshot: _menuSnapshot,
                      onChanged: () => setState(() {}),
                      onSave: _save,
                      saving: _saving,
                    ),
                  _ImportStep.saving => KeyedSubtree(
                      key: const ValueKey('saving'),
                      child: _buildSaving(s),
                    ),
                  _ => SingleChildScrollView(
                      key: ValueKey(_step.name),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: switch (_step) {
                        _ImportStep.upload => _buildUpload(s),
                        _ImportStep.processing => _buildProcessing(s),
                        _ImportStep.done => _buildDone(s),
                        _ImportStep.error => _buildError(s),
                        _ImportStep.saveFailed => _buildSaveFailed(s),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoneStatRow extends StatelessWidget {
  const _DoneStatRow({
    required this.icon,
    required this.text,
    this.muted = false,
  });

  final IconData icon;
  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: muted ? AppColors.textSubtle : const Color(0xFF059669),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: muted ? AppColors.textSecondary : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ImportUploadDropzone extends StatelessWidget {
  const _ImportUploadDropzone({
    required this.s,
    required this.supportsCamera,
    required this.onPickGallery,
    required this.onPickCamera,
  });

  final AppStrings s;
  final bool supportsCamera;
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.accentPurple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.cloud_upload_outlined,
              size: 32,
              color: AppColors.accentPurple.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.t('importDropzoneTitle'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.t('importDropzoneHint'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSubtle.withValues(alpha: 0.9),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          if (supportsCamera)
            Row(
              children: [
                Expanded(
                  child: _ImportSourceButton(
                    icon: Icons.photo_camera_outlined,
                    label: s.t('pickFromCamera'),
                    onTap: onPickCamera,
                    filled: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ImportSourceButton(
                    icon: Icons.photo_library_outlined,
                    label: s.t('pickFromGallery'),
                    onTap: onPickGallery,
                    filled: true,
                  ),
                ),
              ],
            )
          else
            _ImportSourceButton(
              icon: Icons.photo_library_outlined,
              label: s.t('pickFromGallery'),
              onTap: onPickGallery,
              filled: true,
            ),
        ],
      ),
    );
  }
}

class _ImportSourceButton extends StatelessWidget {
  const _ImportSourceButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled
          ? AppColors.accentPurple.withValues(alpha: 0.08)
          : AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: filled
                  ? AppColors.accentPurple.withValues(alpha: 0.22)
                  : AppColors.border.withValues(alpha: 0.75),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: filled ? AppColors.accentPurple : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color:
                        filled ? AppColors.accentPurple : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImportTipChip extends StatelessWidget {
  const _ImportTipChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '\u2022',
            style: TextStyle(
              color: AppColors.accentPurple.withValues(alpha: 0.85),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: AppColors.textSecondary.withValues(alpha: 0.88),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportQualityWarnings extends StatelessWidget {
  const _ImportQualityWarnings({
    required this.s,
    required this.report,
  });

  final AppStrings s;
  final ImportImageQualityReport report;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: Color(0xFFD97706),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.t('importQualityAccuracyWarning'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...report.issues.map(
            (issue) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '\u2022 ${qualityIssueLabel(issue, s.t)}',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary.withValues(alpha: 0.92),
                  height: 1.35,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
