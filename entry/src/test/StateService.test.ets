import { describe, it, expect } from '@ohos/hypium';
import {
  DEVICE_META,
  ExecutionResult,
  LabRule,
  LabState,
  SCENE_PRESETS
} from '../main/ets/model/LabModels';
import {
  cloneRule,
  createBlankRule,
  createInitialState
} from '../main/ets/model/LabDefaults';
import { runRules } from '../main/ets/model/RuleEngine';
import {
  activeSceneName,
  clearLogs,
  deleteRule,
  enableCount,
  encodeState,
  environmentFromScene,
  recordExecution,
  resetState,
  restoreState,
  setRuleEnabled,
  updateEnvironment,
  upsertRule
} from '../main/ets/service/LabStateService';

const NOW: number = 1700000000000;

function runAt(state: LabState, now: number): ExecutionResult {
  return runRules(state.rules, state.environment, state.devices, '测试', '手动环境', now);
}

export default function stateServiceTest() {
  describe('LabStateService', () => {
    it('seed_contains_required_rule_device_and_scene_coverage', 0, () => {
      const state: LabState = createInitialState(NOW);
      expect(state.rules.length).assertEqual(4);
      expect(state.rules.length >= 4).assertTrue();
      expect(DEVICE_META.length >= 4).assertTrue();
      expect(SCENE_PRESETS.length >= 2).assertTrue();
      expect(state.logs.length).assertEqual(0);
      expect(enableCount(state)).assertEqual(4);

      let twoConditionRules: number = 0;
      for (let i = 0; i < state.rules.length; i++) {
        if (state.rules[i].conditions.length === 2) {
          twoConditionRules++;
        }
      }
      expect(twoConditionRules >= 1).assertTrue();
    });

    it('scene_run_updates_environment_devices_and_log', 0, () => {
      let state: LabState = createInitialState(NOW);
      const environment = environmentFromScene('scene-night');
      state = updateEnvironment(state, environment, 'scene-night');
      const result: ExecutionResult = runRules(state.rules, state.environment, state.devices,
        '场景演练', '夜晚回南', NOW + 5);
      state = recordExecution(state, result);

      expect(state.environment.temperature).assertEqual(27);
      expect(state.environment.humidity).assertEqual(82);
      expect(state.environment.illuminance).assertEqual(35);
      expect(state.activeSceneId).assertEqual('scene-night');
      expect(state.logs.length).assertEqual(1);
      expect(state.lastRunAt).assertEqual(NOW + 5);
      expect(state.devices.acMode).assertEqual(2);
      expect(state.devices.lightPower).assertEqual(1);
      expect(state.devices.curtainOpen).assertEqual(100);
      expect(state.devices.purifierPower).assertEqual(1);
      expect(activeSceneName(state.activeSceneId)).assertEqual('夜晚回南');
    });

    it('upsert_toggle_and_delete_rule_support_crud_flow', 0, () => {
      let state: LabState = createInitialState(NOW);
      const blank: LabRule = createBlankRule(NOW + 1);
      state = upsertRule(state, blank);
      expect(state.rules.length).assertEqual(5);

      const renamed: LabRule = cloneRule(blank);
      renamed.name = '夜间静音';
      renamed.priority = 1;
      state = upsertRule(state, renamed);
      expect(state.rules.length).assertEqual(5);
      expect(state.rules[4].name).assertEqual('夜间静音');
      expect(state.rules[4].priority).assertEqual(1);

      state = setRuleEnabled(state, blank.id, false);
      expect(state.rules[4].enabled).assertFalse();
      state = deleteRule(state, blank.id);
      expect(state.rules.length).assertEqual(4);

      const same: LabState = deleteRule(state, 'not-exist');
      expect(same.rules.length).assertEqual(4);
      const sameToggle: LabState = setRuleEnabled(state, 'not-exist', true);
      expect(sameToggle.rules.length).assertEqual(4);
    });

    it('execution_log_is_capped_and_original_state_is_not_mutated', 0, () => {
      let state: LabState = createInitialState(NOW);
      const original: LabState = state;
      for (let i = 0; i < 30; i++) {
        const result: ExecutionResult = runAt(state, NOW + i * 1000);
        state = recordExecution(state, result);
      }
      expect(state.logs.length).assertEqual(24);
      expect(state.logs[0].timestamp).assertEqual(NOW + 29000);
      expect(original.logs.length).assertEqual(0);
    });

    it('encode_and_restore_roundtrip_keeps_business_data', 0, () => {
      let state: LabState = createInitialState(NOW);
      state = updateEnvironment(state, { temperature: 31, humidity: 76, illuminance: 220 },
        'scene-afternoon');
      const result: ExecutionResult = runAt(state, NOW + 1000);
      state = recordExecution(state, result);
      const raw: string = encodeState(state);
      const restored = restoreState(raw, NOW + 2000);

      expect(restored.recovered).assertFalse();
      expect(restored.hadSavedData).assertTrue();
      expect(restored.state.rules.length).assertEqual(state.rules.length);
      expect(restored.state.rules[0].priority).assertEqual(state.rules[0].priority);
      expect(restored.state.logs.length).assertEqual(1);
      expect(restored.state.logs[0].environment.humidity).assertEqual(76);
      expect(restored.state.devices.acMode).assertEqual(0);
      expect(restored.state.devices.curtainOpen).assertEqual(100);
      expect(restored.state.activeSceneId).assertEqual('scene-afternoon');
    });

    it('corrupted_json_falls_back_to_seed_state', 0, () => {
      const broken = restoreState('{"version":1, not-json', NOW);
      expect(broken.recovered).assertTrue();
      expect(broken.hadSavedData).assertTrue();
      expect(broken.state.rules.length).assertEqual(4);
      expect(broken.state.logs.length).assertEqual(0);

      const wrongShape = restoreState('{"version":99}', NOW);
      expect(wrongShape.recovered).assertTrue();
      expect(wrongShape.state.rules.length).assertEqual(4);
    });

    it('invalid_rule_is_dropped_but_valid_rules_are_kept', 0, () => {
      const state: LabState = createInitialState(NOW);
      const valid: LabRule = cloneRule(state.rules[0]);
      const invalid: LabRule = cloneRule(state.rules[1]);
      invalid.id = 'bad-rule';
      invalid.conditions[0].value = 999;
      const duplicateId: LabRule = cloneRule(state.rules[2]);
      duplicateId.id = valid.id;
      state.rules = [valid, invalid, duplicateId];
      const raw: string = encodeState(state);

      const restored = restoreState(raw, NOW + 10);
      expect(restored.recovered).assertTrue();
      expect(restored.state.rules.length).assertEqual(1);
      expect(restored.state.rules[0].id).assertEqual(valid.id);
      expect(restored.state.logs.length).assertEqual(0);
    });

    it('environment_clamp_handles_out_of_range_thresholds', 0, () => {
      const state: LabState = createInitialState(NOW);
      const next: LabState = updateEnvironment(state,
        { temperature: 99, humidity: 5, illuminance: 5000 }, '');
      expect(next.environment.temperature).assertEqual(40);
      expect(next.environment.humidity).assertEqual(20);
      expect(next.environment.illuminance).assertEqual(1000);
      expect(next.activeSceneId).assertEqual('');
      const cleared: LabState = clearLogs(next);
      expect(cleared.logs.length).assertEqual(0);
      const reset: LabState = resetState(NOW);
      expect(reset.rules.length).assertEqual(4);
    });
  });
}
