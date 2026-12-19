import {
  ActionTrace,
  ConditionTrace,
  ConflictTrace,
  DEVICE_META,
  DeviceMeta,
  ExecutionLog,
  RuleTrace
} from '../model/LabModels';
import {
  actionOutcomeText,
  actionValueLabel,
  actionFieldLabel,
  describeConditionCheck,
  formatDateTime,
  deviceStateText,
  deviceMetaOf
} from '../model/Formatters';
import { Palette } from '../theme/Palette';

@Component
export struct LogCard {
  @Prop log: ExecutionLog;
  @State expanded: boolean = false;

  private matchedTraces(): RuleTrace[] {
    const result: RuleTrace[] = [];
    for (let i = 0; i < this.log.ruleTraces.length; i++) {
      if (this.log.ruleTraces[i].matched) {
        result.push(this.log.ruleTraces[i]);
      }
    }
    return result;
  }

  private orderText(): string {
    if (this.log.executionOrder.length === 0) {
      return '无规则触发';
    }
    let text: string = '';
    for (let i = 0; i < this.log.executionOrder.length; i++) {
      if (i > 0) {
        text += ' → ';
      }
      text += this.log.executionOrder[i];
    }
    return text;
  }

  private environmentText(): string {
    return this.log.environment.temperature + '°C  ·  ' + this.log.environment.humidity +
      '%  ·  ' + this.log.environment.illuminance + ' lx';
  }

  private actionText(action: ActionTrace): string {
    const target: string = action.ruleName + '：' + deviceMetaOf(action.device).name + '·' +
      actionFieldLabel(action.device, action.field) + ' = ' +
      actionValueLabel(action.device, action.field, action.value);
    if (action.outcome === 'overridden') {
      return target + '（被 ' + action.overriddenByRuleName + ' 覆盖）';
    }
    if (action.outcome === 'duplicate') {
      return target + '（与高优先级规则目标值相同）';
    }
    return target + '（' + actionOutcomeText(action.outcome) + '）';
  }

  private timeText(): string {
    return formatDateTime(this.log.timestamp);
  }

  build() {
    Column() {
      Row() {
        Column() {
          Row() {
            Text(this.log.source)
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.MINT_DARK)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .backgroundColor(Palette.MINT)
              .borderRadius(9)
            Text(this.log.sceneName)
              .fontSize(11)
              .fontColor(Palette.MUTED)
              .margin({ left: 7 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          Text(this.log.summary)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.INK)
            .margin({ top: 9 })
            .width('100%')
          Text(this.timeText())
            .fontSize(10)
            .fontColor('#94A399')
            .margin({ top: 5 })
            .width('100%')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Column() {
          if (this.log.conflicts.length > 0) {
            Text(this.log.conflicts.length.toString())
              .fontSize(19)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.WARNING)
            Text('冲突')
              .fontSize(9)
              .fontColor('#946C25')
          } else {
            Text('✓')
              .fontSize(19)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.MINT_DARK)
            Text('无冲突')
              .fontSize(9)
              .fontColor(Palette.MUTED)
          }
        }
        .width(48)
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
      .onClick(() => {
        this.expanded = !this.expanded;
      })

      Row() {
        Text(this.expanded ? '收起执行详情' : '展开执行详情')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.MINT_DARK)
        Blank()
        Text(this.expanded ? '↑' : '↓')
          .fontSize(12)
          .fontColor(Palette.MUTED)
      }
      .width('100%')
      .margin({ top: 11 })
      .padding({ top: 10 })
      .border({ width: { top: 1 }, color: Palette.BORDER })
      .onClick(() => {
        this.expanded = !this.expanded;
      })

      if (this.expanded) {
        Column() {
          Text('环境输入')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.MUTED)
            .width('100%')
          Text(this.environmentText())
            .fontSize(13)
            .fontColor(Palette.INK)
            .margin({ top: 6 })
            .width('100%')

          Text('执行顺序')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.MUTED)
            .margin({ top: 16 })
            .width('100%')
          Text(this.orderText())
            .fontSize(12)
            .fontColor(Palette.INK)
            .lineHeight(18)
            .margin({ top: 6 })
            .width('100%')

          if (this.log.conflicts.length > 0) {
            Text('冲突裁决')
              .fontSize(11)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.MUTED)
              .margin({ top: 16 })
              .width('100%')
            ForEach(this.log.conflicts, (conflict: ConflictTrace, index: number) => {
              Column() {
                Text(conflict.label + '：' + conflict.winnerRuleName + ' 胜出')
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#7A5210')
                  .width('100%')
                Text((conflict.reason === 'priority' ? '优先级 P' + conflict.winnerPriority +
                  ' 覆盖 P' + conflict.loserPriority : '同优先级按创建顺序裁决') +
                  '；' + conflict.loserRuleName + ' 的目标值 ' + conflict.loserValue.toString() +
                  ' 被覆盖')
                  .fontSize(10)
                  .fontColor('#946C25')
                  .lineHeight(16)
                  .margin({ top: 3 })
                  .width('100%')
              }
              .width('100%')
              .padding({ top: 8, bottom: 8, left: 9, right: 9 })
              .margin({ top: 6 })
              .backgroundColor(Palette.WARNING_SOFT)
              .borderRadius(11)
            }, (conflict: ConflictTrace, index: number) => conflict.key + index.toString())
          }

          Text('条件检查与动作')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.MUTED)
            .margin({ top: 16 })
            .width('100%')
          if (this.matchedTraces().length === 0) {
            Text('没有条件命中，所有设备保持原状态。')
              .fontSize(12)
              .fontColor(Palette.MUTED)
              .margin({ top: 6 })
              .width('100%')
          } else {
            ForEach(this.matchedTraces(), (trace: RuleTrace) => {
              Column() {
                Row() {
                  Text(trace.ruleName)
                    .fontSize(12)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Palette.INK)
                  Blank()
                  Text('P' + trace.priority)
                    .fontSize(10)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Palette.MINT_DARK)
                    .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                    .backgroundColor(Palette.MINT)
                    .borderRadius(8)
                }
                .width('100%')

                ForEach(trace.conditionTraces, (condition: ConditionTrace, index: number) => {
                  Text((condition.passed ? '✓ ' : '✗ ') +
                    describeConditionCheck(condition.condition, condition.actual))
                    .fontSize(10)
                    .fontColor(condition.passed ? Palette.MINT_DARK : Palette.DANGER)
                    .margin({ top: 5 })
                    .width('100%')
                }, (condition: ConditionTrace, index: number) =>
                  trace.ruleId + '-condition-' + index.toString())

                ForEach(trace.actionTraces, (action: ActionTrace, index: number) => {
                  Text((action.outcome === 'applied' ? '● ' : '○ ') + this.actionText(action))
                    .fontSize(10)
                    .fontColor(action.outcome === 'applied' ? Palette.INK :
                      (action.outcome === 'overridden' ? '#946C25' : Palette.MUTED))
                    .lineHeight(16)
                    .margin({ top: 5 })
                    .width('100%')
                }, (action: ActionTrace, index: number) =>
                  trace.ruleId + '-action-' + index.toString())
              }
              .width('100%')
              .padding(10)
              .margin({ top: 6 })
              .backgroundColor(Palette.SOFT_GREY)
              .borderRadius(12)
            }, (trace: RuleTrace) => trace.ruleId)
          }

          Text('设备快照')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.MUTED)
            .margin({ top: 16 })
            .width('100%')
          ForEach(DEVICE_META, (meta: DeviceMeta) => {
            Row() {
              Text(meta.name)
                .fontSize(11)
                .fontColor(Palette.MUTED)
                .width(58)
              Text(deviceStateText(this.log.deviceSnapshot, meta.id))
                .fontSize(11)
                .fontColor(Palette.INK)
                .layoutWeight(1)
            }
            .width('100%')
            .margin({ top: 6 })
          }, (meta: DeviceMeta) => meta.id)
        }
        .width('100%')
        .margin({ top: 10 })
        .padding(12)
        .backgroundColor('#F9FAF7')
        .borderRadius(14)
        .border({ width: 1, color: Palette.BORDER })
      }
    }
    .width('92%')
    .padding(14)
    .margin({ top: 12 })
    .backgroundColor(Palette.SURFACE)
    .borderRadius(20)
    .border({ width: 1, color: Palette.BORDER })
  }
}
