import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../config/env.dart';
import '../../../core/l10n/app_strings.dart';
import '../../auth/providers/auth_providers.dart';
import '../../../theme/app_theme.dart';
import '../data/google_places_location_service.dart';

/// Google Maps + Places picker matching web [BranchLocationPicker] behavior.
///
/// Places/Geocoding go through the Mobile Gateway (Owner JWT).
/// Map tiles use the platform Maps SDK key only.
/// Emits lat/lng only (no place id / formatted address in parent payload).
class BranchLocationMapPicker extends ConsumerStatefulWidget {
  const BranchLocationMapPicker({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onLocationChange,
    required this.strings,
    required this.locale,
    this.disabled = false,
  });

  final double? latitude;
  final double? longitude;
  final ValueChanged<LatLng> onLocationChange;
  final AppStrings strings;
  final String locale;
  final bool disabled;

  @override
  ConsumerState<BranchLocationMapPicker> createState() =>
      _BranchLocationMapPickerState();
}

class _BranchLocationMapPickerState
    extends ConsumerState<BranchLocationMapPicker> {
  static const double _mapHeight = 220;

  final _searchController = TextEditingController();
  final _focusNode = FocusNode();

  /// Eager recognizers so pan/zoom win over the parent [SingleChildScrollView].
  final Set<Factory<OneSequenceGestureRecognizer>> _mapGestureRecognizers = {
    Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
  };

  GoogleMapController? _mapController;
  Timer? _debounce;
  List<GooglePlacePrediction> _predictions = const [];
  bool _searching = false;
  bool _resolving = false;
  bool _locating = false;
  bool _myLocationEnabled = false;
  String? _searchError;
  late LatLng _center;

  /// Stops autocomplete/geocode retries after auth/authorization failure.
  bool _mapsSearchBlocked = false;

  /// >0 while a programmatic camera animation is in progress.
  int _programmaticMoves = 0;

  GooglePlacesLocationService get _places =>
      ref.read(googlePlacesLocationServiceProvider);

  void _handleMapsError(Object error) {
    if (error is MapsLocationException) {
      if (error.blocksFurtherSearch) {
        _mapsSearchBlocked = true;
        _debounce?.cancel();
      }
      _searchError = widget.strings.t(error.messageKey);
      _predictions = const [];
      _searching = false;
      _resolving = false;
      return;
    }
    _searchError = widget.strings.t('branchMapsServiceError');
    _predictions = const [];
    _searching = false;
    _resolving = false;
  }

  @override
  void initState() {
    super.initState();
    _center = LatLng(
      widget.latitude ?? kDefaultBranchLatitude,
      widget.longitude ?? kDefaultBranchLongitude,
    );
  }

  @override
  void didUpdateWidget(covariant BranchLocationMapPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final lat = widget.latitude;
    final lng = widget.longitude;
    if (lat == null || lng == null) return;
    if (lat == oldWidget.latitude && lng == oldWidget.longitude) return;
    final next = LatLng(lat, lng);
    if ((next.latitude - _center.latitude).abs() <= 0.00001 &&
        (next.longitude - _center.longitude).abs() <= 0.00001) {
      return;
    }
    _center = next;
    unawaited(_animateCamera(next, updateSelection: false));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _mapController = null;
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _animateCamera(
    LatLng target, {
    required bool updateSelection,
  }) async {
    final controller = _mapController;
    if (controller == null) {
      _center = target;
      if (updateSelection) widget.onLocationChange(target);
      return;
    }
    _programmaticMoves++;
    try {
      await controller.animateCamera(CameraUpdate.newLatLng(target));
      if (!mounted) return;
      _center = target;
      if (updateSelection) {
        widget.onLocationChange(target);
        setState(() {});
      }
    } catch (_) {
      // Map disposed mid-animation — safe no-op.
    } finally {
      _programmaticMoves = (_programmaticMoves - 1).clamp(0, 1000);
    }
  }

  void _onCameraMove(CameraPosition position) {
    if (_programmaticMoves > 0 || widget.disabled) return;
    // Track center for idle emit only — do not notify parent every frame.
    _center = position.target;
  }

  void _onCameraIdle() {
    if (_programmaticMoves > 0 || widget.disabled) return;
    widget.onLocationChange(_center);
    if (mounted) setState(() {});
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (_mapsSearchBlocked) {
      setState(() {
        _predictions = const [];
        _searching = false;
        _searchError = widget.strings.t('branchMapsAuthFailed');
      });
      return;
    }
    _searchError = null;
    if (!kGoogleMapsSdkEnabled) {
      setState(() {
        _predictions = const [];
        _searchError = widget.strings.t('branchMapsUnavailable');
      });
      return;
    }
    if (value.trim().isEmpty) {
      setState(() {
        _predictions = const [];
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted || _mapsSearchBlocked) return;
      setState(() => _searching = true);
      try {
        final results = await _places.autocomplete(
          value,
          language: widget.locale,
        );
        if (!mounted) return;
        setState(() {
          _predictions = results;
          _searching = false;
          if (results.isEmpty && value.trim().isNotEmpty) {
            _searchError = widget.strings.t('deliverySettingsNoResults');
          } else {
            _searchError = null;
          }
        });
      } catch (e) {
        if (!mounted) return;
        setState(() => _handleMapsError(e));
      }
    });
  }

  Future<void> _selectPrediction(GooglePlacePrediction prediction) async {
    if (_mapsSearchBlocked) return;
    setState(() {
      _resolving = true;
      _predictions = const [];
      _searchController.text = prediction.description;
      _searchError = null;
    });
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final coords = await _places.placeDetails(
        prediction.placeId,
        language: widget.locale,
      );
      if (!mounted) return;
      setState(() => _resolving = false);
      if (coords == null) {
        setState(() {
          _searchError = widget.strings.t('branchMapsLocationFailed');
        });
        return;
      }
      final target = LatLng(coords.latitude, coords.longitude);
      await _animateCamera(target, updateSelection: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _handleMapsError(e));
    }
  }

  Future<void> _geocodeSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || !kGoogleMapsSdkEnabled || _mapsSearchBlocked) return;
    setState(() {
      _resolving = true;
      _searchError = null;
      _predictions = const [];
    });
    try {
      final coords = await _places.geocodeAddress(
        query,
        language: widget.locale,
      );
      if (!mounted) return;
      setState(() => _resolving = false);
      if (coords == null) {
        setState(() {
          _searchError = widget.strings.t('branchMapsLocationFailed');
        });
        return;
      }
      final target = LatLng(coords.latitude, coords.longitude);
      await _animateCamera(target, updateSelection: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _handleMapsError(e));
    }
  }

  Future<void> _goToCurrentLocation() async {
    if (widget.disabled || _locating) return;
    final s = widget.strings;
    setState(() {
      _locating = true;
      _searchError = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _searchError = s.t('branchLocationServicesDisabled');
          _myLocationEnabled = false;
        });
        return;
      }

      var status = await Permission.locationWhenInUse.status;
      if (status.isDenied) {
        status = await Permission.locationWhenInUse.request();
      }

      if (!mounted) return;

      if (status.isPermanentlyDenied || status.isRestricted) {
        setState(() {
          _searchError = s.t('branchLocationPermissionPermanentlyDenied');
          _myLocationEnabled = false;
        });
        return;
      }

      if (!status.isGranted && !status.isLimited) {
        setState(() {
          _searchError = s.t('branchLocationPermissionDenied');
          _myLocationEnabled = false;
        });
        return;
      }

      setState(() => _myLocationEnabled = true);

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;

      final target = LatLng(position.latitude, position.longitude);
      await _animateCamera(target, updateSelection: true);
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _searchError = s.t('branchLocationTimeout');
      });
    } on PermissionDeniedException {
      if (!mounted) return;
      setState(() {
        _searchError = s.t('branchLocationPermissionDenied');
        _myLocationEnabled = false;
      });
    } on LocationServiceDisabledException {
      if (!mounted) return;
      setState(() {
        _searchError = s.t('branchLocationServicesDisabled');
        _myLocationEnabled = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searchError = s.t('branchLocationUnavailable');
      });
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final isRtl = widget.locale == 'ar';

    if (!kGoogleMapsSdkEnabled) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.pageBackground,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.map_outlined, color: AppColors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                s.t('branchMapsUnavailable'),
                style: const TextStyle(fontSize: 13, color: AppColors.error),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.t('branchLocationSearchLabel'),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _searchController,
          focusNode: _focusNode,
          enabled: !widget.disabled && !_resolving && !_locating,
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          decoration: InputDecoration(
            hintText: s.t('branchLocationSearchPlaceholder'),
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _searching || _resolving
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    tooltip: s.t('branchLocationSearchAction'),
                    onPressed: widget.disabled ? null : _geocodeSearch,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                  ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.button),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.button),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
          onChanged: widget.disabled ? null : _onSearchChanged,
          onSubmitted: (_) => _geocodeSearch(),
        ),
        if (_predictions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: AppColors.border),
            ),
            constraints: const BoxConstraints(maxHeight: 180),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _predictions.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) {
                final p = _predictions[index];
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.place_outlined, size: 18),
                  title: Text(
                    p.mainText ?? p.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                  subtitle: p.secondaryText == null
                      ? null
                      : Text(
                          p.secondaryText!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                  onTap: () => _selectPrediction(p),
                );
              },
            ),
          ),
        if (_searchError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _searchError!,
              style: const TextStyle(fontSize: 11, color: AppColors.error),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: SizedBox(
            height: _mapHeight,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _center,
                    zoom: 14,
                  ),
                  onMapCreated: (controller) {
                    _mapController = controller;
                  },
                  onCameraMove: _onCameraMove,
                  onCameraIdle: _onCameraIdle,
                  gestureRecognizers: _mapGestureRecognizers,
                  scrollGesturesEnabled: !widget.disabled,
                  zoomGesturesEnabled: !widget.disabled,
                  rotateGesturesEnabled: !widget.disabled,
                  tiltGesturesEnabled: !widget.disabled,
                  myLocationEnabled: _myLocationEnabled,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  compassEnabled: false,
                  mapToolbarEnabled: false,
                  liteModeEnabled: false,
                ),
                // Center pin must never steal map gestures.
                const IgnorePointer(
                  child: _CenterPin(),
                ),
                PositionedDirectional(
                  end: 10,
                  bottom: 10,
                  child: Material(
                    elevation: 2,
                    color: Colors.white,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      tooltip: s.t('branchLocationCurrentLocation'),
                      onPressed: widget.disabled || _locating
                          ? null
                          : _goToCurrentLocation,
                      icon: _locating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.my_location,
                              color: AppColors.primary,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            s.t('branchLocationMapHint'),
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${_center.latitude.toStringAsFixed(5)}, '
            '${_center.longitude.toStringAsFixed(5)}',
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _CenterPin extends StatelessWidget {
  const _CenterPin();

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.location_pin,
      size: 42,
      color: AppColors.primary,
      shadows: [
        Shadow(
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }
}
