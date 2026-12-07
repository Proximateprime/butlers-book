import '../models/inspect_step.dart';
import 'appliance_diagrams.dart';

/// What the household does at a highlighted part.
enum RepairAction {
  look('Look here'),
  pull('Pull out'),
  clean('Clean'),
  press('Press'),
  turn('Turn or set'),
  straighten('Straighten or reseat'),
  unplug('Unplug first'),
  technicianOnly('Technician only');

  const RepairAction(this.label);
  final String label;
}

/// Which diagram to show, which parts to light up and what to do there.
class RepairVisual {
  const RepairVisual({
    required this.diagramId,
    required this.partIds,
    required this.action,
  });

  final String diagramId;
  final List<String> partIds;
  final RepairAction action;

  bool get technicianOnly => action == RepairAction.technicianOnly;

  ApplianceDiagram? get diagram => applianceDiagramById(diagramId);

  RepairVisual copyWith({
    String? diagramId,
    List<String>? partIds,
    RepairAction? action,
  }) =>
      RepairVisual(
        diagramId: diagramId ?? this.diagramId,
        partIds: partIds ?? this.partIds,
        action: action ?? this.action,
      );
}

RepairVisual _v(String diagram, List<String> parts, RepairAction action) =>
    RepairVisual(diagramId: diagram, partIds: parts, action: action);

const _df = 'dryer-front';
const _dr = 'dryer-rear';
const _wf = 'washer-front';
const _wr = 'washer-rear';
const _dt = 'dishwasher-tub';
const _ds = 'dishwasher-sink';
const _ff = 'fridge-front';
const _fr = 'fridge-rear';

const _look = RepairAction.look;
const _pull = RepairAction.pull;
const _clean = RepairAction.clean;
const _press = RepairAction.press;
const _turn = RepairAction.turn;
const _fix = RepairAction.straighten;
const _pro = RepairAction.technicianOnly;

/// Default picture for every failure mode in the bundled packages.
///
/// A test checks that every mode in every package has an entry, so a new
/// mode cannot ship without a picture.
final Map<String, RepairVisual> repairVisualByFailureMode = {
  // Dryer.
  'restricted-exhaust-airflow':
      _v(_dr, ['vent-hose', 'wall-vent', 'vent-hood'], _look),
  'clogged-lint-pathway': _v(_df, ['lint-filter'], _clean),
  'thermal-fuse-open': _v(_df, ['heater'], _pro),
  'heating-element-failed': _v(_df, ['heater'], _pro),
  'broken-drive-belt': _v(_df, ['drive'], _pro),
  'door-switch-failure': _v(_df, ['door-latch'], _look),
  'worn-drum-rollers': _v(_df, ['drive'], _pro),
  'idler-pulley-wear': _v(_df, ['drive'], _pro),
  'motor-failure': _v(_df, ['drive'], _pro),
  'electric-supply-connection-fault':
      _v(_dr, ['breaker', 'wall-outlet'], _look),
  'accessible-thermal-reset': _v(_dr, ['reset-button'], _press),
  'air-fluff-cycle-selected': _v(_df, ['cycle-dial'], _turn),
  'cycling-thermostat-failed': _v(_df, ['heater'], _pro),
  'high-limit-thermostat-open': _v(_df, ['heater'], _pro),
  'start-switch-failure': _v(_df, ['start-button'], _press),
  'control-lock-engaged': _v(_df, ['control-lock'], _press),
  'no-power-at-outlet': _v(_dr, ['wall-outlet', 'breaker'], _look),
  'blower-wheel-obstruction': _v(_dr, ['blower'], _pro),
  'overloaded-or-wet-load': _v(_df, ['drum'], _look),
  'electrical-burning-smell-hazard': _v(_dr, ['wall-outlet'], _pro),
  'dusty-lint-smell': _v(_df, ['lint-filter'], _clean),
  'cycling-thermostat-stuck-open': _v(_df, ['heater'], _pro),
  'cycling-thermostat-stuck-closed': _v(_df, ['heater'], _pro),
  'thermistor-fault-electronic': _v(_df, ['heater'], _pro),
  'relay-or-control-no-heat-output': _v(_df, ['control-board'], _pro),
  'loose-power-cord-connection-electric': _v(_dr, ['power-cord-block'], _pro),
  'missing-leg-240v-supply': _v(_dr, ['breaker'], _look),
  'timer-advanced-no-heat-portion': _v(_df, ['cycle-dial'], _turn),
  'belt-slipping-not-fully-broken': _v(_df, ['drive'], _pro),
  'drum-glides-worn': _v(_df, ['drive'], _pro),
  'blower-wheel-loose-or-damaged': _v(_dr, ['blower'], _pro),
  'cabinet-seal-or-air-leak-path': _v(_df, ['door'], _look),
  'internal-duct-lint-collapse': _v(_dr, ['blower'], _pro),
  'outdoor-vent-pest-nest': _v(_dr, ['vent-hood'], _look),
  'long-duct-run-excessive-length': _v(_dr, ['vent-hose', 'wall-vent'], _look),
  'moisture-sensor-bars-contaminated': _v(_df, ['moisture-bars'], _clean),
  'control-locked-or-child-lock': _v(_df, ['control-lock'], _press),
  'door-not-fully-latched-intermittent': _v(_df, ['door-latch'], _look),
  'start-capacitor-or-start-assist-weak': _v(_df, ['drive'], _pro),
  'motor-overheat-protector-open': _v(_df, ['drive'], _pro),
  'gas-dryer-no-ignition-professional-only': _v(_df, ['heater'], _pro),
  // Washer.
  'clogged-washer-drain-filter': _v(_wf, ['drain-filter'], _clean),
  'kinked-or-clogged-washer-drain-hose': _v(_wr, ['drain-hose'], _fix),
  'closed-taps-or-kinked-inlet': _v(_wr, ['water-taps', 'inlet-hoses'], _turn),
  'clogged-washer-inlet-screens': _v(_wr, ['inlet-screens'], _clean),
  'unbalanced-washer-load': _v(_wf, ['load'], _fix),
  'loose-inlet-hose': _v(_wr, ['inlet-hoses'], _fix),
  'washer-drain-hose-not-seated': _v(_wr, ['drain-hose', 'standpipe'], _fix),
  'washer-door-not-latched': _v(_wf, ['door-latch'], _look),
  'washer-no-power-or-control-lock':
      _v(_wf, ['control-lock', 'start-button'], _press),
  'washer-spin-setting-off': _v(_wf, ['spin-option'], _turn),
  'washer-excess-suds': _v(_wf, ['detergent-drawer', 'door'], _look),
  'washer-drive-not-turning-professional-only': _v(_wf, ['drive'], _pro),
  // Dishwasher.
  'clogged-dishwasher-filter': _v(_dt, ['filter'], _clean),
  'kinked-or-clogged-dishwasher-drain':
      _v(_ds, ['drain-hose', 'disposal'], _fix),
  'closed-dishwasher-supply-or-air-gap':
      _v(_ds, ['supply-valve', 'air-gap'], _turn),
  'clogged-dishwasher-spray-arms':
      _v(_dt, ['lower-spray-arm', 'upper-spray-arm'], _clean),
  'dishwasher-door-seal-or-loose-connection': _v(_dt, ['door-gasket'], _look),
  'dishwasher-door-not-latched': _v(_dt, ['door-latch'], _look),
  'dishwasher-no-power-or-control-lock':
      _v(_ds, ['outlet-switch', 'control-panel'], _look),
  'dishwasher-delay-or-start-sequence':
      _v(_ds, ['delay-display', 'start-button'], _press),
  'dishwasher-control-or-door-switch-professional-only':
      _v(_dt, ['control-board'], _pro),
  // Fridge.
  'blocked-fridge-coils-or-airflow': _v(_fr, ['coils'], _clean),
  'blocked-fridge-internal-vents': _v(_ff, ['internal-vents'], _look),
  'fridge-door-gasket-or-ajar': _v(_ff, ['door-gasket'], _look),
  'fridge-temp-controls-set-wrong': _v(_ff, ['temp-controls'], _turn),
  'clogged-fridge-defrost-drain': _v(_ff, ['defrost-drain'], _look),
  'ice-maker-supply-or-switch': _v(_ff, ['ice-maker'], _look),
  'fridge-ice-bin-or-dispenser-jam': _v(_ff, ['ice-bin'], _pull),
  'fridge-unlevel-or-vibration': _v(_ff, ['leveling-feet'], _turn),
  'fridge-no-power-or-control': _v(_fr, ['wall-outlet'], _look),
};

/// Picture for each authored inspect step.
final Map<String, RepairVisual> repairVisualByInspectStep = {
  'inspect-lint-filter': _v(_df, ['lint-filter'], _pull),
  'inspect-vent-hood': _v(_dr, ['vent-hood'], _look),
  'inspect-vent-hose': _v(_dr, ['vent-hose'], _look),
  'inspect-washer-door-click': _v(_wf, ['door-latch'], _look),
  'inspect-washer-drain-filter': _v(_wf, ['drain-filter'], _look),
  'inspect-washer-standpipe': _v(_wr, ['standpipe', 'drain-hose'], _look),
  'inspect-washer-drain-hose-config': _v(_wr, ['drain-hose'], _look),
  'inspect-washer-taps-inlet': _v(_wr, ['water-taps', 'inlet-hoses'], _look),
  'inspect-washer-inlet-screens': _v(_wr, ['inlet-screens'], _look),
  'inspect-washer-leak-tap': _v(_wr, ['inlet-hoses', 'water-taps'], _look),
  'inspect-washer-power-lock': _v(_wf, ['control-lock'], _look),
  'inspect-washer-load-balance': _v(_wf, ['load'], _look),
  'inspect-washer-spin-setting': _v(_wf, ['spin-option'], _look),
  'inspect-washer-suds': _v(_wf, ['door', 'detergent-drawer'], _look),
  'inspect-dishwasher-filter': _v(_dt, ['filter'], _look),
  'inspect-dishwasher-door-click': _v(_dt, ['door-latch'], _look),
  'inspect-dishwasher-drain-hose': _v(_ds, ['drain-hose'], _look),
  'inspect-dishwasher-supply': _v(_ds, ['supply-valve'], _look),
  'inspect-dishwasher-spray':
      _v(_dt, ['lower-spray-arm', 'upper-spray-arm'], _look),
  'inspect-dishwasher-leak': _v(_dt, ['door-gasket'], _look),
  'inspect-dishwasher-power-lock':
      _v(_ds, ['outlet-switch', 'control-panel'], _look),
  'inspect-fridge-temps': _v(_ff, ['temp-controls'], _look),
  'inspect-fridge-door-seal': _v(_ff, ['door-gasket'], _look),
  'inspect-fridge-vents': _v(_ff, ['internal-vents'], _look),
  'inspect-fridge-coils': _v(_fr, ['coils'], _look),
};

/// Picture for an inspect step: authored entry, else its diagram plus the
/// first failure mode it serves. Null when nothing fits.
RepairVisual? repairVisualForInspectStep(InspectStep step) {
  final authored = repairVisualByInspectStep[step.id];
  if (authored != null) return authored;
  final diagramId = diagramIdFromAsset(step.diagramAsset);
  for (final modeId in step.failureModeIds) {
    final mode = repairVisualByFailureMode[modeId];
    if (mode != null && (diagramId == null || mode.diagramId == diagramId)) {
      return mode.copyWith(action: RepairAction.look);
    }
  }
  return null;
}

class _PartWords {
  const _PartWords(this.words, this.partId, {this.category});
  final List<String> words;
  final String partId;
  final String? category;
}

// Order matters: the first phrase that appears in the step wins.
const _partWords = <_PartWords>[
  _PartWords(['lint'], 'lint-filter', category: 'dryer'),
  _PartWords(
      ['outside vent', 'vent hood', 'exterior vent', 'flap'], 'vent-hood',
      category: 'dryer'),
  _PartWords(['wall vent'], 'wall-vent', category: 'dryer'),
  _PartWords(['vent hose', 'duct', 'transition hose', 'foil hose'], 'vent-hose',
      category: 'dryer'),
  _PartWords(['moisture', 'sensor bar'], 'moisture-bars', category: 'dryer'),
  _PartWords(['reset button', 'thermal reset'], 'reset-button',
      category: 'dryer'),
  _PartWords([
    'air fluff',
    'air-fluff',
    'no heat setting',
    'timer',
    'dial',
    'cycle',
    'heat setting'
  ], 'cycle-dial', category: 'dryer'),
  _PartWords(['drain filter', 'pump filter', 'coin trap'], 'drain-filter',
      category: 'washer'),
  _PartWords(['standpipe'], 'standpipe', category: 'washer'),
  _PartWords(['drain hose'], 'drain-hose'),
  _PartWords(['inlet screen', 'filter screen', 'screens'], 'inlet-screens',
      category: 'washer'),
  _PartWords(['inlet hose', 'fill hose', 'supply hose'], 'inlet-hoses',
      category: 'washer'),
  _PartWords(['tap', 'faucet', 'valve'], 'water-taps', category: 'washer'),
  _PartWords(['detergent', 'suds', 'soap'], 'detergent-drawer',
      category: 'washer'),
  _PartWords(['spin'], 'spin-option', category: 'washer'),
  _PartWords(['load', 'laundry', 'bunched'], 'load', category: 'washer'),
  _PartWords(['dial', 'cycle'], 'cycle-dial', category: 'washer'),
  _PartWords(['air gap'], 'air-gap', category: 'dishwasher'),
  _PartWords(['disposal', 'sink drain'], 'disposal', category: 'dishwasher'),
  _PartWords(['spray arm'], 'lower-spray-arm', category: 'dishwasher'),
  _PartWords(['filter'], 'filter', category: 'dishwasher'),
  _PartWords(['supply', 'shutoff', 'shut-off', 'valve', 'tap'], 'supply-valve',
      category: 'dishwasher'),
  _PartWords(['delay'], 'delay-display', category: 'dishwasher'),
  _PartWords(['coil', 'grille'], 'coils', category: 'fridge'),
  _PartWords(['drip pan'], 'drip-pan', category: 'fridge'),
  _PartWords(['defrost'], 'defrost-drain', category: 'fridge'),
  _PartWords(['ice bin', 'dispenser'], 'ice-bin', category: 'fridge'),
  _PartWords(['ice'], 'ice-maker', category: 'fridge'),
  _PartWords(['level', 'feet', 'wobble'], 'leveling-feet', category: 'fridge'),
  _PartWords(['vent'], 'internal-vents', category: 'fridge'),
  _PartWords(['temperature', 'thermostat', 'setting', 'dial'], 'temp-controls',
      category: 'fridge'),
  _PartWords(['water line', 'water shutoff'], 'water-valve',
      category: 'fridge'),
  _PartWords(['gasket', 'seal'], 'door-gasket'),
  _PartWords(['latch', 'catch', 'click'], 'door-latch'),
  _PartWords(['child lock', 'control lock', 'lock'], 'control-lock'),
  _PartWords(['start'], 'start-button'),
  _PartWords(['breaker', 'fuse box', 'panel box'], 'breaker'),
  _PartWords(
      ['outlet', 'plug', 'cord', 'wall switch', 'unplug'], 'wall-outlet'),
  _PartWords(['door'], 'door'),
];

// Same idea for the action: first phrase found wins.
const _actionWords = <(List<String>, RepairAction)>[
  (
    [
      'technician',
      'professional',
      'call a pro',
      'stop and',
      'do not open',
      "don't open",
    ],
    RepairAction.technicianOnly,
  ),
  (['unplug', 'turn off the breaker', 'switch off'], RepairAction.unplug),
  (
    ['pull out', 'remove', 'slide out', 'lift out', 'lift off', 'take out'],
    RepairAction.pull,
  ),
  (
    ['clean', 'brush', 'wipe', 'rinse', 'vacuum', 'clear', 'scrub'],
    RepairAction.clean,
  ),
  (
    ['straighten', 'reseat', 'tighten', 'push the hose', 'spread', 'level'],
    RepairAction.straighten,
  ),
  (['press', 'push', 'hold', 'reset'], RepairAction.press),
  (['turn', 'open the tap', 'set ', 'select', 'twist'], RepairAction.turn),
];

/// Part ids each family's words may resolve to, mapped to the diagram that
/// holds them. Families with two diagrams list both.
String? _diagramHolding(String category, String partId, String preferred) {
  final preferredDiagram = applianceDiagramById(preferred);
  if (preferredDiagram?.part(partId) != null) return preferred;
  for (final d in applianceDiagramsForCategory(category)) {
    if (d.part(partId) != null) return d.id;
  }
  return null;
}

/// Category for a failure mode's default diagram.
String? repairVisualCategory(RepairVisual visual) => visual.diagram?.category;

/// Picture for one Safe Guidance step.
///
/// Reads the step's words for a part and an action. Falls back to the
/// failure mode's default picture, so every step has something to show.
RepairVisual? repairVisualForGuidanceStep({
  required String step,
  required String? failureModeId,
  String? category,
}) {
  final modeVisual =
      failureModeId == null ? null : repairVisualByFailureMode[failureModeId];
  final family = category ?? modeVisual?.diagram?.category;
  if (family == null) return modeVisual;
  final text = step.toLowerCase();

  var action = modeVisual?.action ?? RepairAction.look;
  if (action == RepairAction.technicianOnly) {
    // A technician-only mode still has household steps (unplug, look at the
    // vent). Only keep the lock when the words say so.
    action = RepairAction.look;
  }
  for (final (words, candidate) in _actionWords) {
    if (words.any(text.contains)) {
      action = candidate;
      break;
    }
  }

  for (final entry in _partWords) {
    if (entry.category != null && entry.category != family) continue;
    if (!entry.words.any(text.contains)) continue;
    var partId = entry.partId;
    if (family == 'dishwasher' && partId == 'wall-outlet') {
      partId = 'outlet-switch';
    }
    if (family == 'dishwasher' && partId == 'control-lock') {
      partId = 'control-panel';
    }
    if (family == 'dishwasher' && partId == 'door') {
      partId = 'door-latch';
    }
    final diagramId = _diagramHolding(
      family,
      partId,
      modeVisual?.diagramId ?? '',
    );
    if (diagramId == null) continue;
    final parts = <String>[partId];
    if (partId == 'lower-spray-arm') parts.add('upper-spray-arm');
    if (action == RepairAction.technicianOnly) {
      return modeVisual ?? _v(diagramId, parts, action);
    }
    return _v(diagramId, parts, action);
  }

  if (modeVisual == null) return null;
  if (action == RepairAction.technicianOnly) return modeVisual;
  if (modeVisual.technicianOnly) {
    // No household part named: show the locked part as a reminder.
    return modeVisual;
  }
  return modeVisual.copyWith(action: action);
}
