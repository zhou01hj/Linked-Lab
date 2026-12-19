import { DeviceMeta, DeviceState } from '../model/LabModels';
import { deviceStateText, isDeviceOn } from '../model/Formatters';
import { Palette } from '../theme/Palette';

@Component
export struct DeviceCard {
  @Prop meta: DeviceMeta;
  @Prop devices: DeviceState;
  @Prop wide: boolean = false;

  build() {
    Column() {
      Row() {
        Text(this.meta.glyph)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.meta.accent)
          .textAlign(TextAlign.Center)
          .width(38)
          .height(38)
          .backgroundColor(this.meta.soft)
          .borderRadius(13)
        Blank()
        Row() {
          Row()
            .width(7)
            .height(7)
            .borderRadius(4)
            .backgroundColor(isDeviceOn(this.devices, this.meta.id) ? Palette.MINT_DARK : '#C7D0CA')
          Text(isDeviceOn(this.devices, this.meta.id) ? '运行' : '待机')
            .fontSize(10)
            .fontColor(isDeviceOn(this.devices, this.meta.id) ? Palette.MINT_DARK : Palette.MUTED)
            .margin({ left: 4 })
        }
      }
      .width('100%')

      Text(this.meta.name)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(Palette.INK)
        .margin({ top: 13 })
        .width('100%')

      Text(deviceStateText(this.devices, this.meta.id))
        .fontSize(12)
        .fontColor(Palette.MUTED)
        .margin({ top: 4 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
    .width(this.wide ? '100%' : '48.2%')
    .alignItems(HorizontalAlign.Start)
    .padding(14)
    .margin({ bottom: 12 })
    .backgroundColor(Palette.SURFACE)
    .borderRadius(20)
    .border({
      width: 1,
      color: isDeviceOn(this.devices, this.meta.id) ? Palette.MINT : Palette.BORDER
    })
  }
}
