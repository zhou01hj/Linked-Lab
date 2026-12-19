import {
  DeviceState,
  EnvironmentState,
  ExecutionLog,
  ExecutionResult,
  LabRule,
  LabState,
  LAB_DB_VERSION,
  MAX_LOG_COUNT,
  SCENE_PRESETS
} from '../model/LabModels';
import {
  cloneDevices,
  cloneEnvironment,
  cloneRule,
  createInitialDevices,
  createInitialEnvironment,
  createInitialState,
  createSeedRules
} from '../model/LabDefaults';
import { validateRule } from '../model/RuleValidator';

export interface RestoreResult {
  state: LabState;
  recovered: boolean;
  message: string;
  hadSavedData: boolean;
}

function isIntegerInRange(value: number, min: number, max: number): boolean {
  return typeof value === 'number' && !isNaN(value) && Math.floor(value) === value &&
    value >= min && value <= max;
}

function clampInteger(value: number, min: number, max: number, fallback: number): number {
  if (typeof value !== 'number' || isNaN(value)) {
    return fallback;
  }
  const rounded: number = Math.round(value);
  if (rounded < min) {
    return min;
  }
  if (rounded > max) {
    return max;
  }
  return rounded;
}

export function clampEnvironment(environment: EnvironmentState): EnvironmentState {
  return {
    temperature: clampInteger(environment.temperature, 16, 40, 26),
    humidity: clampInteger(environment.humidity, 20, 100, 55),
    illuminance: clampInteger(environment.illuminance, 0, 1000, 300)
  };
}

function isEnvironmentValid(environment: EnvironmentState): boolean {
  if (!environment) {
    return false;
  }
  return isIntegerInRange(environment.temperature, 16, 40) &&
    isIntegerInRange(environment.humidity, 20, 100) &&
    isIntegerInRange(environment.illuminance, 0, 1000);
}

function isDeviceStateValid(devices: DeviceState): boolean {
  if (!devices) {
    return false;
  }
  return isIntegerInRange(devices.acPower, 0, 1) &&
    isIntegerInRange(devices.acMode, 0, 3) &&
    isIntegerInRange(devices.acTarget, 16, 30) &&
    isIntegerInRange(devices.lightPower, 0, 1) &&
    isIntegerInRange(devices.lightBrightness, 0, 100) &&
    isIntegerInRange(devices.curtainOpen, 0, 100) &&
    isIntegerInRange(devices.humidifierPower, 0, 1) &&
    isIntegerInRange(devices.humidifierLevel, 1, 3) &&
    isIntegerInRange(devices.purifierPower, 0, 1);
}

function validSceneId(sceneId: string): boolean {
  for (let i = 0; i < SCENE_PRESETS.length; i++) {
    if (SCENE_PRESETS[i].id === sceneId) {
      return true;
    }
  }
  return false;
}

function isLogShapeValid(log: ExecutionLog): boolean {
  if (!log) {
    return false;
  }
  return typeof log.id === 'string' && typeof log.timestamp === 'number' &&
    !isNaN(log.timestamp) && Array.isArray(log.ruleTraces) &&
    Array.isArray(log.conflicts) && Array.isArray(log.appliedActions) &&
    Array.isArray(log.executionOrder) && Array.isArray(log.triggeredRuleIds) &&
    typeof log.summary === 'string';
}

export function encodeState(state: LabState): string {
  return JSON.stringify(state);
}

function cloneState(state: LabState): LabState {
  const rules: LabRule[] = [];
  for (let i = 0; i < state.rules.length; i++) {
    rules.push(cloneRule(state.rules[i]));
  }
  const logs: ExecutionLog[] = [];
  for (let i = 0; i < state.logs.length; i++) {
    logs.push(state.logs[i]);
  }
  return {
    version: LAB_DB_VERSION,
    rules: rules,
    environment: cloneEnvironment(state.environment),
    devices: cloneDevices(state.devices),
    logs: logs,
    activeSceneId: state.activeSceneId,
    initializedAt: state.initializedAt,
    lastRunAt: state.lastRunAt
  };
}

export function restoreState(raw: string, now: number): RestoreResult {
  if (raw.trim().length === 0) {
    return {
      state: createInitialState(now),
      recovered: false,
      message: '',
      hadSavedData: false
    };
  }
  try {
    const parsed: LabState = JSON.parse(raw) as LabState;
    if (parsed.version !== LAB_DB_VERSION || !Array.isArray(parsed.rules) ||
      !Array.isArray(parsed.logs)) {
      return fallbackRestore(now);
    }

    let recovered: boolean = false;
    const rules: LabRule[] = [];
    const usedIds: string[] = [];
    for (let i = 0; i < parsed.rules.length; i++) {
      const candidate: LabRule = parsed.rules[i];
      let valid: boolean = false;
      if (candidate && typeof candidate.name === 'string' && Array.isArray(candidate.conditions) &&
        Array.isArray(candidate.actions) && typeof candidate.id === 'string') {
        valid = validateRule(candidate).valid && usedIds.indexOf(candidate.id) < 0;
      }
      if (valid) {
        rules.push(cloneRule(candidate));
        usedIds.push(candidate.id);
      } else {
        recovered = true;
      }
    }
    if (rules.length === 0) {
      const seeds: LabRule[] = createSeedRules(now);
      for (let i = 0; i < seeds.length; i++) {
        rules.push(seeds[i]);
      }
      recovered = true;
    }

    let environment: EnvironmentState = createInitialEnvironment();
    if (isEnvironmentValid(parsed.environment)) {
      environment = cloneEnvironment(parsed.environment);
    } else {
      recovered = true;
    }

    let devices: DeviceState = createInitialDevices();
    if (isDeviceStateValid(parsed.devices)) {
      devices = cloneDevices(parsed.devices);
    } else {
      recovered = true;
    }

    const logs: ExecutionLog[] = [];
    for (let i = 0; i < parsed.logs.length; i++) {
      if (isLogShapeValid(parsed.logs[i])) {
        logs.push(parsed.logs[i]);
      } else {
        recovered = true;
      }
      if (logs.length >= MAX_LOG_COUNT) {
        break;
      }
    }

    let activeSceneId: string = 'scene-afternoon';
    if (typeof parsed.activeSceneId === 'string' && validSceneId(parsed.activeSceneId)) {
      activeSceneId = parsed.activeSceneId;
    } else {
      recovered = true;
    }

    const initializedAt: number = typeof parsed.initializedAt === 'number' &&
      !isNaN(parsed.initializedAt) ? parsed.initializedAt : now;
    const lastRunAt: number = typeof parsed.lastRunAt === 'number' &&
      !isNaN(parsed.lastRunAt) ? parsed.lastRunAt : 0;
    if (typeof parsed.initializedAt !== 'number' || typeof parsed.lastRunAt !== 'number') {
      recovered = true;
    }

    return {
      state: {
        version: LAB_DB_VERSION,
        rules: rules,
        environment: environment,
        devices: devices,
        logs: logs,
        activeSceneId: activeSceneId,
        initializedAt: initializedAt,
        lastRunAt: lastRunAt
      },
      recovered: recovered,
      message: recovered ? '检测到本地数据异常，已自动修复并保留可用规则' : '',
      hadSavedData: true
    };
  } catch (error) {
    return fallbackRestore(now);
  }
}

function fallbackRestore(now: number): RestoreResult {
  return {
    state: createInitialState(now),
    recovered: true,
    message: '本地数据校验失败，已恢复为初始演示数据',
    hadSavedData: true
  };
}

export function upsertRule(state: LabState, rule: LabRule): LabState {
  const next: LabState = cloneState(state);
  let replaced: boolean = false;
  for (let i = 0; i < next.rules.length; i++) {
    if (next.rules[i].id === rule.id) {
      next.rules[i] = cloneRule(rule);
      replaced = true;
      break;
    }
  }
  if (!replaced) {
    next.rules.push(cloneRule(rule));
  }
  return next;
}

export function setRuleEnabled(state: LabState, ruleId: string, enabled: boolean): LabState {
  const next: LabState = cloneState(state);
  for (let i = 0; i < next.rules.length; i++) {
    if (next.rules[i].id === ruleId) {
      next.rules[i].enabled = enabled;
      break;
    }
  }
  return next;
}

export function deleteRule(state: LabState, ruleId: string): LabState {
  const next: LabState = cloneState(state);
  const remaining: LabRule[] = [];
  for (let i = 0; i < next.rules.length; i++) {
    if (next.rules[i].id !== ruleId) {
      remaining.push(next.rules[i]);
    }
  }
  next.rules = remaining;
  return next;
}

export function updateEnvironment(state: LabState, environment: EnvironmentState,
  activeSceneId: string): LabState {
  const next: LabState = cloneState(state);
  next.environment = clampEnvironment(environment);
  next.activeSceneId = activeSceneId;
  return next;
}

export function recordExecution(state: LabState, result: ExecutionResult): LabState {
  const next: LabState = cloneState(state);
  next.devices = cloneDevices(result.devices);
  next.lastRunAt = result.log.timestamp;
  next.logs.unshift(result.log);
  if (next.logs.length > MAX_LOG_COUNT) {
    next.logs = next.logs.slice(0, MAX_LOG_COUNT);
  }
  return next;
}

export function clearLogs(state: LabState): LabState {
  const next: LabState = cloneState(state);
  next.logs = [];
  return next;
}

export function resetState(now: number): LabState {
  return createInitialState(now);
}

export function resetRuleSeeds(state: LabState, now: number): LabState {
  const next: LabState = cloneState(state);
  next.rules = createSeedRules(now);
  next.logs = [];
  return next;
}

export function enableCount(state: LabState): number {
  let count: number = 0;
  for (let i = 0; i < state.rules.length; i++) {
    if (state.rules[i].enabled) {
      count++;
    }
  }
  return count;
}

export function activeSceneName(sceneId: string): string {
  for (let i = 0; i < SCENE_PRESETS.length; i++) {
    if (SCENE_PRESETS[i].id === sceneId) {
      return SCENE_PRESETS[i].name;
    }
  }
  return '手动环境';
}

export function environmentFromScene(sceneId: string): EnvironmentState {
  for (let i = 0; i < SCENE_PRESETS.length; i++) {
    if (SCENE_PRESETS[i].id === sceneId) {
      return {
        temperature: SCENE_PRESETS[i].temperature,
        humidity: SCENE_PRESETS[i].humidity,
        illuminance: SCENE_PRESETS[i].illuminance
      };
    }
  }
  return createInitialEnvironment();
}
