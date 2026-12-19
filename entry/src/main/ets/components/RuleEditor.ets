import {
  ActionField,
  CompareOperator,
  DeviceId,
  DEVICE_META,
  EnvCondition,
  LabRule,
  MetricKey,
  RuleAction
} from '../model/LabModels';
import { cloneRule } from '../model/LabDefaults';
import {
  actionFieldLabel,
  actionValueRangeText,
  metricLabel,
  operatorLabel
} from '../model/Formatters';
import {
  defaultActionValue,
  fieldsForDevice,
  validateRule
} from '../model/RuleValidator';
import { Palette } from '../theme/Palette';

@Component
export struct RuleEditor {
  @Prop initialRule: LabRule;
  @Prop isNew: boolean = false;
  onSave: (rule: LabRule) => boolean = () => false;
  onCancel: () => void = () => {};

  @State name: string = '';
  @State priority: number = 3;
  @State ruleEnabled: boolean = true;
  @State conditions: EnvCondition[] = [];
  @State conditionDrafts: string[] = [];
  @State actions: RuleAction[] = [];
  @State actionDrafts: string[] = [];
  @State errorMessage: string = '';

  aboutToAppear(): void {
    const copy: LabRule = cloneRule(this.initialRule);
    this.name = copy.name;
    this.priority = copy.priority;
    this.ruleEnabled = copy.enabled;
    this.conditions = [];
    this.conditionDrafts = [];
    for (let i = 0; i < copy.conditions.length; i++) {
      this.conditions.push(copy.conditions[i]);
      this.conditionDrafts.push(copy.conditions[i].value.toString());
    }
    this.actions = [];
    this.actionDrafts = [];
    for (let i = 0; i < copy.actions.length; i++) {
      this.actions.push(copy.actions[i]);
      this.actionDrafts.push(copy.actions[i].value.toString());
    }
  }

  private metricIndex(metric: MetricKey): number {
    if (metric === 'humidity') {
      return 1;
    }
    if (metric === 'illuminance') {
      return 2;
    }
    return 0;
  }

  private metricAtIndex(index: number): MetricKey {
    if (index === 1) {
      return 'humidity';
    }
    if (index === 2) {
      return 'illuminance';
    }
    return 'temperature';
  }

  private operatorIndex(operator: CompareOperator): number {
    if (operator === '<=') {
      return 1;
    }
    if (operator === '>') {
      return 2;
    }
    if (operator === '<') {
      return 3;
    }
    if (operator === '==') {
      return 4;
    }
    return 0;
  }

  private operatorAtIndex(index: number): CompareOperator {
    if (index === 1) {
      return '<=';
    }
    if (index === 2) {
      return '>';
    }
    if (index === 3) {
      return '<';
    }
    if (index === 4) {
      return '==';
    }
    return '>=';
  }

  private defaultConditionValue(metric: MetricKey): number {
    if (metric === 'temperature') {
      return 28;
    }
    if (metric === 'humidity') {
      return 70;
    }
    return 100;
  }

  private updateConditionMetric(index: number, metric: MetricKey): void {
    const next: EnvCondition[] = this.conditions.slice();
    const value: number = this.defaultConditionValue(metric);
    next[index] = { metric: metric, operator: next[index].operator, value: value };
    const drafts: string[] = this.conditionDrafts.slice();
    drafts[index] = value.toString();
    this.conditions = next;
    this.conditionDrafts = drafts;
  }

  private updateConditionOperator(index: number, operator: CompareOperator): void {
    const next: EnvCondition[] = this.conditions.slice();
    next[index] = {
      metric: next[index].metric,
      operator: operator,
      value: next[index].value
    };
    this.conditions = next;
  }

  private updateConditionDraft(index: number, text: string): void {
    const drafts: string[] = this.conditionDrafts.slice();
    drafts[index] = text;
    this.conditionDrafts = drafts;
  }

  private addCondition(): void {
    if (this.conditions.length >= 2) {
      return;
    }
    const used: string[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      used.push(this.conditions[i].metric);
    }
    let metric: MetricKey = 'temperature';
    const candidates: MetricKey[] = ['temperature', 'humidity', 'illuminance'];
    for (let i = 0; i < candidates.length; i++) {
      if (used.indexOf(candidates[i]) < 0) {
        metric = candidates[i];
        break;
      }
    }
    const value: number = this.defaultConditionValue(metric);
    const next: EnvCondition[] = this.conditions.slice();
    next.push({ metric: metric, operator: '>=', value: value });
    const drafts: string[] = this.conditionDrafts.slice();
    drafts.push(value.toString());
    this.conditions = next;
    this.conditionDrafts = drafts;
  }

  private removeCondition(index: number): void {
    if (this.conditions.length <= 1) {
      return;
    }
    const next: EnvCondition[] = this.conditions.slice();
    next.splice(index, 1);
    const drafts: string[] = this.conditionDrafts.slice();
    drafts.splice(index, 1);
    this.conditions = next;
    this.conditionDrafts = drafts;
  }

  private deviceIndex(device: DeviceId): number {
    for (let i = 0; i < DEVICE_META.length; i++) {
      if (DEVICE_META[i].id === device) {
        return i;
      }
    }
    return 0;
  }

  private fieldIndex(device: DeviceId, field: ActionField): number {
    const fields: ActionField[] = fieldsForDevice(device);
    for (let i = 0; i < fields.length; i++) {
      if (fields[i] === field) {
        return i;
      }
    }
    return 0;
  }

  private deviceOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let i = 0; i < DEVICE_META.length; i++) {
      options.push({ value: DEVICE_META[i].name });
    }
    return options;
  }

  private fieldOptions(device: DeviceId): SelectOption[] {
    const fields: ActionField[] = fieldsForDevice(device);
    const options: SelectOption[] = [];
    for (let i = 0; i < fields.length; i++) {
      options.push({ value: actionFieldLabel(device, fields[i]) });
    }
    return options;
  }

  private updateActionDevice(index: number, device: DeviceId): void {
    const firstField: ActionField = fieldsForDevice(device)[0];
    const value: number = defaultActionValue(device, firstField);
    const next: RuleAction[] = this.actions.slice();
    next[index] = { device: device, field: firstField, value: value };
    const drafts: string[] = this.actionDrafts.slice();
    drafts[index] = value.toString();
    this.actions = next;
    this.actionDrafts = drafts;
  }

  private updateActionField(index: number, field: ActionField): void {
    const next: RuleAction[] = this.actions.slice();
    const value: number = defaultActionValue(next[index].device, field);
    next[index] = { device: next[index].device, field: field, value: value };
    const drafts: string[] = this.actionDrafts.slice();
    drafts[index] = value.toString();
    this.actions = next;
    this.actionDrafts = drafts;
  }

  private updateActionDraft(index: number, text: string): void {
    const drafts: string[] = this.actionDrafts.slice();
    drafts[index] = text;
    this.actionDrafts = drafts;
  }

  private addAction(): void {
    if (this.actions.length >= 4) {
      return;
    }
    const next: RuleAction[] = this.actions.slice();
    next.push({ device: 'ac', field: 'power', value: 1 });
    const drafts: string[] = this.actionDrafts.slice();
    drafts.push('1');
    this.actions = next;
    this.actionDrafts = drafts;
  }

  private removeAction(index: number): void {
    if (this.actions.length <= 1) {
      return;
    }
    const next: RuleAction[] = this.actions.slice();
    next.splice(index, 1);
    const drafts: string[] = this.actionDrafts.slice();
    drafts.splice(index, 1);
    this.actions = next;
    this.actionDrafts = drafts;
  }

  private parseDraft(text: string): number {
    if (text.trim().length === 0) {
      return NaN;
    }
    return Number(text);
  }

  private save(): void {
    const finalConditions: EnvCondition[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      finalConditions.push({
        metric: this.conditions[i].metric,
        operator: this.conditions[i].operator,
        value: this.parseDraft(this.conditionDrafts[i])
      });
    }
    const finalActions: RuleAction[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      finalActions.push({
        device: this.actions[i].device,
        field: this.actions[i].field,
        value: this.parseDraft(this.actionDrafts[i])
      });
    }
    const rule: LabRule = {
      id: this.initialRule.id,
      name: this.name.trim(),
      enabled: this.ruleEnabled,
      priority: this.priority,
      conditions: finalConditions,
      actions: finalActions,
      createdAt: this.initialRule.createdAt
    };
    const result = validateRule(rule);
    if (!result.valid) {
      this.errorMessage = result.message;
      return;
    }
    if (!this.onSave(rule)) {
      this.errorMessage = '规则名称已存在，请修改后重试';
      return;
    }
    this.errorMessage = '';
  }

  @Builder
  private conditionEditor(condition: EnvCondition, index: number) {
    Column() {
      Row() {
        Select([
          { value: '温度' },
          { value: '湿度' },
          { value: '光照' }
        ])
          .selected(this.metricIndex(condition.metric))
          .value(metricLabel(condition.metric))
          .font({ size: 12 })
          .fontColor(Palette.INK)
          .backgroundColor(Palette.SURFACE)
          .borderRadius(10)
          .onSelect((selected: number, value: string) => {
            this.updateConditionMetric(index, this.metricAtIndex(selected));
          })
          .layoutWeight(1)
        Select([
          { value: '≥' },
          { value: '≤' },
          { value: '>' },
          { value: '<' },
          { value: '=' }
        ])
          .selected(this.operatorIndex(condition.operator))
          .value(operatorLabel(condition.operator))
          .font({ size: 12 })
          .fontColor(Palette.INK)
          .backgroundColor(Palette.SURFACE)
          .borderRadius(10)
          .onSelect((selected: number, value: string) => {
            this.updateConditionOperator(index, this.operatorAtIndex(selected));
          })
          .width(52)
          .margin({ left: 6 })
        TextInput({ text: this.conditionDrafts[index], placeholder: '阈值' })
          .type(InputType.Number)
          .fontSize(12)
          .fontColor(Palette.INK)
          .placeholderColor('#A4B0A8')
          .backgroundColor(Palette.SURFACE)
          .borderRadius(10)
          .height(36)
          .padding({ left: 8, right: 8 })
          .layoutWeight(1)
          .margin({ left: 6 })
          .onChange((value: string) => {
            this.updateConditionDraft(index, value);
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      if (this.conditions.length > 1) {
        Text('移除这个条件')
          .fontSize(10)
          .fontColor(Palette.DANGER)
          .margin({ top: 6, left: 2 })
          .onClick(() => {
            this.removeCondition(index);
          })
      }
    }
    .width('100%')
    .padding(10)
    .margin({ top: 8 })
    .backgroundColor(Palette.SOFT_GREY)
    .borderRadius(13)
  }

  @Builder
  private actionEditor(action: RuleAction, index: number) {
    Column() {
      Row() {
        Select(this.deviceOptions())
          .selected(this.deviceIndex(action.device))
          .value(DEVICE_META[this.deviceIndex(action.device)].name)
          .font({ size: 12 })
          .fontColor(Palette.INK)
          .backgroundColor(Palette.SURFACE)
          .borderRadius(10)
          .onSelect((selected: number, value: string) => {
            this.updateActionDevice(index, DEVICE_META[selected].id);
          })
          .layoutWeight(1)
        Select(this.fieldOptions(action.device))
          .selected(this.fieldIndex(action.device, action.field))
          .value(actionFieldLabel(action.device, action.field))
          .font({ size: 12 })
          .fontColor(Palette.INK)
          .backgroundColor(Palette.SURFACE)
          .borderRadius(10)
          .onSelect((selected: number, value: string) => {
            const fields: ActionField[] = fieldsForDevice(action.device);
            if (selected >= 0 && selected < fields.length) {
              this.updateActionField(index, fields[selected]);
            }
          })
          .layoutWeight(1)
          .margin({ left: 6 })
        TextInput({ text: this.actionDrafts[index], placeholder: '目标值' })
          .type(InputType.Number)
          .fontSize(12)
          .fontColor(Palette.INK)
          .placeholderColor('#A4B0A8')
          .backgroundColor(Palette.SURFACE)
          .borderRadius(10)
          .height(36)
          .padding({ left: 8, right: 8 })
          .width(80)
          .margin({ left: 6 })
          .onChange((value: string) => {
            this.updateActionDraft(index, value);
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      Row() {
        Text(actionValueRangeText(action.device, action.field))
          .fontSize(9)
          .fontColor(Palette.MUTED)
          .layoutWeight(1)
        if (this.actions.length > 1) {
          Text('移除')
            .fontSize(10)
            .fontColor(Palette.DANGER)
            .onClick(() => {
              this.removeAction(index);
            })
        }
      }
      .width('100%')
      .margin({ top: 6 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(10)
    .margin({ top: 8 })
    .backgroundColor(Palette.SOFT_GREY)
    .borderRadius(13)
  }

  build() {
    Column() {
      Row() {
        Text('取消')
          .fontSize(13)
          .fontColor(Palette.MUTED)
          .padding({ left: 4, right: 4, top: 8, bottom: 8 })
          .onClick(() => {
            this.onCancel();
          })
        Blank()
        Text(this.isNew ? '新增联动规则' : '编辑联动规则')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.INK)
        Blank()
        Text('保存')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.SURFACE)
          .padding({ left: 14, right: 14, top: 8, bottom: 8 })
          .backgroundColor(Palette.FOREST)
          .borderRadius(12)
          .onClick(() => {
            this.save();
          })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 14, bottom: 10 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor(Palette.BACKGROUND)

      Scroll() {
        Column() {
          if (this.errorMessage.length > 0) {
            Row() {
              Text('!')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.DANGER)
              Text(this.errorMessage)
                .fontSize(12)
                .fontColor(Palette.DANGER)
                .margin({ left: 7 })
                .layoutWeight(1)
            }
            .width('100%')
            .padding(11)
            .backgroundColor(Palette.DANGER_SOFT)
            .borderRadius(14)
            .margin({ bottom: 12 })
            .alignItems(VerticalAlign.Center)
          }

          Text('规则名称')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.MUTED)
            .width('100%')
          TextInput({ text: this.name, placeholder: '例如：高温制冷' })
            .fontSize(14)
            .fontColor(Palette.INK)
            .backgroundColor(Palette.SURFACE)
            .borderRadius(14)
            .height(44)
            .margin({ top: 7 })
            .padding({ left: 12, right: 12 })
            .onChange((value: string) => {
              this.name = value;
            })

          Row() {
            Column() {
              Text('优先级')
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.MUTED)
                .width('100%')
              Text('P1 最高，数字越小越先裁决')
                .fontSize(9)
                .fontColor('#94A399')
                .margin({ top: 3 })
                .width('100%')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Select([
              { value: 'P1 · 最高' },
              { value: 'P2' },
              { value: 'P3' },
              { value: 'P4' },
              { value: 'P5 · 最低' }
            ])
              .selected(this.priority - 1)
              .value('P' + this.priority.toString())
              .font({ size: 12 })
              .fontColor(Palette.INK)
              .backgroundColor(Palette.SURFACE)
              .borderRadius(12)
              .onSelect((selected: number, value: string) => {
                this.priority = selected + 1;
              })
          }
          .width('100%')
          .margin({ top: 16 })
          .alignItems(VerticalAlign.Center)

          Row() {
            Column() {
              Text('启用规则')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.INK)
                .width('100%')
              Text('停用后保留配置但不参与执行')
                .fontSize(10)
                .fontColor(Palette.MUTED)
                .margin({ top: 3 })
                .width('100%')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Toggle({ type: ToggleType.Switch, isOn: this.ruleEnabled })
              .selectedColor(Palette.MINT_DARK)
              .onChange((isOn: boolean) => {
                this.ruleEnabled = isOn;
              })
          }
          .width('100%')
          .margin({ top: 16 })
          .alignItems(VerticalAlign.Center)

          Row() {
            Text('触发条件')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.INK)
            Text('全部满足才触发，最多 2 项')
              .fontSize(10)
              .fontColor(Palette.MUTED)
              .margin({ left: 8 })
            Blank()
            if (this.conditions.length < 2) {
              Text('＋ 添加')
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.MINT_DARK)
                .onClick(() => {
                  this.addCondition();
                })
            }
          }
          .width('100%')
          .margin({ top: 22 })
          .alignItems(VerticalAlign.Center)

          ForEach(this.conditions, (condition: EnvCondition, index: number) => {
            this.conditionEditor(condition, index)
          }, (condition: EnvCondition, index: number) =>
            'cond-' + index.toString() + '-' + condition.metric + '-' + condition.operator)

          Row() {
            Text('执行动作')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.INK)
            Text('最多 4 项')
              .fontSize(10)
              .fontColor(Palette.MUTED)
              .margin({ left: 8 })
            Blank()
            if (this.actions.length < 4) {
              Text('＋ 添加')
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.MINT_DARK)
                .onClick(() => {
                  this.addAction();
                })
            }
          }
          .width('100%')
          .margin({ top: 22 })
          .alignItems(VerticalAlign.Center)

          ForEach(this.actions, (action: RuleAction, index: number) => {
            this.actionEditor(action, index)
          }, (action: RuleAction, index: number) =>
            'act-' + index.toString() + '-' + action.device + '-' + action.field)

          Text('提示：同一设备字段被多条规则写入时，高优先级规则获胜，低优先级动作会记录为“被覆盖”。')
            .fontSize(10)
            .fontColor('#94A399')
            .lineHeight(16)
            .margin({ top: 16, bottom: 24 })
            .width('100%')
        }
        .width('100%')
        .padding({ left: 18, right: 18, top: 4 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Palette.BACKGROUND)
  }
}
