import { LabScene } from '../model/LabModels';
import { Palette } from '../theme/Palette';

@Component
export struct SceneCard {
  @Prop scene: LabScene;
  @Prop active: boolean = false;
  onSelect: (scene: LabScene) => void = () => {};

  @Builder
  private MetricChip(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(9)
        .fontColor(Palette.MUTED)
      Text(value)
        .fontSize(11)
        .fontWeight(FontWeight.Bold)
        .fontColor(Palette.INK)
        .margin({ left: 4 })
    }
    .padding({ left: 8, right: 8, top: 5, bottom: 5 })
    .backgroundColor('#F6F8F4')
    .borderRadius(9)
  }

  build() {
    Column() {
      Row() {
        Column() {
          Row() {
            Text(this.scene.name)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(Palette.INK)
            if (this.active) {
              Text('当前')
                .fontSize(9)
                .fontWeight(FontWeight.Bold)
                .fontColor(Palette.MINT_DARK)
                .padding({ left: 7, right: 7, top: 3, bottom: 3 })
                .backgroundColor(Palette.MINT)
                .borderRadius(8)
                .margin({ left: 8 })
            }
          }
          .alignItems(VerticalAlign.Center)
          Text(this.scene.caption)
            .fontSize(10)
            .fontColor(Palette.MUTED)
            .margin({ top: 5 })
            .lineHeight(16)
            .width('100%')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row({ space: 6 }) {
        this.MetricChip('温', this.scene.temperature.toString() + '°C')
        this.MetricChip('湿', this.scene.humidity.toString() + '%')
        this.MetricChip('光', this.scene.illuminance.toString() + 'lx')
        Blank()
        Text(this.active ? '重新演练' : '载入并演练')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.SURFACE)
          .padding({ left: 11, right: 11, top: 7, bottom: 7 })
          .backgroundColor(this.active ? Palette.FOREST : Palette.MINT_DARK)
          .borderRadius(11)
          .onClick(() => {
            this.onSelect(this.scene);
          })
      }
      .width('100%')
      .margin({ top: 13 })
      .alignItems(VerticalAlign.Center)
    }
    .width('92%')
    .padding(14)
    .margin({ top: 11 })
    .backgroundColor(this.active ? '#F7FCF1' : Palette.SURFACE)
    .borderRadius(18)
    .border({
      width: this.active ? 1.5 : 1,
      color: this.active ? Palette.MINT_DARK : Palette.BORDER
    })
  }
}
