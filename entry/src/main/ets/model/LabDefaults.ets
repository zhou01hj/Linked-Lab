import {
  DeviceState,
  EnvironmentState,
  EnvCondition,
  LAB_DB_VERSION,
  LabRule,
  LabState,
  RuleAction
} from './LabModels';

export function cloneEnvironment(environment: EnvironmentState): EnvironmentState {
  return {
    temperature: environment.temperature,
    humidity: environment.humidity,
    illuminance: environment.illuminance
  };
}

export function cloneDevices(devices: DeviceState): DeviceState {
  return {
    acPower: devices.acPower,
    acMode: devices.acMode,
    acTarget: devices.acTarget,
    lightPower: devices.lightPower,
    lightBrightness: devices.lightBrightness,
    curtainOpen: devices.curtainOpen,
    humidifierPower: devices.humidifierPower,
    humidifierLevel: devices.humidifierLevel,
    purifierPower: devices.purifierPower
  };
}

export function cloneCondition(condition: EnvCondition): EnvCondition {
  return {
    metric: condition.metric,
    operator: condition.operator,
    value: condition.value
  };
}

export function cloneAction(action: RuleAction): RuleAction {
  return {
    device: action.device,
    field: action.field,
    value: action.value
  };
}

export function cloneRule(rule: LabRule): LabRule {
  const conditions: EnvCondition[] = [];
  for (let i = 0; i < rule.conditions.length; i++) {
    conditions.push(cloneCondition(rule.conditions[i]));
  }
  const actions: RuleAction[] = [];
  for (let i = 0; i < rule.actions.length; i++) {
    actions.push(cloneAction(rule.actions[i]));
  }
  return {
    id: rule.id,
    name: rule.name,
    enabled: rule.enabled,
    priority: rule.priority,
    conditions: conditions,
    actions: actions,
    createdAt: rule.createdAt
  };
}

export function createInitialEnvironment(): EnvironmentState {
  return {
    temperature: 31,
    humidity: 76,
    illuminance: 220
  };
}

export function createInitialDevices(): DeviceState {
  return {
    acPower: 0,
    acMode: 0,
    acTarget: 26,
    lightPower: 0,
    lightBrightness: 60,
    curtainOpen: 0,
    humidifierPower: 0,
    humidifierLevel: 1,
    purifierPower: 0
  };
}

export function createSeedRules(now: number): LabRule[] {
  return [
    {
      id: 'rule-cool',
      name: '高温制冷',
      enabled: true,
      priority: 2,
      conditions: [
        { metric: 'temperature', operator: '>=', value: 28 }
      ],
      actions: [
        { device: 'ac', field: 'power', value: 1 },
        { device: 'ac', field: 'mode', value: 0 },
        { device: 'ac', field: 'target', value: 24 }
      ],
      createdAt: now - 40000
    },
    {
      id: 'rule-dehumidify',
      name: '回南天除湿',
      enabled: true,
      priority: 2,
      conditions: [
        { metric: 'humidity', operator: '>=', value: 70 }
      ],
      actions: [
        { device: 'ac', field: 'power', value: 1 },
        { device: 'ac', field: 'mode', value: 2 },
        { device: 'ac', field: 'target', value: 26 }
      ],
      createdAt: now - 30000
    },
    {
      id: 'rule-light',
      name: '暗光补光',
      enabled: true,
      priority: 3,
      conditions: [
        { metric: 'illuminance', operator: '<', value: 100 }
      ],
      actions: [
        { device: 'light', field: 'power', value: 1 },
        { device: 'light', field: 'brightness', value: 80 }
      ],
      createdAt: now - 20000
    },
    {
      id: 'rule-vent',
      name: '闷热联合通风',
      enabled: true,
      priority: 3,
      conditions: [
        { metric: 'temperature', operator: '>=', value: 26 },
        { metric: 'humidity', operator: '>=', value: 60 }
      ],
      actions: [
        { device: 'curtain', field: 'open', value: 100 },
        { device: 'purifier', field: 'power', value: 1 },
        { device: 'humidifier', field: 'power', value: 0 }
      ],
      createdAt: now - 10000
    }
  ];
}

export function createInitialState(now: number): LabState {
  return {
    version: LAB_DB_VERSION,
    rules: createSeedRules(now),
    environment: createInitialEnvironment(),
    devices: createInitialDevices(),
    logs: [],
    activeSceneId: 'scene-afternoon',
    initializedAt: now,
    lastRunAt: 0
  };
}

export function createBlankRule(now: number): LabRule {
  return {
    id: 'rule-' + now.toString() + '-' + Math.floor(Math.random() * 100000).toString(),
    name: '新联动规则',
    enabled: true,
    priority: 3,
    conditions: [
      { metric: 'temperature', operator: '>=', value: 28 }
    ],
    actions: [
      { device: 'ac', field: 'power', value: 1 }
    ],
    createdAt: now
  };
}
