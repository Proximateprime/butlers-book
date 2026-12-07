import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'appliance_diagrams.dart';
import 'diagram_painter.dart';
import 'repair_visual_map.dart';

/// Diagram, exploded view or camera outline for one repair target.
enum RepairVisualMode { diagram, exploded, camera }

const repairVisualTypicalCaption = 'Typical layout, not your exact model.';
const repairVisualCameraCaption =
    'Drag and pinch the outline to line it up with your machine. The camera '
    'only shows the picture. It does not track or check anything.';
const repairVisualCameraFallback =
    "The camera isn't available here, so this is the diagram instead.";
const repairVisualTechnicianLine =
    "Technician only. This part sits behind a screwed panel. Don't open it.";

IconData repairActionIcon(RepairAction action) => switch (action) {
      RepairAction.look => Icons.visibility_outlined,
      RepairAction.pull => Icons.open_in_full,
      RepairAction.clean => Icons.cleaning_services_outlined,
      RepairAction.press => Icons.touch_app_outlined,
      RepairAction.turn => Icons.rotate_right,
      RepairAction.straighten => Icons.straighten,
      RepairAction.unplug => Icons.power_off_outlined,
      RepairAction.technicianOnly => Icons.lock_outline,
    };

/// Card that shows where a repair step happens.
///
/// Display only. It never changes the diagnosis or the steps.
class RepairVisualCard extends StatefulWidget {
  const RepairVisualCard({
    required this.visual,
    this.stepLabel,
    this.canvasHeight = 240,
    this.initialMode = RepairVisualMode.diagram,
    super.key,
  });

  final RepairVisual visual;

  /// Short line above the picture, like `Step 2 of 5`.
  final String? stepLabel;
  final double canvasHeight;
  final RepairVisualMode initialMode;

  @override
  State<RepairVisualCard> createState() => _RepairVisualCardState();
}

class _RepairVisualCardState extends State<RepairVisualCard>
    with TickerProviderStateMixin {
  late RepairVisualMode _mode = widget.initialMode;
  late final AnimationController _explode = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    value: widget.initialMode == RepairVisualMode.exploded ? 1 : 0,
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  String? _selectedPartId;

  bool get _canExplode {
    final diagram = widget.visual.diagram;
    return diagram != null && diagram.parts.any((p) => p.canExplode);
  }

  @override
  void initState() {
    super.initState();
    _pulse.reverse(from: 1);
  }

  @override
  void didUpdateWidget(RepairVisualCard old) {
    super.didUpdateWidget(old);
    final changed = old.visual.diagramId != widget.visual.diagramId ||
        old.visual.partIds.join(',') != widget.visual.partIds.join(',');
    if (changed) {
      _selectedPartId = null;
      _pulse.reverse(from: 1);
      if (_mode == RepairVisualMode.exploded) {
        _explode.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _explode.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _setMode(RepairVisualMode mode) {
    setState(() {
      _mode = mode;
      _selectedPartId = null;
    });
    if (mode == RepairVisualMode.exploded) {
      _explode.forward(from: 0);
    } else if (mode == RepairVisualMode.diagram) {
      _explode.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final diagram = widget.visual.diagram;
    if (diagram == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final visual = widget.visual;
    final partNames = [
      for (final id in visual.partIds)
        if (diagram.part(id) != null) diagram.part(id)!.label,
    ];
    final selected =
        _selectedPartId == null ? null : diagram.part(_selectedPartId!);

    return Container(
      key: const Key('repair-visual-card'),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _ActionBadge(action: visual.action),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.stepLabel ?? diagram.title,
                  key: const Key('repair-visual-title'),
                  style: text.labelLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<RepairVisualMode>(
            key: const Key('repair-visual-modes'),
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            segments: [
              const ButtonSegment(
                value: RepairVisualMode.diagram,
                label: Text('Diagram', key: Key('repair-visual-mode-diagram')),
                icon: Icon(Icons.schema_outlined, size: 18),
              ),
              ButtonSegment(
                value: RepairVisualMode.exploded,
                enabled: _canExplode,
                label: const Text(
                  'Exploded',
                  key: Key('repair-visual-mode-exploded'),
                ),
                icon: const Icon(Icons.view_in_ar_outlined, size: 18),
              ),
              const ButtonSegment(
                value: RepairVisualMode.camera,
                label: Text('AR camera', key: Key('repair-visual-mode-camera')),
                icon: Icon(Icons.photo_camera_outlined, size: 18),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => _setMode(s.first),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: widget.canvasHeight,
            child: _mode == RepairVisualMode.camera
                ? RepairArCameraView(
                    key: ValueKey('ar-${diagram.id}'),
                    diagram: diagram,
                    highlighted: visual.partIds.toSet(),
                  )
                : _DiagramCanvas(
                    diagram: diagram,
                    highlighted: visual.partIds.toSet(),
                    explode: _explode,
                    pulse: _pulse,
                    selectedPartId: _selectedPartId,
                    onTapPart: (id) => setState(
                      () => _selectedPartId = _selectedPartId == id ? null : id,
                    ),
                  ),
          ),
          const SizedBox(height: 6),
          if (visual.technicianOnly)
            Container(
              key: const Key('repair-visual-tech-only'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, size: 18, color: scheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      repairVisualTechnicianLine,
                      style: text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          if (partNames.isNotEmpty && !visual.technicianOnly)
            Text(
              partNames.join(' · '),
              key: const Key('repair-visual-parts'),
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          if (selected != null)
            Text(
              'You tapped: ${selected.label}',
              key: const Key('repair-visual-tapped'),
              style: text.bodySmall,
            ),
          Text(
            _mode == RepairVisualMode.camera
                ? repairVisualCameraCaption
                : '$repairVisualTypicalCaption Tap any part to name it.',
            key: const Key('repair-visual-caption'),
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ActionBadge extends StatelessWidget {
  const _ActionBadge({required this.action});

  final RepairAction action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final locked = action == RepairAction.technicianOnly;
    final bg = locked ? scheme.errorContainer : scheme.primaryContainer;
    final fg = locked ? scheme.onErrorContainer : scheme.onPrimaryContainer;
    return Container(
      key: const Key('repair-visual-action'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(repairActionIcon(action), size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            action.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}

class _DiagramCanvas extends StatelessWidget {
  const _DiagramCanvas({
    required this.diagram,
    required this.highlighted,
    required this.explode,
    required this.pulse,
    required this.onTapPart,
    this.selectedPartId,
  });

  final ApplianceDiagram diagram;
  final Set<String> highlighted;
  final Animation<double> explode;
  final Animation<double> pulse;
  final String? selectedPartId;
  final ValueChanged<String> onTapPart;

  @override
  Widget build(BuildContext context) {
    final palette = DiagramPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          key: const Key('repair-visual-canvas'),
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final frame = DiagramFrame(size);
            final hit = hitTestDiagram(
              diagram,
              frame.toFraction(details.localPosition),
              explode: Curves.easeOutCubic.transform(explode.value),
            );
            if (hit != null) onTapPart(hit.id);
          },
          child: AnimatedBuilder(
            animation: Listenable.merge([explode, pulse]),
            builder: (context, _) => CustomPaint(
              size: size,
              painter: ApplianceDiagramPainter(
                diagram: diagram,
                highlighted: highlighted,
                palette: palette,
                explode: Curves.easeOutCubic.transform(explode.value),
                pulse: Curves.easeOut.transform(pulse.value),
                selectedPartId: selectedPartId,
                labelStyle: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Live camera with the diagram outline laid over it.
///
/// The household drags and pinches the outline to sit over their machine.
/// Nothing is tracked or recognised; it is a see-through sketch.
class RepairArCameraView extends StatefulWidget {
  const RepairArCameraView({
    required this.diagram,
    required this.highlighted,
    super.key,
  });

  final ApplianceDiagram diagram;
  final Set<String> highlighted;

  @override
  State<RepairArCameraView> createState() => _RepairArCameraViewState();
}

class _RepairArCameraViewState extends State<RepairArCameraView> {
  CameraController? _controller;
  bool _failed = false;
  bool _starting = true;
  Offset _offset = Offset.zero;
  double _scale = 1;
  Offset _startOffset = Offset.zero;
  double _startScale = 1;
  Offset _startFocal = Offset.zero;

  Timer? _giveUp;

  @override
  void initState() {
    super.initState();
    // If the camera has not started in a few seconds (no permission answer,
    // no plugin on this platform), show the diagram instead of spinning.
    _giveUp = Timer(const Duration(seconds: 4), _fail);
    unawaited(_start());
  }

  void _fail() {
    if (!mounted || _controller != null) return;
    setState(() {
      _failed = true;
      _starting = false;
    });
  }

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('no camera');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      try {
        await controller.initialize();
      } catch (_) {
        await controller.dispose();
        rethrow;
      }
      if (!mounted || _failed) {
        await controller.dispose();
        return;
      }
      _giveUp?.cancel();
      setState(() {
        _controller = controller;
        _starting = false;
      });
    } catch (_) {
      _giveUp?.cancel();
      _fail();
    }
  }

  @override
  void dispose() {
    _giveUp?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed || (controller == null && !_starting)) {
      return Column(
        key: const Key('repair-visual-camera-fallback'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            repairVisualCameraFallback,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Expanded(
            child: CustomPaint(
              painter: ApplianceDiagramPainter(
                diagram: widget.diagram,
                highlighted: widget.highlighted,
                palette: DiagramPalette.of(context),
                labelStyle: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        ],
      );
    }
    if (controller == null) {
      return const Center(
        key: Key('repair-visual-camera-starting'),
        child: Text('Starting camera…'),
      );
    }
    return ClipRRect(
      key: const Key('repair-visual-ar-preview'),
      borderRadius: BorderRadius.circular(12),
      child: GestureDetector(
        onScaleStart: (d) {
          _startOffset = _offset;
          _startScale = _scale;
          _startFocal = d.localFocalPoint;
        },
        onScaleUpdate: (d) => setState(() {
          _scale = (_startScale * d.scale).clamp(0.4, 3.0);
          _offset = _startOffset + (d.localFocalPoint - _startFocal);
        }),
        onDoubleTap: () => setState(() {
          _offset = Offset.zero;
          _scale = 1;
        }),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.previewSize?.height ?? 720,
                height: controller.value.previewSize?.width ?? 1280,
                child: CameraPreview(controller),
              ),
            ),
            Transform.translate(
              offset: _offset,
              child: Transform.scale(
                scale: _scale,
                child: CustomPaint(
                  painter: ApplianceDiagramPainter(
                    diagram: widget.diagram,
                    highlighted: widget.highlighted,
                    palette: DiagramPalette.camera,
                    outlineOnly: true,
                    labelStyle: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Every diagram for one appliance family, with the exploded toggle, so a
/// household can see how the machine comes apart before a repair.
class ApplianceDiagramGallery extends StatelessWidget {
  const ApplianceDiagramGallery({required this.category, super.key});

  final String category;

  @override
  Widget build(BuildContext context) {
    final diagrams = applianceDiagramsForCategory(category);
    if (diagrams.isEmpty) return const SizedBox.shrink();
    return Column(
      key: Key('appliance-diagram-gallery-$category'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final d in diagrams) ...[
          RepairVisualCard(
            key: ValueKey('gallery-${d.id}'),
            visual: RepairVisual(
              diagramId: d.id,
              partIds: const [],
              action: RepairAction.look,
            ),
            stepLabel: d.title,
            initialMode: RepairVisualMode.diagram,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
