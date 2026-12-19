import { describe, it, expect } from '@ohos/hypium';
import {
  DeviceState,
  EnvCondition,
  EnvironmentState,
  LabRule,
  RuleAction
} from '../main/ets/model/LabModels';
import { createInitialState, cloneRule, cloneDevices } from '../main/ets/model/LabDefaults';
import {
  evaluateCondition,
  runRules
} from '../main/ets/model/RuleEngine';
import { validateRule } from '../main/ets/model/RuleValidator';
import { setRuleEnabled } from '../main/ets/service/LabStateService';

const NOW: number = 1700000000000;

function makeRule(id: string, priority: number, createdAt: number, action: RuleAction,
  enabled: boolean = true): LabRule {
  return {
    id: id,
    name: '测试规则' + id,
    enabled: enabled,
    priority: priority,
    conditions: [{ metric: 'temperature', operator: '>=', value: 28 }],
    actions: [action],
    createdAt: createdAt
  };
}

export default function ruleEngineTest() {
  describe('RuleEngine', () => {
    it('normal_single_condition_triggers_and_priority_conflict', 0, () => {
      const state = createInitialState(NOW);
      const environment: EnvironmentState = { temperature: 31, humidity: 76, illuminance: 220 };
      const result = runRules(state.rules, environment, state.devices, '测试', '午后闷热', NOW);

      expect(result.matchedRuleIds.length).assertEqual(3);
      expect(result.devices.acPower).assertEqual(1);
      expect(result.devices.acMode).assertEqual(0);
      expect(result.devices.acTarget).assertEqual(24);
      expect(result.devices.curtainOpen).assertEqual(100);
      expect(result.devices.purifierPower).assertEqual(1);
      expect(result.devices.humidifierPower).assertEqual(0);
      expect(result.conflicts.length).assertEqual(2);
      expect(result.log.executionOrder.length).assertEqual(3);
      expect(result.log.summary).assertContain('触发 3 条规则');
    });

    it('two_condition_rule_requires_both_conditions', 0, () => {
      const state = createInitialState(NOW);
      let ventRule: LabRule | null = null;
      for (let i = 0; i < state.rules.length; i++) {
        if (state.rules[i].id === 'rule-vent') {
          ventRule = state.rules[i];
        }
      }
      expect(ventRule !== null).assertTrue();
      if (ventRule === null) {
        return;
      }
      const onlyRule: LabRule[] = [ventRule];
      const dry: EnvironmentState = { temperature: 27, humidity: 55, illuminance: 500 };
      const dryResult = runRules(onlyRule, dry, state.devices, '测试', '手动环境', NOW);
      expect(dryResult.matchedRuleIds.length).assertEqual(0);

      const humid: EnvironmentState = { temperature: 27, humidity: 65, illuminance: 500 };
      const humidResult = runRules(onlyRule, humid, state.devices, '测试', '手动环境', NOW);
      expect(humidResult.matchedRuleIds.length).assertEqual(1);
      expect(humidResult.devices.curtainOpen).assertEqual(100);
    });

    it('boundary_operators_are_inclusive_or_strict_as_declared', 0, () => {
      const environment: EnvironmentState = { temperature: 28, humidity: 70, illuminance: 100 };
      const gte: EnvCondition = { metric: 'temperature', operator: '>=', value: 28 };
      const gt: EnvCondition = { metric: 'temperature', operator: '>', value: 28 };
      const lte: EnvCondition = { metric: 'humidity', operator: '<=', value: 70 };
      const lt: EnvCondition = { metric: 'illuminance', operator: '<', value: 100 };
      const eq: EnvCondition = { metric: 'temperature', operator: '==', value: 28 };

      expect(evaluateCondition(gte, environment)).assertTrue();
      expect(evaluateCondition(gt, environment)).assertFalse();
      expect(evaluateCondition(lte, environment)).assertTrue();
      expect(evaluateCondition(lt, environment)).assertFalse();
      expect(evaluateCondition(eq, environment)).assertTrue();
    });

    it('disabled_rule_does_not_take_part_in_execution', 0, () => {
      const state = setRuleEnabled(createInitialState(NOW), 'rule-cool', false);
      const env: EnvironmentState = { temperature: 31, humidity: 76, illuminance: 220 };
      const result = runRules(state.rules, env, state.devices, '测试', '午后闷热', NOW);

      let hasCool: boolean = false;
      for (let i = 0; i < result.matchedRuleIds.length; i++) {
        if (result.matchedRuleIds[i] === 'rule-cool') {
          hasCool = true;
        }
      }
      expect(hasCool).assertFalse();
      expect(result.matchedRuleIds.length).assertEqual(2);
      expect(result.devices.acMode).assertEqual(2);
      expect(result.devices.acTarget).assertEqual(26);
    });

    it('higher_priority_rule_wins_conflicting_field', 0, () => {
      const state = createInitialState(NOW);
      const low: LabRule = makeRule('low', 2, 100, { device: 'light', field: 'brightness', value: 20 });
      const high: LabRule = makeRule('high', 1, 200, { device: 'light', field: 'brightness', value: 90 });
      const result = runRules([low, high], state.environment, state.devices, '测试', '手动环境', NOW);

      expect(result.devices.lightBrightness).assertEqual(90);
      expect(result.conflicts.length).assertEqual(1);
      expect(result.conflicts[0].winnerRuleId).assertEqual('high');
      expect(result.conflicts[0].loserRuleId).assertEqual('low');
      expect(result.conflicts[0].reason).assertEqual('priority');
      expect(result.log.appliedActions.length).assertEqual(1);
    });

    it('same_priority_conflict_uses_creation_order', 0, () => {
      const state = createInitialState(NOW);
      const early: LabRule = makeRule('early', 2, 100, { device: 'light', field: 'brightness', value: 80 });
      const late: LabRule = makeRule('late', 2, 200, { device: 'light', field: 'brightness', value: 20 });
      const result = runRules([late, early], state.environment, state.devices, '测试', '手动环境', NOW);

      expect(result.devices.lightBrightness).assertEqual(80);
      expect(result.conflicts.length).assertEqual(1);
      expect(result.conflicts[0].winnerRuleId).assertEqual('early');
      expect(result.conflicts[0].reason).assertEqual('createdAt');
    });

    it('no_trigger_keeps_device_state_unchanged', 0, () => {
      const state = createInitialState(NOW);
      const before: DeviceState = cloneDevices(state.devices);
      const env: EnvironmentState = { temperature: 22, humidity: 45, illuminance: 600 };
      const result = runRules(state.rules, env, before, '测试', '手动环境', NOW);

      expect(result.matchedRuleIds.length).assertEqual(0);
      expect(result.devices.acPower).assertEqual(before.acPower);
      expect(result.devices.lightPower).assertEqual(before.lightPower);
      expect(result.devices.curtainOpen).assertEqual(before.curtainOpen);
      expect(result.conflicts.length).assertEqual(0);
      expect(result.log.summary).assertContain('未触发规则');
    });

    it('invalid_rules_are_rejected_by_validator', 0, () => {
      const state = createInitialState(NOW);
      const base: LabRule = cloneRule(state.rules[0]);
      expect(validateRule(base).valid).assertTrue();

      const badThreshold: LabRule = cloneRule(base);
      badThreshold.conditions[0].value = 99;
      expect(validateRule(badThreshold).valid).assertFalse();

      const badActions: LabRule = cloneRule(base);
      badActions.actions = [];
      expect(validateRule(badActions).valid).assertFalse();

      const duplicateAction: LabRule = cloneRule(base);
      duplicateAction.actions.push({ device: 'ac', field: 'power', value: 0 });
      expect(validateRule(duplicateAction).valid).assertFalse();

      const badPriority: LabRule = cloneRule(base);
      badPriority.priority = 6;
      expect(validateRule(badPriority).valid).assertFalse();
    });
  });
}
