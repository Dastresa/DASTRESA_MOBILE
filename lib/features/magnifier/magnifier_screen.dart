import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/localization/app_strings.dart';
import '../../app/theme/app_theme.dart';
class MagnifierScreen extends StatefulWidget {
  const MagnifierScreen({super.key});

  @override
  State<MagnifierScreen> createState() => _MagnifierScreenState();
}

class _MagnifierScreenState extends State<MagnifierScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  double _maxZoom = 1;
  double _minZoom = 1;
  double _zoom = 1;
  double _zoomAtGestureStart = 1;
  bool _initializing = true;
  bool _flashOn = false;
  bool _invert = false;
  bool _highContrast = false;
  String? _error;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initialize();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _initialize();
    }
  }

  Future<void> _initialize() async {
    if (!mounted) return;
    setState(() {
      _initializing = true;
      _error = null;
      _permissionDenied = false;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _initializing = false;
          _error = context.strings['magnifier_unavailable'];
        });
        return;
      }

      final selected = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        selected,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      final maxZoom = await _readZoom(
        () => controller.getMaxZoomLevel(),
        fallback: 8,
      );
      final minZoom = await _readZoom(
        () => controller.getMinZoomLevel(),
        fallback: 1,
      );
      setState(() {
        _controller = controller;
        _maxZoom = maxZoom <= 1 ? 8 : maxZoom;
        _minZoom = minZoom <= 0 ? 1 : minZoom;
        _zoom = _minZoom;
        _initializing = false;
      });
    } on CameraException catch (error) {
      if (!mounted) return;
      final denied = error.code == 'CameraAccessDenied' ||
          error.code == 'CameraAccessDeniedWithoutPrompt' ||
          error.code == 'CameraAccessRestricted' ||
          error.code == 'cameraPermission';
      setState(() {
        _initializing = false;
        _permissionDenied = denied;
        _error = denied
            ? context.strings['magnifier_denied']
            : context.strings['magnifier_error'];
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _error = context.strings['magnifier_error'];
      });
    }
  }

  Future<double> _readZoom(
    Future<double> Function() read, {
    required double fallback,
  }) async {
    try {
      final value = await read();
      return value.isFinite && value > 0 ? value : fallback;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null) return;
    final next = !_flashOn;
    try {
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashOn = next);
    } catch (_) {
      // Torch is unavailable on some cameras; keep the previous state.
    }
  }

  Future<void> _setZoom(double value) async {
    final controller = _controller;
    if (controller == null) return;
    final clamped = value.clamp(_minZoom, _maxZoom);
    try {
      await controller.setZoomLevel(clamped);
      if (mounted) setState(() => _zoom = clamped);
    } catch (_) {
      // Some devices reject intermediate zoom steps; ignore.
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _MagnifierHeader(
              title: strings['magnifier_title'],
              closeLabel: strings['close'],
              onClose: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_controller != null)
                    _FilteredPreview(
                      controller: _controller!,
                      invert: _invert,
                      highContrast: _highContrast,
                      onScaleStart: () => _zoomAtGestureStart = _zoom,
                      onScaleUpdate: (scale) =>
                          _setZoom(_zoomAtGestureStart * scale),
                    )
                  else if (_initializing)
                    const Center(child: CircularProgressIndicator())
                  else
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _permissionDenied
                                  ? Icons.no_photography_outlined
                                  : Icons.videocam_off_outlined,
                              size: 70,
                              color: Colors.white,
                            ),
                            const SizedBox(height: 18),
                            Text(
                              _error ?? strings['magnifier_error'],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                height: 1.7,
                                fontFamily: 'Vazirmatn',
                              ),
                            ),
                            const SizedBox(height: 22),
                            FilledButton.icon(
                              onPressed: _initialize,
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(strings['retry']),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_controller != null)
                    Positioned(
                      bottom: 16,
                      left: 20,
                      right: 20,
                      child: IgnorePointer(
                        child: Text(
                          strings['magnifier_hint'],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 15,
                            height: 1.6,
                            fontFamily: 'Vazirmatn',
                            shadows: const [
                              Shadow(blurRadius: 6, color: Colors.black),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_controller != null)
              _MagnifierControls(
                flashOn: _flashOn,
                invert: _invert,
                highContrast: _highContrast,
                zoom: _zoom,
                minZoom: _minZoom,
                maxZoom: _maxZoom,
                onFlash: _toggleFlash,
                onInvert: () => setState(() => _invert = !_invert),
                onHighContrast: () =>
                    setState(() => _highContrast = !_highContrast),
                onZoomChanged: _setZoom,
                labels: {
                  'flash': strings['magnifier_flash'],
                  'invert': strings['magnifier_invert'],
                  'contrast': strings['magnifier_contrast'],
                  'zoom': strings['magnifier_reset_zoom'],
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _FilteredPreview extends StatelessWidget {
  const _FilteredPreview({
    required this.controller,
    required this.invert,
    required this.highContrast,
    required this.onScaleStart,
    required this.onScaleUpdate,
  });

  final CameraController controller;
  final bool invert;
  final bool highContrast;
  final VoidCallback onScaleStart;
  final ValueChanged<double> onScaleUpdate;

  @override
  Widget build(BuildContext context) {
    Widget preview = CameraPreview(controller);
    if (highContrast) {
      preview = ColorFiltered(
        colorFilter: const ColorFilter.matrix(highContrastColorMatrix),
        child: preview,
      );
    }
    if (invert) {
      preview = ColorFiltered(
        colorFilter: const ColorFilter.matrix(invertColorMatrix),
        child: preview,
      );
    }
    return Semantics(
      label: context.strings['magnifier_title'],
      image: true,
      child: GestureDetector(
        onScaleStart: (_) => onScaleStart(),
        onScaleUpdate: (details) => onScaleUpdate(details.scale),
        child: preview,
      ),
    );
  }
}

class _MagnifierHeader extends StatelessWidget {
  const _MagnifierHeader({
    required this.title,
    required this.closeLabel,
    required this.onClose,
  });

  final String title;
  final String closeLabel;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            tooltip: closeLabel,
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                fontFamily: 'Vazirmatn',
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _MagnifierControls extends StatelessWidget {
  const _MagnifierControls({
    required this.flashOn,
    required this.invert,
    required this.highContrast,
    required this.zoom,
    required this.minZoom,
    required this.maxZoom,
    required this.onFlash,
    required this.onInvert,
    required this.onHighContrast,
    required this.onZoomChanged,
    required this.labels,
  });

  final bool flashOn;
  final bool invert;
  final bool highContrast;
  final double zoom;
  final double minZoom;
  final double maxZoom;
  final VoidCallback onFlash;
  final VoidCallback onInvert;
  final VoidCallback onHighContrast;
  final ValueChanged<double> onZoomChanged;
  final Map<String, String> labels;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFF0B0F14),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Wrap(
                alignment: WrapAlignment.spaceEvenly,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ToggleButton(
                    icon: flashOn
                        ? Icons.flashlight_on_rounded
                        : Icons.flashlight_off_rounded,
                    label: labels['flash']!,
                    selected: flashOn,
                    onTap: onFlash,
                  ),
                  _ToggleButton(
                    icon: Icons.invert_colors_rounded,
                    label: labels['invert']!,
                    selected: invert,
                    onTap: onInvert,
                  ),
                  _ToggleButton(
                    icon: Icons.contrast_rounded,
                    label: labels['contrast']!,
                    selected: highContrast,
                    onTap: onHighContrast,
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(Icons.zoom_out_rounded,
                      color: Colors.white70, size: 22),
                  Expanded(
                    child: Slider(
                      value: zoom.clamp(minZoom, maxZoom),
                      min: minZoom,
                      max: maxZoom,
                      onChanged: onZoomChanged,
                      semanticFormatterCallback: (value) =>
                          '${value.toStringAsFixed(1)}×',
                    ),
                  ),
                  Icon(Icons.zoom_in_rounded, color: Colors.white70, size: 22),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minWidth: 96, minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF2A3B4C)
                : const Color(0xFF161E27),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? const Color(0xFF7FD1C4) : Colors.white24,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? const Color(0xFF7FD1C4) : Colors.white,
                size: 26,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? const Color(0xFF7FD1C4) : Colors.white,
                  fontSize: 13,
                  fontFamily: 'Vazirmatn',
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
