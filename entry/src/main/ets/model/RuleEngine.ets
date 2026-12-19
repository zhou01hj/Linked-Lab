import {
  ActionOutcome,
  ActionTrace,
  ConditionTrace,
  ConflictReason,
  ConflictTrace,
  DeviceId,
  DeviceState,
  EnvironmentState,
  EnvCondition,
  ExecutionLog,
  ExecutionResult,
  LabRule,
  RuleAction,
  RuleTrace,
  MAX_LOG_COUNT
} from './LabModels';
import {
  actionKey,
  conflictFieldLabel,
  deviceMetaOf,
  metricValueOf
} from './Formatters';
import { cloneDevices, cloneEnvironment } from './LabDefaults';

function compareRules(a: LabRule, b: LabRule): number {
  if (a.priority !== b.priority) {
    return a.priority - b.priority;
  }
  if (a.createdAt !== b.createdAt) {
    return a.createdAt - b.createdAt;
  }
  if (a.id < b.id) {
    return -1;
  }
  if (a.id > b.id) {
    return 1;
  }
  return 0;
}

export function sortRulesForExecution(rules: LabRule[]): LabRule[] {
  const ordered: LabRule[] = [];
  for (let i = 0; i < rules.length; i++) {
    ordered.push(rules[i]);
  }
  ordered.sort((a: LabRule, b: LabRule) => compareRules(a, b));
  return ordered;
}

export function evaluateCondition(condition: EnvCondition, environment: EnvironmentState): boolean {
  const actual: number = metricValueOf(environment, condition.metric);
  if (condition.operator === '>=') {
    return actual >= condition.value;
  }
  if (condition.operator === '<=') {
    return actual <= condition.value;
  }
  if (condition.operator === '>') {
    return actual > condition.value;
  }
  if (condition.operator === '<') {
    return actual < condition.value;
  }
  return actual === condition.value;
}

export function conditionPassed(condition: EnvCondition, environment: EnvironmentState): boolean {
  return evaluateCondition(condition, environment);
}

export function applyAction(devices: DeviceState, action: RuleAction): DeviceState {
  const next: DeviceState = cloneDevices(devices);
  if (action.device === 'ac') {
    if (action.field === 'power') {
      next.acPower = action.value === 1 ? 1 : 0;
    } else if (action.field === 'mode') {
      if (action.value >= 0 && action.value <= 3) {
        next.acMode = action.value;
      }
    } else if (action.field === 'target') {
      if (action.value >= 16 && action.value <= 30) {
        next.acTarget = action.value;
      }
    }
    return next;
  }
  if (action.device === 'light') {
    if (action.field === 'power') {
      next.lightPower = action.value === 1 ? 1 : 0;
    } else if (action.field === 'brightness') {
      if (action.value >= 0 && action.value <= 100) {
        next.lightBrightness = action.value;
      }
    }
    return next;
  }
  if (action.device === 'curtain') {
    if (action.field === 'open' && action.value >= 0 && action.value <= 100) {
      next.curtainOpen = action.value;
    }
    return next;
  }
  if (action.device === 'humidifier') {
    if (action.field === 'power') {
      next.humidifierPower = action.value === 1 ? 1 : 0;
    } else if (action.field === 'level' && action.value >= 1 && action.value <= 3) {
      next.humidifierLevel = action.value;
    }
    return next;
  }
  if (action.device === 'purifier' && action.field === 'power') {
    next.purifierPower = action.value === 1 ? 1 : 0;
  }
  return next;
}

function buildRuleTrace(rule: LabRule, environment: EnvironmentState,
  triggeredRules: LabRule[], keyIndex: Map<string, number>, winnerRuleIds: string[],
  winnerValues: number[], conflicts: ConflictTrace[]): RuleTrace {
  const conditionTraces: ConditionTrace[] = [];
  const actionTraces: ActionTrace[] = [];
  let matched: boolean = rule.enabled;
  if (rule.enabled) {
    for (let i = 0; i < rule.conditions.length; i++) {
      const condition: EnvCondition = rule.conditions[i];
      const actual: number = metricValueOf(environment, condition.metric);
      const passed: boolean = evaluateCondition(condition, environment);
      conditionTraces.push({
        condition: condition,
        actual: actual,
        passed: passed
      });
      if (!passed) {
        matched = false;
      }
    }
  }
  if (rule.enabled && matched) {
    for (let i = 0; i < rule.actions.length; i++) {
      const action: RuleAction = rule.actions[i];
      const key: string = actionKey(action.device, action.field);
      const safeIndex: number = keyIndex.has(key) ? (keyIndex.get(key) as number) : -1;
      let outcome: ActionOutcome = 'applied';
      let overriddenByRuleId: string = '';
      let overriddenByRuleName: string = '';
      if (safeIndex >= 0) {
        const winnerId: string = winnerRuleIds[safeIndex];
        const winnerValue: number = winnerValues[safeIndex];
        if (winnerId !== rule.id) {
          if (winnerValue === action.value) {
            outcome = 'duplicate';
          } else {
            outcome = 'overridden';
          }
          overriddenByRuleId = winnerId;
          for (let j = 0; j < triggeredRules.length; j++) {
            if (triggeredRules[j].id === winnerId) {
              overriddenByRuleName = triggeredRules[j].name;
              break;
            }
          }
          if (outcome === 'overridden') {
            let winnerPriority: number = 0;
            const winnerRule: LabRule = findRule(triggeredRules, winnerId);
            winnerPriority = winnerRule.priority;
            let reason: ConflictReason = 'createdAt';
            if (winnerPriority < rule.priority) {
              reason = 'priority';
            }
            conflicts.push({
              key: key,
              label: conflictFieldLabel(action.device, action.field),
              winnerRuleId: winnerId,
              winnerRuleName: winnerRule.name,
              winnerPriority: winnerPriority,
              winnerValue: winnerValue,
              loserRuleId: rule.id,
              loserRuleName: rule.name,
              loserPriority: rule.priority,
              loserValue: action.value,
              reason: reason
            });
          }
        }
      }
      actionTraces.push({
        ruleId: rule.id,
        ruleName: rule.name,
        device: action.device,
        field: action.field,
        value: action.value,
        outcome: outcome,
        overriddenByRuleId: overriddenByRuleId,
        overriddenByRuleName: overriddenByRuleName
      });
    }
  }
  return {
    ruleId: rule.id,
    ruleName: rule.name,
    priority: rule.priority,
    enabled: rule.enabled,
    matched: rule.enabled && matched,
    conditionTraces: conditionTraces,
    actionTraces: actionTraces
  };
}

function findRule(rules: LabRule[], id: string): LabRule {
  for (let i = 0; i < rules.length; i++) {
    if (rules[i].id === id) {
      return rules[i];
    }
  }
  return rules[0];
}

export function runRules(rules: LabRule[], environment: EnvironmentState, currentDevices: DeviceState,
  source: string, sceneName: string, now: number): ExecutionResult {
  const ordered: LabRule[] = sortRulesForExecution(rules);
  const triggered: LabRule[] = [];
  for (let i = 0; i < ordered.length; i++) {
    const rule: LabRule = ordered[i];
    if (!rule.enabled) {
      continue;
    }
    let matched: boolean = true;
    for (let j = 0; j < rule.conditions.length; j++) {
      if (!evaluateCondition(rule.conditions[j], environment)) {
        matched = false;
        break;
      }
    }
    if (matched) {
      triggered.push(rule);
    }
  }

  const winnerRuleIds: string[] = [];
  const winnerValues: number[] = [];
  const keyIndex: Map<string, number> = new Map<string, number>();
  const conflicts: ConflictTrace[] = [];

  for (let i = 0; i < triggered.length; i++) {
    const rule: LabRule = triggered[i];
    for (let j = 0; j < rule.actions.length; j++) {
      const action: RuleAction = rule.actions[j];
      const key: string = actionKey(action.device, action.field);
      if (!keyIndex.has(key)) {
        keyIndex.set(key, winnerRuleIds.length);
        winnerRuleIds.push(rule.id);
        winnerValues.push(action.value);
      }
    }
  }

  const traces: RuleTrace[] = [];
  for (let i = 0; i < ordered.length; i++) {
    traces.push(buildRuleTrace(ordered[i], environment, triggered, keyIndex,
      winnerRuleIds, winnerValues, conflicts));
  }

  let devices: DeviceState = cloneDevices(currentDevices);
  const appliedActions: ActionTrace[] = [];
  for (let i = 0; i < triggered.length; i++) {
    const rule: LabRule = triggered[i];
    for (let j = 0; j < rule.actions.length; j++) {
      const action: RuleAction = rule.actions[j];
      const key: string = actionKey(action.device, action.field);
      const index: number = keyIndex.has(key) ? (keyIndex.get(key) as number) : -1;
      if (index >= 0 && winnerRuleIds[index] === rule.id) {
        devices = applyAction(devices, action);
        appliedActions.push({
          ruleId: rule.id,
          ruleName: rule.name,
          device: action.device,
          field: action.field,
          value: action.value,
          outcome: 'applied',
          overriddenByRuleId: '',
          overriddenByRuleName: ''
        });
      }
    }
  }

  const executionOrder: string[] = [];
  const matchedRuleIds: string[] = [];
  for (let i = 0; i < triggered.length; i++) {
    executionOrder.push(triggered[i].name);
    matchedRuleIds.push(triggered[i].id);
  }

  let summary: string = '未触发规则，设备保持原状态';
  if (triggered.length > 0) {
    let conflictSuffix: string = '';
    if (conflicts.length > 0) {
      conflictSuffix = '，裁决 ' + conflicts.length + ' 处冲突';
    }
    summary = '触发 ' + triggered.length + ' 条规则，执行 ' + appliedActions.length +
      ' 个动作' + conflictSuffix;
  }

  const log: ExecutionLog = {
    id: 'run-' + now.toString(),
    timestamp: now,
    source: source,
    sceneName: sceneName,
    environment: cloneEnvironment(environment),
    ruleTraces: traces,
    conflicts: conflicts,
    appliedActions: appliedActions,
    executionOrder: executionOrder,
    deviceSnapshot: cloneDevices(devices),
    triggeredRuleIds: matchedRuleIds,
    summary: summary
  };

  return {
    log: log,
    devices: devices,
    matchedRuleIds: matchedRuleIds,
    conflicts: conflicts
  };
}

export function logCountAfterAppend(count: number): number {
  if (count > MAX_LOG_COUNT) {
    return MAX_LOG_COUNT;
  }
  return count;
}

export function describeConflictForLog(conflict: ConflictTrace): string {
  const reason: string = conflict.reason === 'priority' ? '优先级 P' + conflict.winnerPriority :
    '同优先级按创建顺序';
  return conflict.label + '：' + conflict.winnerRuleName + '（' + conflict.winnerValue.toString() +
    '）覆盖 ' + conflict.loserRuleName + '（' + conflict.loserValue.toString() + '），依据：' + reason;
}

export function deviceNameOf(device: DeviceId): string {
  return deviceMetaOf(device).name;
}
