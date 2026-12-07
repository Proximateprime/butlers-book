import 'dart:ui';

/// Typical-layout appliance diagrams drawn in code.
///
/// Display only: a picture of where a part usually sits on a common model.
/// It never ranks causes, never diagnoses and never tracks a real machine.
///
/// Every coordinate is a fraction (0–1) of a square canvas. Parts marked
/// [DiagramPartRole.panel] or [DiagramPartRole.behindPanel] are technician
/// territory: they never move in the exploded view and are drawn locked.

/// What a part is, which decides how it is drawn and whether it may move.
enum DiagramPartRole {
  /// Outer cabinet or surrounding room. Never highlighted as a target.
  shell,

  /// Fixed part a household can look at or press (dial, latch, tap).
  fixture,

  /// Part a household can open, pull out or lift off (lint screen, filter).
  removable,

  /// Screwed panel. Stays closed. Drawn with a lock, never exploded.
  panel,

  /// Part behind a panel. Ghosted with a lock, technician only.
  behindPanel,
}

/// How one piece of a part is drawn.
enum DiagramShapeKind { rect, oval, stroke, zigzag, grid }

/// One drawable piece of a part.
class DiagramShape {
  const DiagramShape.rect(this.rect, {this.radius = 0.012})
      : kind = DiagramShapeKind.rect,
        points = const [],
        strokeWidth = 0,
        smooth = false;

  const DiagramShape.oval(this.rect)
      : kind = DiagramShapeKind.oval,
        radius = 0,
        points = const [],
        strokeWidth = 0,
        smooth = false;

  /// Circle by centre and radius.
  DiagramShape.circle(Offset centre, double r)
      : kind = DiagramShapeKind.oval,
        rect = Rect.fromCircle(center: centre, radius: r),
        radius = 0,
        points = const [],
        strokeWidth = 0,
        smooth = false;

  /// Thick line through [points] (hoses, cords, pipes). [smooth] curves
  /// through the points; false keeps straight runs (seals around a door).
  DiagramShape.stroke(
    this.points, {
    this.strokeWidth = 0.03,
    this.smooth = true,
  })  : kind = DiagramShapeKind.stroke,
        rect = _boundsOf(points),
        radius = 0;

  /// Rectangle filled with a back-and-forth line (coils).
  const DiagramShape.zigzag(this.rect)
      : kind = DiagramShapeKind.zigzag,
        radius = 0,
        points = const [],
        strokeWidth = 0,
        smooth = false;

  /// Rectangle filled with a lattice (racks, grilles).
  const DiagramShape.grid(this.rect)
      : kind = DiagramShapeKind.grid,
        radius = 0.01,
        points = const [],
        strokeWidth = 0,
        smooth = false;

  final DiagramShapeKind kind;
  final Rect rect;
  final double radius;
  final List<Offset> points;
  final double strokeWidth;
  final bool smooth;

  static Rect _boundsOf(List<Offset> points) {
    var left = 1.0, top = 1.0, right = 0.0, bottom = 0.0;
    for (final p in points) {
      if (p.dx < left) left = p.dx;
      if (p.dy < top) top = p.dy;
      if (p.dx > right) right = p.dx;
      if (p.dy > bottom) bottom = p.dy;
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}

/// One labelled part of a diagram.
class DiagramPart {
  const DiagramPart({
    required this.id,
    required this.label,
    required this.role,
    required this.shapes,
    this.explode = Offset.zero,
    this.translucent = false,
  });

  final String id;
  final String label;
  final DiagramPartRole role;
  final List<DiagramShape> shapes;

  /// How far the part travels in the exploded view (fractions of the canvas).
  /// Ignored for panels and behind-panel parts, which never move.
  final Offset explode;

  /// Drawn see-through so parts behind it stay visible (doors).
  final bool translucent;

  bool get isLocked =>
      role == DiagramPartRole.panel || role == DiagramPartRole.behindPanel;

  bool get canExplode => !isLocked && explode != Offset.zero;

  Rect get bounds {
    var r = shapes.first.rect;
    for (final s in shapes.skip(1)) {
      r = r.expandToInclude(s.rect);
    }
    return r;
  }

  Offset get centre => bounds.center;
}

/// A whole typical-layout diagram.
class ApplianceDiagram {
  const ApplianceDiagram({
    required this.id,
    required this.title,
    required this.category,
    required this.parts,
  });

  final String id;
  final String title;
  final String category;
  final List<DiagramPart> parts;

  DiagramPart? part(String partId) {
    for (final p in parts) {
      if (p.id == partId) return p;
    }
    return null;
  }
}

ApplianceDiagram? applianceDiagramById(String id) => applianceDiagrams[id];

/// Diagram id from an inspect step's `diagramAsset` (`diagram:dryer-front`,
/// `assets/inspect/dryer-rear.svg`). Null when it names none we draw.
String? diagramIdFromAsset(String raw) {
  final value = raw.trim();
  if (value.startsWith('diagram:')) {
    final id = value.substring('diagram:'.length);
    return applianceDiagrams.containsKey(id) ? id : null;
  }
  final match = RegExp(r'([a-z]+-[a-z]+)\.svg$').firstMatch(value);
  if (match != null && applianceDiagrams.containsKey(match.group(1))) {
    return match.group(1);
  }
  return null;
}

/// Diagrams for one appliance family, in display order.
List<ApplianceDiagram> applianceDiagramsForCategory(String category) => [
      for (final d in applianceDiagrams.values)
        if (d.category == category) d,
    ];

final Map<String, ApplianceDiagram> applianceDiagrams = {
  for (final d in [
    _dryerFront,
    _dryerRear,
    _washerFront,
    _washerRear,
    _dishwasherTub,
    _dishwasherSink,
    _fridgeFront,
    _fridgeRear,
  ])
    d.id: d,
};

// ---------------------------------------------------------------- dryer

final _dryerFront = ApplianceDiagram(
  id: 'dryer-front',
  title: 'Dryer, front',
  category: 'dryer',
  parts: [
    const DiagramPart(
      id: 'cabinet',
      label: 'Cabinet',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.14, 0.08, 0.86, 0.94))],
    ),
    const DiagramPart(
      id: 'console',
      label: 'Control panel',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.14, 0.08, 0.86, 0.21))],
    ),
    DiagramPart(
      id: 'cycle-dial',
      label: 'Cycle dial and settings',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.28, 0.145), 0.042)],
    ),
    const DiagramPart(
      id: 'control-lock',
      label: 'Display and control lock',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.40, 0.115, 0.62, 0.175))],
    ),
    DiagramPart(
      id: 'start-button',
      label: 'Start button',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.74, 0.145), 0.03)],
    ),
    const DiagramPart(
      id: 'control-board',
      label: 'Control board and timer (technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.18, 0.095, 0.82, 0.2))],
    ),
    const DiagramPart(
      id: 'lint-filter',
      label: 'Lint screen',
      role: DiagramPartRole.removable,
      explode: Offset(0, -0.17),
      shapes: [DiagramShape.grid(Rect.fromLTRB(0.36, 0.225, 0.64, 0.262))],
    ),
    DiagramPart(
      id: 'drum',
      label: 'Drum',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.5, 0.55), 0.18)],
    ),
    const DiagramPart(
      id: 'moisture-bars',
      label: 'Moisture sensor bars',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.41, 0.68, 0.59, 0.70))],
    ),
    const DiagramPart(
      id: 'heater',
      label: 'Heat source and thermostats (technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.zigzag(Rect.fromLTRB(0.19, 0.30, 0.31, 0.62))],
    ),
    const DiagramPart(
      id: 'drive',
      label: 'Belt, rollers and motor (technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.24, 0.81, 0.76, 0.91))],
    ),
    DiagramPart(
      id: 'door',
      label: 'Door',
      role: DiagramPartRole.removable,
      translucent: true,
      explode: const Offset(-0.2, 0.02),
      shapes: [DiagramShape.circle(const Offset(0.5, 0.55), 0.225)],
    ),
    const DiagramPart(
      id: 'door-latch',
      label: 'Door catch',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.74, 0.525, 0.775, 0.575))],
    ),
    const DiagramPart(
      id: 'access-panel',
      label: 'Lower front panel (leave closed)',
      role: DiagramPartRole.panel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.14, 0.80, 0.86, 0.94))],
    ),
  ],
);

final _dryerRear = ApplianceDiagram(
  id: 'dryer-rear',
  title: 'Dryer, back and wall',
  category: 'dryer',
  parts: [
    const DiagramPart(
      id: 'cabinet',
      label: 'Cabinet back',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.06, 0.12, 0.62, 0.94))],
    ),
    const DiagramPart(
      id: 'rear-panel',
      label: 'Rear panel (leave closed)',
      role: DiagramPartRole.panel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.12, 0.50, 0.56, 0.72))],
    ),
    DiagramPart(
      id: 'blower',
      label: 'Blower wheel and inside duct (technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.circle(const Offset(0.34, 0.61), 0.075)],
    ),
    const DiagramPart(
      id: 'power-cord-block',
      label: 'Cord terminal block (technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.40, 0.76, 0.54, 0.85))],
    ),
    DiagramPart(
      id: 'reset-button',
      label: 'Reset button (only some models)',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.16, 0.30), 0.025)],
    ),
    DiagramPart(
      id: 'exhaust-outlet',
      label: 'Exhaust outlet',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.34, 0.36), 0.055)],
    ),
    DiagramPart(
      id: 'vent-hose',
      label: 'Vent hose',
      role: DiagramPartRole.removable,
      explode: const Offset(0, -0.08),
      shapes: [
        DiagramShape.stroke(
          const [
            Offset(0.34, 0.36),
            Offset(0.50, 0.30),
            Offset(0.66, 0.38),
            Offset(0.80, 0.40),
          ],
          strokeWidth: 0.055,
        ),
      ],
    ),
    const DiagramPart(
      id: 'wall-vent',
      label: 'Wall vent',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.79, 0.34, 0.87, 0.46))],
    ),
    const DiagramPart(
      id: 'vent-hood',
      label: 'Outside vent flap',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.rect(Rect.fromLTRB(0.74, 0.08, 0.96, 0.22)),
        DiagramShape.grid(Rect.fromLTRB(0.78, 0.11, 0.92, 0.19)),
      ],
    ),
    const DiagramPart(
      id: 'breaker',
      label: 'Breaker panel',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.rect(Rect.fromLTRB(0.78, 0.54, 0.95, 0.70)),
        DiagramShape.grid(Rect.fromLTRB(0.81, 0.57, 0.92, 0.67)),
      ],
    ),
    DiagramPart(
      id: 'power-cord',
      label: 'Power cord',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [
            Offset(0.47, 0.85),
            Offset(0.60, 0.90),
            Offset(0.74, 0.86),
            Offset(0.83, 0.82),
          ],
          strokeWidth: 0.014,
        ),
      ],
    ),
    const DiagramPart(
      id: 'wall-outlet',
      label: 'Wall outlet',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.82, 0.76, 0.90, 0.88))],
    ),
  ],
);

// ---------------------------------------------------------------- washer

final _washerFront = ApplianceDiagram(
  id: 'washer-front',
  title: 'Washer, front',
  category: 'washer',
  parts: [
    const DiagramPart(
      id: 'cabinet',
      label: 'Cabinet',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.12, 0.06, 0.88, 0.95))],
    ),
    const DiagramPart(
      id: 'console',
      label: 'Control panel',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.12, 0.06, 0.88, 0.20))],
    ),
    const DiagramPart(
      id: 'detergent-drawer',
      label: 'Detergent drawer',
      role: DiagramPartRole.removable,
      explode: Offset(0, -0.075),
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.15, 0.085, 0.33, 0.175))],
    ),
    DiagramPart(
      id: 'cycle-dial',
      label: 'Cycle dial',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.44, 0.13), 0.04)],
    ),
    const DiagramPart(
      id: 'spin-option',
      label: 'Spin setting',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.54, 0.095, 0.67, 0.135))],
    ),
    const DiagramPart(
      id: 'control-lock',
      label: 'Display and control lock',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.54, 0.148, 0.67, 0.185))],
    ),
    DiagramPart(
      id: 'start-button',
      label: 'Start / pause',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.78, 0.13), 0.03)],
    ),
    DiagramPart(
      id: 'drum',
      label: 'Drum',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.5, 0.5), 0.19)],
    ),
    const DiagramPart(
      id: 'load',
      label: 'Load (spread evenly?)',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.oval(Rect.fromLTRB(0.36, 0.52, 0.56, 0.64))],
    ),
    DiagramPart(
      id: 'door',
      label: 'Door and window',
      role: DiagramPartRole.removable,
      translucent: true,
      explode: const Offset(-0.2, 0.02),
      shapes: [DiagramShape.circle(const Offset(0.5, 0.5), 0.235)],
    ),
    const DiagramPart(
      id: 'door-latch',
      label: 'Door latch',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.745, 0.47, 0.78, 0.53))],
    ),
    const DiagramPart(
      id: 'kick-panel',
      label: 'Lower panel (leave closed)',
      role: DiagramPartRole.panel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.12, 0.79, 0.88, 0.95))],
    ),
    const DiagramPart(
      id: 'drive',
      label: 'Motor and drive (technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.40, 0.81, 0.84, 0.92))],
    ),
    const DiagramPart(
      id: 'drain-filter',
      label: 'Drain filter (behind the small door)',
      role: DiagramPartRole.removable,
      explode: Offset(0.0, -0.13),
      shapes: [
        DiagramShape.rect(Rect.fromLTRB(0.15, 0.82, 0.33, 0.92)),
        DiagramShape.oval(Rect.fromLTRB(0.205, 0.845, 0.275, 0.895)),
      ],
    ),
  ],
);

final _washerRear = ApplianceDiagram(
  id: 'washer-rear',
  title: 'Washer, back and wall',
  category: 'washer',
  parts: [
    const DiagramPart(
      id: 'cabinet',
      label: 'Cabinet back',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.06, 0.20, 0.60, 0.95))],
    ),
    const DiagramPart(
      id: 'rear-panel',
      label: 'Rear panel (leave closed)',
      role: DiagramPartRole.panel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.14, 0.42, 0.52, 0.78))],
    ),
    DiagramPart(
      id: 'water-taps',
      label: 'Water taps (hot and cold)',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.circle(const Offset(0.74, 0.09), 0.03),
        DiagramShape.circle(const Offset(0.88, 0.09), 0.03),
      ],
    ),
    DiagramPart(
      id: 'inlet-hoses',
      label: 'Inlet hoses',
      role: DiagramPartRole.removable,
      explode: const Offset(0.04, -0.05),
      shapes: [
        DiagramShape.stroke(
          const [
            Offset(0.74, 0.12),
            Offset(0.72, 0.22),
            Offset(0.58, 0.25),
            Offset(0.46, 0.27),
          ],
          strokeWidth: 0.02,
        ),
        DiagramShape.stroke(
          const [
            Offset(0.88, 0.12),
            Offset(0.86, 0.26),
            Offset(0.66, 0.30),
            Offset(0.52, 0.30),
          ],
          strokeWidth: 0.02,
        ),
      ],
    ),
    DiagramPart(
      id: 'inlet-screens',
      label: 'Inlet screens (in the hose ends)',
      role: DiagramPartRole.removable,
      explode: const Offset(-0.1, -0.06),
      shapes: [
        DiagramShape.circle(const Offset(0.46, 0.27), 0.018),
        DiagramShape.circle(const Offset(0.52, 0.30), 0.018),
      ],
    ),
    DiagramPart(
      id: 'drain-hose',
      label: 'Drain hose',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [
            Offset(0.30, 0.86),
            Offset(0.30, 0.36),
            Offset(0.54, 0.32),
            Offset(0.74, 0.40),
            Offset(0.82, 0.50),
          ],
          strokeWidth: 0.026,
        ),
      ],
    ),
    const DiagramPart(
      id: 'standpipe',
      label: 'Standpipe',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.79, 0.50, 0.86, 0.95))],
    ),
    DiagramPart(
      id: 'power-cord',
      label: 'Power cord',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [Offset(0.50, 0.86), Offset(0.62, 0.90), Offset(0.66, 0.84)],
          strokeWidth: 0.012,
        ),
      ],
    ),
    const DiagramPart(
      id: 'wall-outlet',
      label: 'Wall outlet',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.64, 0.74, 0.72, 0.85))],
    ),
  ],
);

// ---------------------------------------------------------------- dishwasher

final _dishwasherTub = ApplianceDiagram(
  id: 'dishwasher-tub',
  title: 'Dishwasher, door open',
  category: 'dishwasher',
  parts: [
    const DiagramPart(
      id: 'counter',
      label: 'Countertop',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.02, 0.04, 0.98, 0.10))],
    ),
    const DiagramPart(
      id: 'tub',
      label: 'Tub',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.12, 0.11, 0.88, 0.80))],
    ),
    DiagramPart(
      id: 'door-gasket',
      label: 'Door seal',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [
            Offset(0.13, 0.80),
            Offset(0.13, 0.12),
            Offset(0.87, 0.12),
            Offset(0.87, 0.80),
          ],
          strokeWidth: 0.014,
          smooth: false,
        ),
      ],
    ),
    const DiagramPart(
      id: 'door-latch',
      label: 'Door latch',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.44, 0.12, 0.56, 0.16))],
    ),
    const DiagramPart(
      id: 'upper-rack',
      label: 'Upper rack',
      role: DiagramPartRole.removable,
      explode: Offset(0.0, -0.06),
      shapes: [DiagramShape.grid(Rect.fromLTRB(0.17, 0.20, 0.83, 0.34))],
    ),
    DiagramPart(
      id: 'upper-spray-arm',
      label: 'Upper spray arm',
      role: DiagramPartRole.removable,
      explode: const Offset(0.0, -0.04),
      shapes: [
        const DiagramShape.rect(Rect.fromLTRB(0.30, 0.375, 0.70, 0.395)),
        DiagramShape.circle(const Offset(0.5, 0.385), 0.022),
      ],
    ),
    const DiagramPart(
      id: 'lower-rack',
      label: 'Lower rack',
      role: DiagramPartRole.removable,
      explode: Offset(0.0, 0.33),
      shapes: [DiagramShape.grid(Rect.fromLTRB(0.17, 0.43, 0.83, 0.60))],
    ),
    DiagramPart(
      id: 'lower-spray-arm',
      label: 'Lower spray arm',
      role: DiagramPartRole.removable,
      explode: const Offset(-0.06, -0.03),
      shapes: [
        const DiagramShape.rect(Rect.fromLTRB(0.24, 0.635, 0.76, 0.66)),
        DiagramShape.circle(const Offset(0.5, 0.6475), 0.025),
      ],
    ),
    DiagramPart(
      id: 'filter',
      label: 'Filter (twist and lift)',
      role: DiagramPartRole.removable,
      explode: const Offset(0.24, -0.02),
      shapes: [
        DiagramShape.circle(const Offset(0.5, 0.735), 0.045),
        DiagramShape.circle(const Offset(0.5, 0.735), 0.022),
      ],
    ),
    const DiagramPart(
      id: 'open-door',
      label: 'Door (open)',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.10, 0.81, 0.90, 0.98))],
    ),
    const DiagramPart(
      id: 'control-board',
      label: 'Control board and door switch (technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.30, 0.85, 0.70, 0.94))],
    ),
  ],
);

final _dishwasherSink = ApplianceDiagram(
  id: 'dishwasher-sink',
  title: 'Dishwasher and sink cabinet',
  category: 'dishwasher',
  parts: [
    const DiagramPart(
      id: 'counter',
      label: 'Countertop',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.02, 0.08, 0.98, 0.13))],
    ),
    const DiagramPart(
      id: 'dishwasher-front',
      label: 'Dishwasher door',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.04, 0.135, 0.46, 0.92))],
    ),
    const DiagramPart(
      id: 'sink-cabinet',
      label: 'Sink cabinet',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.50, 0.135, 0.96, 0.92))],
    ),
    const DiagramPart(
      id: 'control-panel',
      label: 'Buttons and control lock',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.04, 0.135, 0.46, 0.205))],
    ),
    const DiagramPart(
      id: 'delay-display',
      label: 'Delay light or display',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.09, 0.152, 0.23, 0.188))],
    ),
    DiagramPart(
      id: 'start-button',
      label: 'Start button',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.39, 0.17), 0.02)],
    ),
    const DiagramPart(
      id: 'kick-panel',
      label: 'Kick panel (leave on)',
      role: DiagramPartRole.panel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.04, 0.85, 0.46, 0.92))],
    ),
    const DiagramPart(
      id: 'junction-box',
      label: 'Wiring box (technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.08, 0.86, 0.20, 0.91))],
    ),
    const DiagramPart(
      id: 'sink-basin',
      label: 'Sink',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.58, 0.13, 0.88, 0.24))],
    ),
    const DiagramPart(
      id: 'air-gap',
      label: 'Air gap (if fitted)',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.525, 0.035, 0.565, 0.08))],
    ),
    const DiagramPart(
      id: 'disposal',
      label: 'Disposal or sink drain',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.66, 0.28, 0.80, 0.45))],
    ),
    DiagramPart(
      id: 'drain-hose',
      label: 'Drain hose (high loop)',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [
            Offset(0.46, 0.80),
            Offset(0.55, 0.78),
            Offset(0.56, 0.24),
            Offset(0.62, 0.20),
            Offset(0.66, 0.34),
          ],
          strokeWidth: 0.02,
        ),
      ],
    ),
    DiagramPart(
      id: 'supply-valve',
      label: 'Supply tap',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.64, 0.78), 0.028)],
    ),
    DiagramPart(
      id: 'supply-line',
      label: 'Supply line',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [Offset(0.62, 0.80), Offset(0.52, 0.86), Offset(0.46, 0.86)],
          strokeWidth: 0.012,
        ),
      ],
    ),
    const DiagramPart(
      id: 'outlet-switch',
      label: 'Outlet, wall switch or breaker',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.85, 0.60, 0.92, 0.72))],
    ),
  ],
);

// ---------------------------------------------------------------- fridge

final _fridgeFront = ApplianceDiagram(
  id: 'fridge-front',
  title: 'Fridge, inside',
  category: 'fridge',
  parts: [
    const DiagramPart(
      id: 'cabinet',
      label: 'Cabinet',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.18, 0.04, 0.82, 0.95))],
    ),
    const DiagramPart(
      id: 'ice-maker',
      label: 'Ice maker and its arm or switch',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.54, 0.08, 0.77, 0.15))],
    ),
    const DiagramPart(
      id: 'ice-bin',
      label: 'Ice bin',
      role: DiagramPartRole.removable,
      explode: Offset(0.14, 0.02),
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.54, 0.165, 0.77, 0.29))],
    ),
    DiagramPart(
      id: 'defrost-drain',
      label: 'Defrost drain (often behind the freezer back panel)',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.34, 0.29), 0.016)],
    ),
    const DiagramPart(
      id: 'temp-controls',
      label: 'Temperature controls',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.25, 0.38, 0.46, 0.43))],
    ),
    const DiagramPart(
      id: 'internal-vents',
      label: 'Air vents',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.grid(Rect.fromLTRB(0.54, 0.38, 0.75, 0.43))],
    ),
    const DiagramPart(
      id: 'shelves',
      label: 'Shelves',
      role: DiagramPartRole.removable,
      shapes: [
        DiagramShape.rect(Rect.fromLTRB(0.22, 0.55, 0.78, 0.565)),
        DiagramShape.rect(Rect.fromLTRB(0.22, 0.70, 0.78, 0.715)),
      ],
    ),
    const DiagramPart(
      id: 'freezer-door',
      label: 'Freezer door',
      role: DiagramPartRole.removable,
      translucent: true,
      explode: Offset(-0.17, 0.0),
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.18, 0.04, 0.82, 0.335))],
    ),
    const DiagramPart(
      id: 'fridge-door',
      label: 'Fridge door',
      role: DiagramPartRole.removable,
      translucent: true,
      explode: Offset(-0.17, 0.0),
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.18, 0.345, 0.82, 0.95))],
    ),
    DiagramPart(
      id: 'door-gasket',
      label: 'Door seal',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [
            Offset(0.20, 0.365),
            Offset(0.80, 0.365),
            Offset(0.80, 0.93),
            Offset(0.20, 0.93),
            Offset(0.20, 0.365),
          ],
          strokeWidth: 0.014,
          smooth: false,
        ),
      ],
    ),
    const DiagramPart(
      id: 'leveling-feet',
      label: 'Leveling feet',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.rect(Rect.fromLTRB(0.21, 0.95, 0.27, 0.99)),
        DiagramShape.rect(Rect.fromLTRB(0.73, 0.95, 0.79, 0.99)),
      ],
    ),
  ],
);

final _fridgeRear = ApplianceDiagram(
  id: 'fridge-rear',
  title: 'Fridge, back and wall',
  category: 'fridge',
  parts: [
    const DiagramPart(
      id: 'cabinet',
      label: 'Cabinet back',
      role: DiagramPartRole.shell,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.12, 0.04, 0.72, 0.90))],
    ),
    const DiagramPart(
      id: 'coils',
      label: 'Coils or grille (back or bottom)',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.zigzag(Rect.fromLTRB(0.20, 0.50, 0.64, 0.76))],
    ),
    DiagramPart(
      id: 'compressor',
      label: 'Compressor (sealed system, technician only)',
      role: DiagramPartRole.behindPanel,
      shapes: [DiagramShape.circle(const Offset(0.56, 0.83), 0.05)],
    ),
    const DiagramPart(
      id: 'drip-pan',
      label: 'Drip pan',
      role: DiagramPartRole.removable,
      explode: Offset(0.0, 0.06),
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.20, 0.82, 0.46, 0.88))],
    ),
    DiagramPart(
      id: 'water-line',
      label: 'Ice maker water line',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [Offset(0.30, 0.30), Offset(0.62, 0.34), Offset(0.88, 0.36)],
          strokeWidth: 0.01,
        ),
      ],
    ),
    DiagramPart(
      id: 'water-valve',
      label: 'Water shutoff',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.circle(const Offset(0.90, 0.36), 0.022)],
    ),
    DiagramPart(
      id: 'power-cord',
      label: 'Power cord',
      role: DiagramPartRole.fixture,
      shapes: [
        DiagramShape.stroke(
          const [Offset(0.66, 0.46), Offset(0.78, 0.56), Offset(0.86, 0.64)],
          strokeWidth: 0.012,
        ),
      ],
    ),
    const DiagramPart(
      id: 'wall-outlet',
      label: 'Wall outlet',
      role: DiagramPartRole.fixture,
      shapes: [DiagramShape.rect(Rect.fromLTRB(0.84, 0.62, 0.92, 0.74))],
    ),
  ],
);
