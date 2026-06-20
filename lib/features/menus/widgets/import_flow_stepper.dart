import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

enum ImportStepVisualState {
  pending,
  active,
  loading,
  complete,
  error,
}

class ImportStepData {
  const ImportStepData({
    required this.title,
    required this.state,
  });

  final String title;
  final ImportStepVisualState state;
}

/// Compact 4-step horizontal stepper for the AI menu import flow.
class ImportFlowStepper extends StatelessWidget {
  const ImportFlowStepper({
    super.key,
    required this.steps,
    this.showProgress = false,
  });

  final List<ImportStepData> steps;
  final bool showProgress;

  static const _green = Color(0xFF10B981);
  static const _greenFill = Color(0xFF059669);
  static const _errorSoft = Color(0xFFFCA5A5);
  static const _errorFill = Color(0xFFFEF2F2);

  @override
  Widget build(BuildContext context) {
    assert(steps.length >= 2);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                Expanded(
                  child: _StepColumn(step: steps[i]),
                ),
                if (i < steps.length - 1)
                  _StepConnector(
                    filled: _connectorFilled(steps[i].state, steps[i + 1].state),
                  ),
              ],
            ],
          ),
          if (showProgress) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: const LinearProgressIndicator(
                minHeight: 2,
                backgroundColor: AppColors.border,
                color: AppColors.accentPurple,
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _connectorFilled(
    ImportStepVisualState left,
    ImportStepVisualState right,
  ) {
    if (left == ImportStepVisualState.error) return false;
    return left == ImportStepVisualState.complete ||
        right == ImportStepVisualState.complete ||
        right == ImportStepVisualState.active ||
        right == ImportStepVisualState.loading;
  }
}

class _StepConnector extends StatelessWidget {
  const _StepConnector({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 2, right: 2),
      child: SizedBox(
        width: 8,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          height: 1.5,
          decoration: BoxDecoration(
            color: filled ? ImportFlowStepper._green : AppColors.border,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}

class _StepColumn extends StatelessWidget {
  const _StepColumn({required this.step});

  final ImportStepData step;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteFor(step.state);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepCircle(state: step.state),
        const SizedBox(height: 5),
        Text(
          step.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            height: 1.15,
            letterSpacing: -0.1,
            fontWeight: step.state == ImportStepVisualState.active ||
                    step.state == ImportStepVisualState.loading
                ? FontWeight.w600
                : FontWeight.w500,
            color: palette.title,
          ),
        ),
      ],
    );
  }

  _StepPalette _paletteFor(ImportStepVisualState state) {
    return switch (state) {
      ImportStepVisualState.complete => const _StepPalette(
          title: ImportFlowStepper._greenFill,
        ),
      ImportStepVisualState.active => const _StepPalette(
          title: AppColors.accentPurple,
        ),
      ImportStepVisualState.loading => const _StepPalette(
          title: AppColors.accentPurple,
        ),
      ImportStepVisualState.error => const _StepPalette(
          title: AppColors.error,
        ),
      ImportStepVisualState.pending => const _StepPalette(
          title: AppColors.textSubtle,
        ),
    };
  }
}

class _StepPalette {
  const _StepPalette({required this.title});

  final Color title;
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({required this.state});

  final ImportStepVisualState state;

  @override
  Widget build(BuildContext context) {
    const size = 22.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _backgroundFor(state),
        border: Border.all(
          color: _ringFor(state),
          width: state == ImportStepVisualState.pending ? 1.25 : 1.75,
        ),
        boxShadow: null,
      ),
      child: Center(child: _StepCircleContent(state: state)),
    );
  }

  Color _backgroundFor(ImportStepVisualState state) {
    return switch (state) {
      ImportStepVisualState.complete => ImportFlowStepper._greenFill,
      ImportStepVisualState.error => ImportFlowStepper._errorFill,
      ImportStepVisualState.active => const Color(0xFFF5F3FF),
      ImportStepVisualState.loading => const Color(0xFFF5F3FF),
      ImportStepVisualState.pending => AppColors.pageBackground,
    };
  }

  Color _ringFor(ImportStepVisualState state) {
    return switch (state) {
      ImportStepVisualState.complete => ImportFlowStepper._greenFill,
      ImportStepVisualState.error => ImportFlowStepper._errorSoft,
      ImportStepVisualState.active => AppColors.accentPurple,
      ImportStepVisualState.loading => AppColors.accentPurple,
      ImportStepVisualState.pending => AppColors.border,
    };
  }
}

class _StepCircleContent extends StatelessWidget {
  const _StepCircleContent({required this.state});

  final ImportStepVisualState state;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      ImportStepVisualState.complete => const Icon(
          Icons.check_rounded,
          size: 13,
          color: Colors.white,
        ),
      ImportStepVisualState.error => Icon(
          Icons.close_rounded,
          size: 12,
          color: AppColors.error.withValues(alpha: 0.9),
        ),
      ImportStepVisualState.loading => SizedBox(
          width: 11,
          height: 11,
          child: CircularProgressIndicator(
            strokeWidth: 1.75,
            color: AppColors.accentPurple.withValues(alpha: 0.9),
          ),
        ),
      ImportStepVisualState.active => Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.accentPurple,
            shape: BoxShape.circle,
          ),
        ),
      ImportStepVisualState.pending => Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: AppColors.border,
            shape: BoxShape.circle,
          ),
        ),
    };
  }
}
