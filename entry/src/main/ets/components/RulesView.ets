import {
  ConflictTrace,
  ExecutionResult,
  LabRule,
  LabState
} from '../model/LabModels';
import {
  describeActions,
  describeConditions,
  priorityText
} from '../model/Formatters';
import { runRules, sortRulesForExecution } from '../model/RuleEngine';
import { activeSceneName } from '../service/LabStateService';
import { Palette } from '../theme/Palette';

@Component
export struct RulesView {
  @Link lab: LabState;
  onAddRule: () => void = () => {};
  onEditRule: (ruleId: string) => void = () => {};
  onToggleRule: (ruleId: string, enabled: boolean) => void = () => {};
  onDeleteRule: (ruleId: string) => void = () => {};
  onGoSimulation: () => void = () => {};

  private preview(): ExecutionResult {
    return runRules(this.lab.rules, this.lab.environment, this.lab.devices, '预判', this.sceneName(),
      Date.now());
  }

  private sceneName(): string {
    return activeSceneName(this.lab.activeSceneId);
  }

  private orderedRules(): LabRule[] {
    return sortRulesForExecution(this.lab.rules);
  }

  private topConflicts(): ConflictTrace[] {
    const all: ConflictTrace[] = this.preview().conflicts;
    if (all.length > 4) {
      return all.slice(0, 4);
    }
    return all;
  }

  private ruleInConflict(ruleId: string): boolean {
    const conflicts: ConflictTrace[] = this.preview().conflicts;
    for (let i = 0; i < conflicts.length; i++) {
      if (conflicts[i].winnerRuleId === ruleId || conflicts[i].loserRuleId === ruleId) {
        return true;
      }
    }
    return false;
  }

  private conflictReason(conflict: ConflictTrace): string {
    if (conflict.reason === 'priority') {
      return '优先级 P' + conflict.winnerPriority + ' 高于 P' + conflict.loserPriority;
    }
    return '同优先级，按创建顺序裁决';
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('规则编排')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.INK)
          Text('P1 最先裁决；同优先级按创建顺序。')
            .fontSize(12)
            .fontColor(Palette.MUTED)
            .margin({ top: 6 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('＋ 新增')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.SURFACE)
          .padding({ left: 13, right: 13, top: 9, bottom: 9 })
          .backgroundColor(Palette.FOREST)
          .borderRadius(14)
          .onClick(() => {
            this.onAddRule();
          })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 20 })
      .alignItems(VerticalAlign.Top)

      if (this.preview().conflicts.length > 0) {
        Column() {
          Row() {
            Row() {
              Text('!')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.WARNING)
            }
            .width(24)
            .height(24)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#FFE9B8')
            .borderRadius(8)
            Text('当前环境有 ' + this.preview().conflicts.length + ' 处控制冲突')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#7A5210')
              .margin({ left: 8 })
            Blank()
            Text('去演练')
              .fontSize(11)
              .fontWeight(FontWeight.Bold)
              .fontColor('#7A5210')
              .onClick(() => {
                this.onGoSimulation();
              })
          }
          .width('100%')
          Text('同一设备字段被多条规则改写时，只应用优先级最高规则的目标值，其余动作记为“被覆盖”。')
            .fontSize(11)
            .fontColor('#946C25')
            .lineHeight(18)
            .margin({ top: 9 })
            .width('100%')

          ForEach(this.topConflicts(), (conflict: ConflictTrace) => {
            Column() {
              Text(conflict.label + '：' + conflict.winnerRuleName + ' 胜出')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor('#6F4A0C')
                .width('100%')
              Text(this.conflictReason(conflict) + '，' + conflict.winnerRuleName + ' 写入 ' +
                conflict.winnerValue.toString() + '；' + conflict.loserRuleName + ' 写入 ' +
                conflict.loserValue.toString() + ' 被覆盖')
                .fontSize(10)
                .fontColor('#946C25')
                .lineHeight(16)
                .margin({ top: 4 })
                .width('100%')
            }
            .width('100%')
            .padding({ top: 9, bottom: 9 })
            .border({ width: { top: 1 }, color: '#F0D9A8' })
          }, (conflict: ConflictTrace) => conflict.key + conflict.loserRuleId)

          if (this.preview().conflicts.length > 4) {
            Text('另有 ' + (this.preview().conflicts.length - 4) + ' 处冲突在执行日志中查看')
              .fontSize(10)
              .fontColor('#946C25')
              .width('100%')
              .margin({ top: 4 })
          }
        }
        .padding(14)
        .margin({ top: 16 })
        .width('92%')
        .backgroundColor(Palette.WARNING_SOFT)
        .borderRadius(20)
        .border({ width: 1, color: '#F0D9A8' })
      }

      Row() {
        Text('全部规则')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.INK)
        Text(this.lab.rules.length.toString())
          .fontSize(11)
          .fontColor(Palette.MUTED)
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .backgroundColor(Palette.SOFT_GREY)
          .borderRadius(9)
          .margin({ left: 8 })
        Blank()
        Text('按执行顺序排列')
          .fontSize(10)
          .fontColor(Palette.MUTED)
      }
      .width('100%')
      .padding({ left: 18, right: 18 })
      .margin({ top: 20 })

      if (this.lab.rules.length === 0) {
        Column() {
          Text('还没有联动规则')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.INK)
          Text('创建一条“满足条件则执行动作”的规则，开启自动联动。')
            .fontSize(12)
            .fontColor(Palette.MUTED)
            .margin({ top: 8 })
            .lineHeight(19)
            .textAlign(TextAlign.Center)
          Text('新增第一条规则')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.SURFACE)
            .padding({ left: 15, right: 15, top: 10, bottom: 10 })
            .backgroundColor(Palette.MINT_DARK)
            .borderRadius(13)
            .margin({ top: 16 })
            .onClick(() => {
              this.onAddRule();
            })
        }
        .width('92%')
        .padding(24)
        .margin({ top: 12, bottom: 20 })
        .backgroundColor(Palette.SURFACE)
        .borderRadius(22)
        .border({ width: 1, color: Palette.BORDER })
      } else {
        ForEach(this.orderedRules(), (rule: LabRule) => {
          Column() {
            Row() {
              Column() {
                Text(priorityText(rule.priority))
                  .fontSize(11)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(rule.priority === 1 ? '#7A5210' : Palette.MINT_DARK)
                  .textAlign(TextAlign.Center)
                  .width(34)
                  .height(28)
                  .backgroundColor(rule.priority === 1 ? '#FFE9B8' : Palette.MINT)
                  .borderRadius(10)
              }
              .width(40)

              Column() {
                Text(rule.name)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Palette.INK)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
                Text(rule.enabled ? '已启用' : '已停用')
                  .fontSize(10)
                  .fontColor(rule.enabled ? Palette.MINT_DARK : Palette.MUTED)
                  .margin({ top: 2 })
                  .width('100%')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .margin({ left: 10 })

              if (this.ruleInConflict(rule.id)) {
                Text('冲突')
                  .fontSize(10)
                  .fontColor(Palette.WARNING)
                  .padding({ left: 7, right: 7, top: 3, bottom: 3 })
                  .backgroundColor(Palette.WARNING_SOFT)
                  .borderRadius(9)
                  .margin({ right: 8 })
              }
              Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
                .selectedColor(Palette.MINT_DARK)
                .onChange((isOn: boolean) => {
                  this.onToggleRule(rule.id, isOn);
                })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Column() {
              Text('当 ' + describeConditions(rule.conditions))
                .fontSize(12)
                .fontColor(Palette.INK)
                .lineHeight(19)
                .width('100%')
              Text('则 ' + describeActions(rule.actions))
                .fontSize(12)
                .fontColor(Palette.MUTED)
                .lineHeight(19)
                .margin({ top: 5 })
                .width('100%')
            }
            .width('100%')
            .padding({ left: 10, right: 10, top: 10, bottom: 10 })
            .margin({ top: 11 })
            .backgroundColor(rule.enabled ? Palette.SOFT_GREY : '#F6F7F5')
            .borderRadius(14)

            Row() {
              Text('条件 ' + rule.conditions.length + ' 项 · 动作 ' + rule.actions.length + ' 项')
                .fontSize(10)
                .fontColor(Palette.MUTED)
              Blank()
              Text('编辑')
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.MINT_DARK)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(Palette.MINT)
                .borderRadius(10)
                .onClick(() => {
                  this.onEditRule(rule.id);
                })
              Text('删除')
                .fontSize(11)
                .fontColor(Palette.DANGER)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(Palette.DANGER_SOFT)
                .borderRadius(10)
                .margin({ left: 8 })
                .onClick(() => {
                  this.onDeleteRule(rule.id);
                })
            }
            .width('100%')
            .margin({ top: 11 })
            .alignItems(VerticalAlign.Center)
          }
          .width('92%')
          .padding(14)
          .margin({ top: 12 })
          .backgroundColor(Palette.SURFACE)
          .borderRadius(20)
          .border({
            width: this.ruleInConflict(rule.id) ? 1.5 : 1,
            color: this.ruleInConflict(rule.id) ? '#EDC983' : Palette.BORDER
          })
          .opacity(rule.enabled ? 1 : 0.82)
        }, (rule: LabRule) => rule.id + '|' + rule.enabled + '|' + rule.priority.toString() + '|' +
          rule.name + '|' + describeConditions(rule.conditions) + '|' + describeActions(rule.actions) +
          '|' + this.ruleInConflict(rule.id))
      }

      Text('同一字段被多条规则写入时，高优先级规则（数字更小）获胜。')
        .fontSize(10)
        .fontColor('#94A399')
        .lineHeight(16)
        .margin({ top: 14, bottom: 22 })
        .width('100%')
        .padding({ left: 18, right: 18 })
    }
    .width('100%')
  }
}
