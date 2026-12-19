import {
  AC_MODE_NAMES,
  ActionField,
  CompareOperator,
  DeviceId,
  DeviceMeta,
  DeviceState,
  EnvironmentState,
  EnvCondition,
  LabRule,
  MetricKey,
  MetricMeta,
  RuleAction,
  DEVICE_META,
  METRIC_META
} from './LabModels';

export function metricMetaOf(metric: MetricKey): MetricMeta {
  for (let i = 0; i < METRIC_META.length; i++) {
    if (METRIC_META[i].key === metric) {
      return METRIC_META[i];
    }
  }
  return METRIC_META[0];
}

export function deviceMetaOf(device: DeviceId): DeviceMeta {
  for (let i = 0; i < DEVICE_META.length; i++) {
    if (DEVICE_META[i].id === device) {
      return DEVICE_META[i];
    }
  }
  return DEVICE_META[0];
}

export function metricValueOf(environment: EnvironmentState, metric: MetricKey): number {
  if (metric === 'temperature') {
    return environment.temperature;
  }
  if (metric === 'humidity') {
    return environment.humidity;
  }
  return environment.illuminance;
}

export function metricLabel(metric: MetricKey): string {
  return metricMetaOf(metric).label;
}

export function operatorLabel(operator: CompareOperator): string {
  if (operator === '>=') {
    return '≥';
  }
  if (operator === '<=') {
    return '≤';
  }
  return operator;
}

export function describeCondition(condition: EnvCondition): string {
  const meta: MetricMeta = metricMetaOf(condition.metric);
  return meta.label + ' ' + operatorLabel(condition.operator) + ' ' + condition.value + meta.unit;
}

export function describeConditions(conditions: EnvCondition[]): string {
  let text: string = '';
  for (let i = 0; i < conditions.length; i++) {
    if (i > 0) {
      text += ' 且 ';
    }
    text += describeCondition(conditions[i]);
  }
  return text;
}

export function actionFieldLabel(device: DeviceId, field: ActionField): string {
  if (field === 'power') {
    return '电源';
  }
  if (field === 'mode' && device === 'ac') {
    return '模式';
  }
  if (field === 'target' && device === 'ac') {
    return '目标温度';
  }
  if (field === 'brightness' && device === 'light') {
    return '亮度';
  }
  if (field === 'open' && device === 'curtain') {
    return '开合度';
  }
  if (field === 'level' && device === 'humidifier') {
    return '雾量档位';
  }
  return field;
}

export function actionValueLabel(device: DeviceId, field: ActionField, value: number): string {
  if (field === 'power') {
    return value === 1 ? '开启' : '关闭';
  }
  if (field === 'mode' && device === 'ac') {
    if (value >= 0 && value < AC_MODE_NAMES.length) {
      return AC_MODE_NAMES[value];
    }
    return value.toString();
  }
  if (field === 'target' && device === 'ac') {
    return value + '°C';
  }
  if (field === 'brightness' && device === 'light') {
    return value + '%';
  }
  if (field === 'open' && device === 'curtain') {
    return value + '%';
  }
  if (field === 'level' && device === 'humidifier') {
    return value + ' 档';
  }
  return value.toString();
}

export function describeAction(action: RuleAction): string {
  return deviceMetaOf(action.device).name + '·' + actionFieldLabel(action.device, action.field) +
    ' → ' + actionValueLabel(action.device, action.field, action.value);
}

export function describeActions(actions: RuleAction[]): string {
  let text: string = '';
  for (let i = 0; i < actions.length; i++) {
    if (i > 0) {
      text += '；';
    }
    text += describeAction(actions[i]);
  }
  return text;
}

export function actionKey(device: DeviceId, field: ActionField): string {
  return device + '.' + field;
}

export function conflictFieldLabel(device: DeviceId, field: ActionField): string {
  return deviceMetaOf(device).name + '的' + actionFieldLabel(device, field);
}

export function describeRuleBrief(rule: LabRule): string {
  return describeConditions(rule.conditions) + '，则 ' + describeActions(rule.actions);
}

export function isDeviceOn(devices: DeviceState, device: DeviceId): boolean {
  if (device === 'ac') {
    return devices.acPower === 1;
  }
  if (device === 'light') {
    return devices.lightPower === 1;
  }
  if (device === 'curtain') {
    return devices.curtainOpen > 0;
  }
  if (device === 'humidifier') {
    return devices.humidifierPower === 1;
  }
  return devices.purifierPower === 1;
}

export function deviceStateText(devices: DeviceState, device: DeviceId): string {
  if (device === 'ac') {
    if (devices.acPower !== 1) {
      return '已关闭';
    }
    let modeText: string = AC_MODE_NAMES[0];
    if (devices.acMode >= 0 && devices.acMode < AC_MODE_NAMES.length) {
      modeText = AC_MODE_NAMES[devices.acMode];
    }
    return modeText + ' · ' + devices.acTarget + '°C';
  }
  if (device === 'light') {
    if (devices.lightPower !== 1) {
      return '已关闭';
    }
    return '亮度 ' + devices.lightBrightness + '%';
  }
  if (device === 'curtain') {
    return '开合 ' + devices.curtainOpen + '%';
  }
  if (device === 'humidifier') {
    if (devices.humidifierPower !== 1) {
      return '已关闭';
    }
    return '雾量 ' + devices.humidifierLevel + ' 档';
  }
  return devices.purifierPower === 1 ? '空气循环中' : '待机';
}

export function pad2(value: number): string {
  if (value < 10) {
    return '0' + value.toString();
  }
  return value.toString();
}

export function formatClock(timestamp: number): string {
  const date: Date = new Date(timestamp);
  return pad2(date.getHours()) + ':' + pad2(date.getMinutes()) + ':' + pad2(date.getSeconds());
}

export function formatDateTime(timestamp: number): string {
  const date: Date = new Date(timestamp);
  return pad2(date.getMonth() + 1) + '-' + pad2(date.getDate()) + ' ' +
    pad2(date.getHours()) + ':' + pad2(date.getMinutes()) + ':' + pad2(date.getSeconds());
}

export function priorityText(priority: number): string {
  return 'P' + priority.toString();
}

export function targetRange(metric: MetricKey): string {
  const meta: MetricMeta = metricMetaOf(metric);
  return meta.min + ' ~ ' + meta.max + meta.unit;
}

export function actionValueRangeText(device: DeviceId, field: ActionField): string {
  if (field === 'power') {
    return '0 关闭 / 1 开启';
  }
  if (field === 'mode' && device === 'ac') {
    return '0 制冷 / 1 制热 / 2 除湿 / 3 送风';
  }
  if (field === 'target' && device === 'ac') {
    return '16 ~ 30°C';
  }
  if (field === 'brightness' || field === 'open') {
    return '0 ~ 100%';
  }
  if (field === 'level') {
    return '1 ~ 3 档';
  }
  return '';
}

export function describeConditionCheck(condition: EnvCondition, actual: number): string {
  const meta: MetricMeta = metricMetaOf(condition.metric);
  return describeCondition(condition) + '（当前 ' + actual + meta.unit + '）';
}

export function actionOutcomeText(outcome: string): string {
  if (outcome === 'applied') {
    return '已执行';
  }
  if (outcome === 'overridden') {
    return '被覆盖';
  }
  return '结果相同';
}
