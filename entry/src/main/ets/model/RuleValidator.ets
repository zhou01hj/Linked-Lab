import {
  ActionField,
  CompareOperator,
  DeviceId,
  EnvCondition,
  LabRule,
  MetricKey,
  RuleAction
} from './LabModels';
import { actionKey } from './Formatters';

export interface ValidationResult {
  valid: boolean;
  message: string;
}

export function ok(): ValidationResult {
  return { valid: true, message: '' };
}

export function fail(message: string): ValidationResult {
  return { valid: false, message: message };
}

export function isMetricKey(value: string): boolean {
  return value === 'temperature' || value === 'humidity' || value === 'illuminance';
}

export function isOperator(value: string): boolean {
  return value === '>=' || value === '<=' || value === '>' || value === '<' || value === '==';
}

export function isDeviceId(value: string): boolean {
  return value === 'ac' || value === 'light' || value === 'curtain' ||
    value === 'humidifier' || value === 'purifier';
}

export function isInteger(value: number): boolean {
  return !isNaN(value) && Math.floor(value) === value;
}

export function conditionValueInRange(metric: MetricKey, value: number): boolean {
  if (!isInteger(value)) {
    return false;
  }
  if (metric === 'temperature') {
    return value >= 16 && value <= 40;
  }
  if (metric === 'humidity') {
    return value >= 20 && value <= 100;
  }
  return value >= 0 && value <= 1000;
}

export function fieldsForDevice(device: DeviceId): ActionField[] {
  if (device === 'ac') {
    return ['power', 'mode', 'target'];
  }
  if (device === 'light') {
    return ['power', 'brightness'];
  }
  if (device === 'curtain') {
    return ['open'];
  }
  if (device === 'humidifier') {
    return ['power', 'level'];
  }
  return ['power'];
}

export function fieldAllowed(device: DeviceId, field: ActionField): boolean {
  const fields: ActionField[] = fieldsForDevice(device);
  for (let i = 0; i < fields.length; i++) {
    if (fields[i] === field) {
      return true;
    }
  }
  return false;
}

export function actionValueAllowed(device: DeviceId, field: ActionField, value: number): boolean {
  if (!isInteger(value)) {
    return false;
  }
  if (field === 'power') {
    return value === 0 || value === 1;
  }
  if (field === 'mode' && device === 'ac') {
    return value >= 0 && value <= 3;
  }
  if (field === 'target' && device === 'ac') {
    return value >= 16 && value <= 30;
  }
  if (field === 'brightness' && device === 'light') {
    return value >= 0 && value <= 100;
  }
  if (field === 'open' && device === 'curtain') {
    return value >= 0 && value <= 100;
  }
  if (field === 'level' && device === 'humidifier') {
    return value >= 1 && value <= 3;
  }
  return false;
}

export function defaultActionValue(device: DeviceId, field: ActionField): number {
  if (field === 'power') {
    return 1;
  }
  if (field === 'mode') {
    return 0;
  }
  if (field === 'target') {
    return 24;
  }
  if (field === 'brightness') {
    return 80;
  }
  if (field === 'open') {
    return 100;
  }
  if (field === 'level') {
    return 2;
  }
  return device === 'ac' ? 1 : 0;
}

export function validateCondition(condition: EnvCondition, index: number): ValidationResult {
  if (!isMetricKey(condition.metric)) {
    return fail('第 ' + (index + 1) + ' 个条件的监测项无效');
  }
  if (!isOperator(condition.operator)) {
    return fail('第 ' + (index + 1) + ' 个条件的比较符无效');
  }
  if (!conditionValueInRange(condition.metric, condition.value)) {
    return fail('第 ' + (index + 1) + ' 个条件的阈值超出允许范围或不是整数');
  }
  return ok();
}

export function validateAction(action: RuleAction, index: number): ValidationResult {
  if (!isDeviceId(action.device)) {
    return fail('第 ' + (index + 1) + ' 个动作的设备不存在');
  }
  if (!fieldAllowed(action.device, action.field)) {
    return fail('第 ' + (index + 1) + ' 个动作的控制字段与设备不匹配');
  }
  if (!actionValueAllowed(action.device, action.field, action.value)) {
    return fail('第 ' + (index + 1) + ' 个动作的目标值超出范围或不是整数');
  }
  return ok();
}

export function validateRule(rule: LabRule): ValidationResult {
  const name: string = rule.name.trim();
  if (name.length === 0) {
    return fail('请填写规则名称');
  }
  if (name.length > 24) {
    return fail('规则名称不能超过 24 个字符');
  }
  if (!isInteger(rule.priority) || rule.priority < 1 || rule.priority > 5) {
    return fail('优先级必须是 1 到 5 之间的整数，数字越小优先级越高');
  }
  if (rule.conditions.length < 1 || rule.conditions.length > 2) {
    return fail('每条规则需要 1 到 2 个条件');
  }
  if (rule.actions.length < 1 || rule.actions.length > 4) {
    return fail('每条规则需要 1 到 4 个动作');
  }
  const usedMetrics: string[] = [];
  for (let i = 0; i < rule.conditions.length; i++) {
    const condition: EnvCondition = rule.conditions[i];
    const result: ValidationResult = validateCondition(condition, i);
    if (!result.valid) {
      return result;
    }
    if (usedMetrics.indexOf(condition.metric) >= 0) {
      return fail('同一规则中不要重复选择同一个监测项');
    }
    usedMetrics.push(condition.metric);
  }
  const usedActions: string[] = [];
  for (let i = 0; i < rule.actions.length; i++) {
    const action: RuleAction = rule.actions[i];
    const result: ValidationResult = validateAction(action, i);
    if (!result.valid) {
      return result;
    }
    const key: string = actionKey(action.device, action.field);
    if (usedActions.indexOf(key) >= 0) {
      return fail('同一条规则不能重复控制同一个设备的同一字段');
    }
    usedActions.push(key);
  }
  return ok();
}

export function validateNameAndPriority(name: string, priority: number): ValidationResult {
  const trimmed: string = name.trim();
  if (trimmed.length === 0) {
    return fail('请填写规则名称');
  }
  if (trimmed.length > 24) {
    return fail('规则名称不能超过 24 个字符');
  }
  if (!isInteger(priority) || priority < 1 || priority > 5) {
    return fail('优先级必须是 1 到 5 之间的整数');
  }
  return ok();
}

export function validOperator(value: string): CompareOperator {
  if (value === '<=') {
    return '<=';
  }
  if (value === '>') {
    return '>';
  }
  if (value === '<') {
    return '<';
  }
  if (value === '==') {
    return '==';
  }
  return '>=';
}
