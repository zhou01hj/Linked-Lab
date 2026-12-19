export type MetricKey = 'temperature' | 'humidity' | 'illuminance';

export type CompareOperator = '>=' | '<=' | '>' | '<' | '==';

export type DeviceId = 'ac' | 'light' | 'curtain' | 'humidifier' | 'purifier';

export type ActionField = 'power' | 'mode' | 'target' | 'brightness' | 'open' | 'level';

export type ActionOutcome = 'applied' | 'overridden' | 'duplicate';

export type ConflictReason = 'priority' | 'createdAt';

export interface EnvCondition {
  metric: MetricKey;
  operator: CompareOperator;
  value: number;
}

export interface RuleAction {
  device: DeviceId;
  field: ActionField;
  value: number;
}

export interface LabRule {
  id: string;
  name: string;
  enabled: boolean;
  priority: number;
  conditions: EnvCondition[];
  actions: RuleAction[];
  createdAt: number;
}

export interface EnvironmentState {
  temperature: number;
  humidity: number;
  illuminance: number;
}

export interface DeviceState {
  acPower: number;
  acMode: number;
  acTarget: number;
  lightPower: number;
  lightBrightness: number;
  curtainOpen: number;
  humidifierPower: number;
  humidifierLevel: number;
  purifierPower: number;
}

export interface ConditionTrace {
  condition: EnvCondition;
  actual: number;
  passed: boolean;
}

export interface ActionTrace {
  ruleId: string;
  ruleName: string;
  device: DeviceId;
  field: ActionField;
  value: number;
  outcome: ActionOutcome;
  overriddenByRuleId: string;
  overriddenByRuleName: string;
}

export interface RuleTrace {
  ruleId: string;
  ruleName: string;
  priority: number;
  enabled: boolean;
  matched: boolean;
  conditionTraces: ConditionTrace[];
  actionTraces: ActionTrace[];
}

export interface ConflictTrace {
  key: string;
  label: string;
  winnerRuleId: string;
  winnerRuleName: string;
  winnerPriority: number;
  winnerValue: number;
  loserRuleId: string;
  loserRuleName: string;
  loserPriority: number;
  loserValue: number;
  reason: ConflictReason;
}

export interface ExecutionLog {
  id: string;
  timestamp: number;
  source: string;
  sceneName: string;
  environment: EnvironmentState;
  ruleTraces: RuleTrace[];
  conflicts: ConflictTrace[];
  appliedActions: ActionTrace[];
  executionOrder: string[];
  deviceSnapshot: DeviceState;
  triggeredRuleIds: string[];
  summary: string;
}

export interface LabState {
  version: number;
  rules: LabRule[];
  environment: EnvironmentState;
  devices: DeviceState;
  logs: ExecutionLog[];
  activeSceneId: string;
  initializedAt: number;
  lastRunAt: number;
}

export interface ExecutionResult {
  log: ExecutionLog;
  devices: DeviceState;
  matchedRuleIds: string[];
  conflicts: ConflictTrace[];
}

export interface DeviceMeta {
  id: DeviceId;
  name: string;
  hint: string;
  glyph: string;
  accent: string;
  soft: string;
}

export interface MetricMeta {
  key: MetricKey;
  label: string;
  unit: string;
  glyph: string;
  min: number;
  max: number;
  step: number;
}

export interface LabScene {
  id: string;
  name: string;
  caption: string;
  temperature: number;
  humidity: number;
  illuminance: number;
}

export const LAB_DB_VERSION: number = 1;
export const MAX_LOG_COUNT: number = 24;
export const AC_MODE_NAMES: string[] = ['制冷', '制热', '除湿', '送风'];

export const DEVICE_META: DeviceMeta[] = [
  {
    id: 'ac',
    name: '空调',
    hint: '温度与湿度调节',
    glyph: '冷',
    accent: '#2D7FF9',
    soft: '#E8F1FF'
  },
  {
    id: 'light',
    name: '灯光',
    hint: '亮度与开关',
    glyph: '光',
    accent: '#E0A426',
    soft: '#FFF5D9'
  },
  {
    id: 'curtain',
    name: '窗帘',
    hint: '开合度控制',
    glyph: '帘',
    accent: '#8B6FC9',
    soft: '#F0EAFF'
  },
  {
    id: 'humidifier',
    name: '加湿器',
    hint: '雾量与启停',
    glyph: '湿',
    accent: '#28A6A2',
    soft: '#E3F7F5'
  },
  {
    id: 'purifier',
    name: '净化器',
    hint: '空气循环',
    glyph: '净',
    accent: '#4E9B57',
    soft: '#E7F5E9'
  }
];

export const METRIC_META: MetricMeta[] = [
  {
    key: 'temperature',
    label: '温度',
    unit: '°C',
    glyph: '温',
    min: 16,
    max: 40,
    step: 1
  },
  {
    key: 'humidity',
    label: '湿度',
    unit: '%',
    glyph: '湿',
    min: 20,
    max: 100,
    step: 1
  },
  {
    key: 'illuminance',
    label: '光照',
    unit: 'lx',
    glyph: '光',
    min: 0,
    max: 1000,
    step: 10
  }
];

export const SCENE_PRESETS: LabScene[] = [
  {
    id: 'scene-afternoon',
    name: '午后闷热',
    caption: '高温高湿，适合观察空调控制冲突',
    temperature: 31,
    humidity: 76,
    illuminance: 220
  },
  {
    id: 'scene-night',
    name: '夜晚回南',
    caption: '湿度偏高且光照不足，触发除湿与补光',
    temperature: 27,
    humidity: 82,
    illuminance: 35
  },
  {
    id: 'scene-morning',
    name: '清晨通风',
    caption: '温湿光均舒适，用来验证规则不误触发',
    temperature: 24,
    humidity: 50,
    illuminance: 520
  }
];

export const CONDITION_OPERATORS: CompareOperator[] = ['>=', '<=', '>', '<', '=='];
