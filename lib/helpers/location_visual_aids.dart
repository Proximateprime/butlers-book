/// AR_PARKED=true until a real curated (non-generated) diagram exists.
///
/// Do not flip this for CustomPaint schematics, SVG placeholders, or future
/// vision models. Re-enable later: set [arParked] to `false`. Pictures then
/// show only when [inspectHasCuratedImage] is true. Show me where stays gated
/// by [locationVisualAidsEnabled] in `session_screen.dart`.
const bool arParked = true;

/// Inverse of [arParked]. Keep false while AR / junk location pictures are off.
const bool locationVisualAidsEnabled = !arParked;

/// Repair visuals in `lib/visuals/`: typical-layout diagrams drawn in code,
/// an exploded view, and a camera outline the household lines up by hand.
///
/// Turned on 2026-12-07 at the owner's request ("the ar and matched exploded
/// diagrams and visualization of the steps needs to be happening"). Separate
/// from [arParked], which still governs the old generated location pictures.
/// Display only: never ranking, diagnosis or tracking.
const bool repairVisualsEnabled = true;
