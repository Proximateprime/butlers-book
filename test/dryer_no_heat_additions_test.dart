import 'package:flutter_test/flutter_test.dart';
import 'package:modern_butlers_book/helpers/easy_airflow_checks.dart';
import 'package:modern_butlers_book/helpers/evidence_prompt_match.dart';
import 'package:modern_butlers_book/helpers/failure_mode_standing.dart';
import 'package:modern_butlers_book/models/evidence.dart';
import 'package:modern_butlers_book/models/repair_session.dart';
import 'package:modern_butlers_book/services/knowledge_package_repository.dart';

Evidence _answer(String templateId, String answer) {
  return Evidence(
    id: 'e-$templateId',
    sessionId: 'session-1',
    applianceId: 'appliance-1',
    type: EvidenceType.structuredAnswer,
    observation: templateId,
    answer: answer,
    templateId: templateId,
    collectedAt: DateTime.utc(2026, 12, 7),
    collectedInState: RepairSessionState.evidenceCollection,
    source: EvidenceSource.user,
    schemaVersion: '1.0',
  );
}

/// Owner-approved dryer no-heat additions (dryer-core 1.4.3, 2026-12-07).
void main() {
  final package = KnowledgePackageRepository().loadById('dryer-core')!;

  bool supported(String modeId, List<Evidence> evidence) {
    return evaluateFailureModeStandings(
      package: package,
      evidence: evidence,
    )[modeId]!
        .isSupported;
  }

  test('dryer-core is 1.4.3 with the same 41 modes', () {
    expect(package.version, '1.4.3');
    expect(package.failureModes, hasLength(41));
  });

  test('restart after cooling also supports the high-limit thermostat', () {
    expect(
      supported('high-limit-thermostat-open', [
        _answer(
          'thermal-reset-control',
          'Started again after cooling 30+ minutes',
        ),
      ]),
      isTrue,
    );
  });

  test('electronic controls rule out the mechanical timer mode', () {
    expect(
      supported('timer-advanced-no-heat-portion', [
        _answer('timer-heat-portion', 'Electronic controls (no timer dial)'),
      ]),
      isFalse,
    );
  });

  test('a recent power event supports missing leg and supply connection', () {
    final template = package.evidenceTemplates
        .singleWhere((t) => t.id == 'power-event-before-no-heat');
    expect(template.answerChoices, [
      'Yes, right after one of those',
      'No, nothing like that',
      'Not sure',
    ]);
    expect(template.excludeByAnswer, isEmpty);
    final evidence = [
      _answer('power-event-before-no-heat', 'Yes, right after one of those'),
    ];
    expect(supported('missing-leg-240v-supply', evidence), isTrue);
    expect(supported('electric-supply-connection-fault', evidence), isTrue);
  });

  test('electric no-heat asks power event and breaker after airflow looks', () {
    final remaining = package.evidenceTemplates
        .where(
          (t) =>
              t.id == 'power-event-before-no-heat' ||
              t.id == 'breaker-tripped-check',
        )
        .toList();
    expect(
      nextEasyAirflowCheckTemplate(
        remaining: remaining,
        polarity: HeatPathPolarity.noHeat,
        includeElectricSupplyChecks: true,
      )?.id,
      'power-event-before-no-heat',
    );
    expect(
      nextEasyAirflowCheckTemplate(
        remaining: remaining,
        polarity: HeatPathPolarity.noHeat,
      ),
      isNull,
    );
  });
}
