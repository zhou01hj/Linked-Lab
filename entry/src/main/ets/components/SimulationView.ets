import {
  EnvironmentState,
  ExecutionResult,
  LabScene,
  LabState,
  METRIC_META,
  MetricMeta,
  SCENE_PRESETS
} from '../model/LabModels';
import { metricValueOf } from '../model/Formatters';
import { runRules } from '../model/RuleEngine';
import { activeSceneName } from '../service/LabStateService';
import { Palette } from '../theme/Palette';
import { SceneCard } from './SceneCard';

@Component
export struct SimulationView {
  @Link lab: LabState;
  onEnvironmentChange: (environment: EnvironmentState, activeSceneId: string, save: boolean) => void =
    () => {};
  onRunManual: () => void = () => {};
  onApplyScene: (scene: LabScene) => void = () => {};

  private preview(): ExecutionResult {
    return runRules(this.lab.rules, this.lab.environment, this.lab.devices, '预判', '预判', Date.now());
  }

  private currentValue(meta: MetricMeta): number {
    return metricValueOf(this.lab.environment, meta.key);
  }

  @Builder
  private metricSlider(meta: MetricMeta) {
    Column() {
      Row() {
        Row() {
          Text(meta.glyph)
            .fontSize(10)
            .fontColor(Palette.MINT_DARK)
            .textAlign(TextAlign.Center)
            .width(23)
            .height(23)
            .backgroundColor(Palette.MINT)
            .borderRadius(8)
          Text(meta.label)
            .fontSize(12)
            .fontColor(Palette.MUTED)
            .margin({ left: 7 })
        }
        Blank()
        Text(this.currentValue(meta).toString())
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.INK)
        Text(meta.unit)
          .fontSize(11)
          .fontColor(Palette.MUTED)
          .margin({ left: 3 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Slider({
        value: this.currentValue(meta),
        min: meta.min,
        max: meta.max,
        step: meta.step,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .selectedColor(Palette.MINT_DARK)
        .trackColor(Palette.MINT)
        .blockColor(Palette.FOREST)
        .onChange((value: number, mode: SliderChangeMode) => {
          this.updateMetric(meta.key, value, mode === SliderChangeMode.End);
        })
      Row() {
        Text(meta.min.toString() + meta.unit)
          .fontSize(9)
          .fontColor('#9EADA4')
        Blank()
        Text(meta.max.toString() + meta.unit)
          .fontSize(9)
          .fontColor('#9EADA4')
      }
      .width('100%')
      .margin({ top: -4 })
    }
    .width('100%')
    .padding({ top: 10, bottom: 7 })
  }

  private updateMetric(metric: string, value: number, save: boolean): void {
    const next: EnvironmentState = {
      temperature: metric === 'temperature' ? value : this.lab.environment.temperature,
      humidity: metric === 'humidity' ? value : this.lab.environment.humidity,
      illuminance: metric === 'illuminance' ? value : this.lab.environment.illuminance
    };
    this.onEnvironmentChange(next, '', save);
  }

  private matchedNames(): string {
    const order: string[] = this.preview().log.executionOrder;
    if (order.length === 0) {
      return '当前条件下不会触发规则';
    }
    let text: string = '';
    for (let i = 0; i < order.length; i++) {
      if (i > 0) {
        text += '、';
      }
      text += order[i];
    }
    return text;
  }

  private conflictHint(): string {
    const conflicts: number = this.preview().conflicts.length;
    if (conflicts === 0) {
      return '预判无控制冲突';
    }
    return '预判 ' + conflicts + ' 处冲突，执行时按优先级裁决';
  }

  private matchedCount(): number {
    return this.preview().matchedRuleIds.length;
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('环境演练')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.INK)
          Text('调整模拟传感器，或载入场景后观察规则联动。')
            .fontSize(12)
            .fontColor(Palette.MUTED)
            .margin({ top: 6 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(activeSceneName(this.lab.activeSceneId))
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

      Column() {
        Text('演示路径')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.LIME)
          .width('100%')
        Text('① 载入“午后闷热”  ② 在规则页看到空调模式冲突  ③ 调整一条规则的优先级  ④ 重新演练并查看日志')
          .fontSize(11)
          .fontColor('#D8E9DF')
          .lineHeight(18)
          .margin({ top: 6 })
          .width('100%')
      }
      .width('92%')
      .padding(14)
      .margin({ top: 16 })
      .backgroundColor(Palette.FOREST)
      .borderRadius(18)

      Column() {
        Row() {
          Text('环境数据')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.INK)
          Blank()
          Text('拖动后自动预判')
            .fontSize(10)
            .fontColor(Palette.MUTED)
        }
        .width('100%')
        this.metricSlider(METRIC_META[0])
        this.metricSlider(METRIC_META[1])
        this.metricSlider(METRIC_META[2])
      }
      .width('92%')
      .padding(15)
      .margin({ top: 14 })
      .backgroundColor(Palette.SURFACE)
      .borderRadius(22)
      .border({ width: 1, color: Palette.BORDER })

      Column() {
        Row() {
          Column() {
            Text('规则预判')
              .fontSize(11)
              .fontColor(Palette.MUTED)
              .width('100%')
            Row() {
              Text(this.matchedCount().toString())
                .fontSize(30)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.INK)
              Text(' 条规则将触发')
                .fontSize(12)
                .fontColor(Palette.MUTED)
            }
            .margin({ top: 3 })
            .alignItems(VerticalAlign.Bottom)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          if (this.preview().conflicts.length > 0) {
            Text(this.preview().conflicts.length.toString() + ' 冲突')
              .fontSize(11)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.WARNING)
              .padding({ left: 9, right: 9, top: 5, bottom: 5 })
              .backgroundColor(Palette.WARNING_SOFT)
              .borderRadius(10)
          } else {
            Text('无冲突')
              .fontSize(11)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.MINT_DARK)
              .padding({ left: 9, right: 9, top: 5, bottom: 5 })
              .backgroundColor(Palette.MINT)
              .borderRadius(10)
          }
        }
        .width('100%')

        Text(this.matchedNames())
          .fontSize(12)
          .fontColor(Palette.INK)
          .lineHeight(19)
          .margin({ top: 9 })
          .width('100%')
        Text(this.conflictHint())
          .fontSize(10)
          .fontColor(Palette.MUTED)
          .margin({ top: 5 })
          .width('100%')

        Row() {
          Text('运行规则引擎')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(Palette.SURFACE)
        }
        .width('100%')
        .height(44)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(Palette.FOREST)
        .borderRadius(14)
        .margin({ top: 14 })
        .onClick(() => {
          this.onRunManual();
        })
      }
      .width('92%')
      .padding(15)
      .margin({ top: 14 })
      .backgroundColor(Palette.SURFACE)
      .borderRadius(22)
      .border({ width: 1, color: Palette.BORDER })

      Row() {
        Text('环境场景')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.INK)
        Text('模拟演练')
          .fontSize(10)
          .fontColor(Palette.MUTED)
          .margin({ left: 8 })
        Blank()
        Text('点击载入后自动执行规则')
          .fontSize(10)
          .fontColor(Palette.MUTED)
      }
      .width('92%')
      .margin({ top: 20, bottom: 3 })
      .alignItems(VerticalAlign.Center)

      ForEach(SCENE_PRESETS, (scene: LabScene) => {
        SceneCard({
          scene: scene,
          active: this.lab.activeSceneId === scene.id,
          onSelect: (selected: LabScene) => {
            this.onApplyScene(selected);
          }
        })
      }, (scene: LabScene) => scene.id + '-' + (this.lab.activeSceneId === scene.id))

      Text('环境值与规则预判会在拖动时实时刷新，真正执行后才会写入日志。')
        .fontSize(10)
        .fontColor('#94A399')
        .lineHeight(16)
        .margin({ top: 14, bottom: 22 })
        .width('92%')
        .textAlign(TextAlign.Center)
    }
    .width('100%')
  }
}
