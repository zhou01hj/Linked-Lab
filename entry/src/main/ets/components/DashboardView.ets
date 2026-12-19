import { DEVICE_META, DeviceMeta, ExecutionResult, LabState } from '../model/LabModels';
import { formatClock, formatDateTime } from '../model/Formatters';
import { runRules } from '../model/RuleEngine';
import { activeSceneName, enableCount } from '../service/LabStateService';
import { Palette } from '../theme/Palette';
import { DeviceCard } from './DeviceCard';

@Component
export struct DashboardView {
  @Link lab: LabState;
  onGoRules: () => void = () => {};
  onGoSimulation: () => void = () => {};
  onGoLogs: () => void = () => {};

  private previewResult(): ExecutionResult {
    return runRules(this.lab.rules, this.lab.environment, this.lab.devices, '预览', '预览', Date.now());
  }

  private conflictCount(): number {
    return this.previewResult().conflicts.length;
  }

  private matchedCount(): number {
    return this.previewResult().matchedRuleIds.length;
  }

  private firstConflictText(): string {
    const conflicts: number = this.conflictCount();
    if (conflicts === 0) {
      return '';
    }
    const preview: ExecutionResult = this.previewResult();
    return preview.conflicts[0].label + '：' + preview.conflicts[0].winnerRuleName + ' 胜出';
  }

  private lastOrderText(): string {
    if (this.lab.logs.length === 0) {
      return '';
    }
    const order: string[] = this.lab.logs[0].executionOrder;
    if (order.length === 0) {
      return '没有规则被触发';
    }
    let text: string = '';
    for (let i = 0; i < order.length; i++) {
      if (i > 0) {
        text += ' → ';
      }
      text += order[i];
    }
    return text;
  }

  private sceneTitle(): string {
    const name: string = activeSceneName(this.lab.activeSceneId);
    if (this.lab.activeSceneId.length === 0) {
      return '手动调整环境';
    }
    return '场景 · ' + name;
  }

  @Builder
  private StatCell(label: string, value: string) {
    Column() {
      Text(value)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(Palette.LIME)
      Text(label)
        .fontSize(11)
        .fontColor('#B8D2C4')
        .margin({ top: 2 })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  @Builder
  private EnvCell(glyph: string, label: string, value: number, unit: string, tint: string) {
    Column() {
      Row() {
        Text(glyph)
          .fontSize(11)
          .fontColor(Palette.INK)
          .width(22)
          .height(22)
          .textAlign(TextAlign.Center)
          .backgroundColor(tint)
          .borderRadius(8)
        Blank()
        Text(unit)
          .fontSize(10)
          .fontColor(Palette.MUTED)
      }
      .width('100%')
      Text(value.toString())
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(Palette.INK)
        .margin({ top: 8 })
        .width('100%')
      Text(label)
        .fontSize(11)
        .fontColor(Palette.MUTED)
        .margin({ top: 1 })
        .width('100%')
    }
    .layoutWeight(1)
    .padding(11)
    .backgroundColor(Palette.SOFT_GREY)
    .borderRadius(17)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Column() {
        Row() {
          Text('LINKED LAB  /  SMART DORM')
            .fontSize(10)
            .letterSpacing(1.1)
            .fontColor('#B8D2C4')
          Blank()
          Row() {
            Row()
              .width(6)
              .height(6)
              .borderRadius(3)
              .backgroundColor(Palette.LIME)
            Text('本地 RDB')
              .fontSize(10)
              .fontColor('#D8E9DF')
              .margin({ left: 5 })
          }
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .backgroundColor('#22FFFFFF')
          .borderRadius(11)
        }
        .width('100%')

        Text('联动实验室')
          .fontSize(32)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.SURFACE)
          .margin({ top: 17 })
          .width('100%')
        Text('把环境条件写成规则，让设备按优先级联动。')
          .fontSize(13)
          .fontColor('#C7DDD2')
          .margin({ top: 8 })
          .width('100%')

        Row() {
          this.StatCell('已启用规则', enableCount(this.lab).toString())
          this.StatCell('累计演练', this.lab.logs.length.toString())
          this.StatCell('上次演练', this.lab.lastRunAt > 0 ? formatClock(this.lab.lastRunAt) : '--:--')
        }
        .width('100%')
        .margin({ top: 22 })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 16, bottom: 22 })
      .linearGradient({
        angle: 145,
        colors: [[Palette.FOREST, 0.0], [Palette.FOREST_LIGHT, 1.0]]
      })
      .borderRadius({ bottomLeft: 30, bottomRight: 30 })

      Column() {
        Row() {
          Text(this.sceneTitle())
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(Palette.MINT_DARK)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor(Palette.MINT)
            .borderRadius(12)
          Blank()
          Text('规则预判 ' + this.matchedCount() + ' 条将触发')
            .fontSize(11)
            .fontColor(Palette.MUTED)
        }
        .width('100%')
        .margin({ top: 18 })

        Row({ space: 8 }) {
          this.EnvCell('温', '温度', this.lab.environment.temperature, '°C', '#FFF1D8')
          this.EnvCell('湿', '湿度', this.lab.environment.humidity, '%', '#DDF4E4')
          this.EnvCell('光', '光照', this.lab.environment.illuminance, 'lx', '#EDE8FF')
        }
        .width('100%')
        .margin({ top: 10 })

        if (this.conflictCount() > 0) {
          Row() {
            Text('!')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.WARNING)
              .textAlign(TextAlign.Center)
              .width(30)
              .height(30)
              .backgroundColor('#FFE9B8')
              .borderRadius(10)
            Column() {
              Text('检测到 ' + this.conflictCount() + ' 处控制冲突')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor('#7A5210')
                .width('100%')
              Text(this.firstConflictText())
                .fontSize(11)
                .fontColor('#946C25')
                .margin({ top: 3 })
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .width('100%')
            }
            .layoutWeight(1)
            .margin({ left: 10 })
            Text('调整')
              .fontSize(11)
              .fontColor('#7A5210')
              .fontWeight(FontWeight.Bold)
          }
          .width('100%')
          .padding(12)
          .margin({ top: 12 })
          .backgroundColor(Palette.WARNING_SOFT)
          .borderRadius(17)
          .onClick(() => {
            this.onGoRules();
          })
        }

        Row() {
          Text('设备实时状态')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.INK)
          Blank()
          Text('5 类设备')
            .fontSize(11)
            .fontColor(Palette.MUTED)
          Text('去演练')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.MINT_DARK)
            .margin({ left: 14 })
            .onClick(() => {
              this.onGoSimulation();
            })
        }
        .width('100%')
        .margin({ top: 22 })

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(DEVICE_META, (meta: DeviceMeta, index: number) => {
            DeviceCard({ meta: meta, devices: this.lab.devices, wide: index === 4 })
          }, (meta: DeviceMeta) => meta.id)
        }
        .width('100%')
        .margin({ top: 12 })

        if (this.lab.logs.length > 0) {
          Column() {
            Row() {
              Text('最近一次演练')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.MINT_DARK)
              Blank()
              Text(this.lab.logs[0].source + ' · ' + formatDateTime(this.lab.logs[0].timestamp))
                .fontSize(10)
                .fontColor(Palette.MUTED)
            }
            .width('100%')
            Text(this.lab.logs[0].summary)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.INK)
              .margin({ top: 10 })
              .width('100%')
            Text('执行顺序：' + this.lastOrderText())
              .fontSize(12)
              .fontColor(Palette.MUTED)
              .margin({ top: 8 })
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
            Row() {
              Text('查看完整日志')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.SURFACE)
              Text(' →')
                .fontSize(12)
                .fontColor(Palette.SURFACE)
            }
            .padding({ left: 12, right: 12, top: 7, bottom: 7 })
            .backgroundColor(Palette.FOREST)
            .borderRadius(12)
            .margin({ top: 14 })
            .onClick(() => {
              this.onGoLogs();
            })
          }
          .width('100%')
          .padding(16)
          .margin({ top: 4 })
          .backgroundColor(Palette.SURFACE)
          .borderRadius(22)
          .border({ width: 1, color: Palette.BORDER })
        } else {
          Column() {
            Text('还没有演练记录')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.INK)
              .width('100%')
            Text('先到“演练”页载入一个环境场景，再观察设备状态和日志。')
              .fontSize(12)
              .fontColor(Palette.MUTED)
              .margin({ top: 8 })
              .lineHeight(19)
              .width('100%')
            Row() {
              Text('开始第一次演练')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.SURFACE)
            }
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .backgroundColor(Palette.MINT_DARK)
            .borderRadius(12)
            .margin({ top: 14 })
            .onClick(() => {
              this.onGoSimulation();
            })
          }
          .width('100%')
          .padding(16)
          .margin({ top: 4 })
          .backgroundColor(Palette.SURFACE)
          .borderRadius(22)
          .border({ width: 1, color: Palette.BORDER })
        }

        Text('全部业务数据保存在本机 RDB，结束进程后可恢复')
          .fontSize(10)
          .fontColor('#94A399')
          .margin({ top: 8, bottom: 20 })
          .width('100%')
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .padding({ left: 18, right: 18 })
    }
    .width('100%')
  }
}
