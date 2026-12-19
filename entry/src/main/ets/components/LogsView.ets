import { ExecutionLog, LabState, MAX_LOG_COUNT } from '../model/LabModels';
import { formatDateTime } from '../model/Formatters';
import { Palette } from '../theme/Palette';
import { LogCard } from './LogCard';

@Component
export struct LogsView {
  @Link lab: LabState;
  @Prop lastSavedAt: number = 0;
  @Prop saveOk: boolean = true;
  onClearLogs: () => void = () => {};
  onResetDemo: () => void = () => {};
  onGoSimulation: () => void = () => {};

  private savedText(): string {
    if (this.lastSavedAt > 0) {
      return '最近写入 ' + formatDateTime(this.lastSavedAt);
    }
    return this.lab.logs.length > 0 ? '已从本地数据库恢复' : '等待首次写入';
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('执行日志')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.INK)
          Text('记录触发条件、设备变化、执行顺序与冲突裁决')
            .fontSize(12)
            .fontColor(Palette.MUTED)
            .margin({ top: 6 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(this.lab.logs.length.toString() + ' / ' + MAX_LOG_COUNT.toString())
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.MINT_DARK)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor(Palette.MINT)
          .borderRadius(12)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 20 })
      .alignItems(VerticalAlign.Top)

      Row() {
        Row() {
          Row()
            .width(8)
            .height(8)
            .borderRadius(4)
            .backgroundColor(this.saveOk ? Palette.MINT_DARK : Palette.DANGER)
          Column() {
            Text(this.saveOk ? 'RDB 持久化已连接' : 'RDB 写入失败')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.saveOk ? Palette.MINT_DARK : Palette.DANGER)
              .width('100%')
            Text(this.saveOk ? this.savedText() : '当前修改可能只在内存中，请检查存储状态')
              .fontSize(10)
              .fontColor(Palette.MUTED)
              .margin({ top: 3 })
              .width('100%')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .margin({ left: 9 })
        }
        .layoutWeight(1)
      }
      .width('92%')
      .padding(13)
      .margin({ top: 16 })
      .backgroundColor(Palette.SURFACE)
      .borderRadius(18)
      .border({ width: 1, color: this.saveOk ? Palette.BORDER : '#F0C2BF' })

      Row() {
        Text('清空日志')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.MUTED)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor(Palette.SOFT_GREY)
          .borderRadius(11)
          .onClick(() => {
            this.onClearLogs();
          })
        Text('重置演示数据')
          .fontSize(11)
          .fontColor(Palette.DANGER)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor(Palette.DANGER_SOFT)
          .borderRadius(11)
          .margin({ left: 8 })
          .onClick(() => {
            this.onResetDemo();
          })
        Blank()
        Text('关闭进程重开可恢复')
          .fontSize(10)
          .fontColor('#94A399')
      }
      .width('92%')
      .margin({ top: 12 })
      .alignItems(VerticalAlign.Center)

      if (this.lab.logs.length === 0) {
        Column() {
          Text('暂无执行记录')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.INK)
          Text('一次规则演练会在这里留下环境输入、匹配条件、动作和设备快照。')
            .fontSize(12)
            .fontColor(Palette.MUTED)
            .margin({ top: 8 })
            .lineHeight(19)
            .textAlign(TextAlign.Center)
          Text('去演练')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.SURFACE)
            .padding({ left: 15, right: 15, top: 10, bottom: 10 })
            .backgroundColor(Palette.MINT_DARK)
            .borderRadius(13)
            .margin({ top: 16 })
            .onClick(() => {
              this.onGoSimulation();
            })
        }
        .width('92%')
        .padding(24)
        .margin({ top: 18 })
        .backgroundColor(Palette.SURFACE)
        .borderRadius(22)
        .border({ width: 1, color: Palette.BORDER })
      } else {
        ForEach(this.lab.logs, (log: ExecutionLog) => {
          LogCard({ log: log })
        }, (log: ExecutionLog) => log.id)
      }

      Text('最多保留最近 ' + MAX_LOG_COUNT.toString() + ' 次执行记录')
        .fontSize(10)
        .fontColor('#94A399')
        .margin({ top: 12, bottom: 22 })
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .width('100%')
  }
}
