# 验证记录

**日期：** 2026-12-19  
**项目：** 联动实验室（主题三）  
**环境：** Windows 11、DevEco Studio 5.0.13.230、HarmonyOS 5.0.5（API 17）、DevEco 自带 Node 18.20.1 与 JDK 17

## 1. HAP 构建

项目镜像路径为纯 ASCII 路径后执行：

```bash
hvigorw --mode module -p module=entry@default -p product=default assembleHap --no-daemon
```

结果：

```text
BUILD SUCCESSFUL
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.
```

产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`（623596 字节）。  
未生成签名 HAP；签名属于 DevEco 的账号/证书配置，不在源码仓库中保存。

> 说明：本工作区原始路径含中文，Hvigor 报 `Invalid project path`；在只含 ASCII 的路径下构建通过。README 已提示克隆到 ASCII 路径。

## 2. 本地单元测试

执行：

```bash
hvigorw --mode module -p module=entry@default -p product=default test --no-daemon
```

结果：

```text
Tests run: 16, Failure: 0, Error: 0, Pass: 16, Ignore: 0
```

原始日志：`docs/test-results.txt`。  
测试条目可视化：`docs/images/test-results.png`。

## 3. Previewer 界面验证

使用 DevEco Studio 5.0.13.230 的 API 17 Previewer 加载 `pages/Index`，目标分辨率 1080×2340，按 480 DPI 渲染。完成并捕获的操作：

1. 初始总览：31°C/76%/220lx，4 条启用规则，2 处控制冲突。
2. 进入规则页，展示当前环境的冲突预判。
3. 打开“高温制冷”编辑浮层，将优先级从 P2 调整到 P3 并保存。
4. 返回规则页，冲突裁决结果变为回南天除湿（P2）胜出。
5. 点击“+ 新增”，将新规则优先级设为 P1；在“触发条件”添加第二项（自动取湿度 ≥ 70%）；将执行动作设备改为灯光，保存后规则数量从 4 变为 5。新规则为“温度 ≥ 28°C 且湿度 ≥ 70% → 灯光·电源 = 开启”。
6. 进入演练页，滚动到“环境场景”，执行“午后闷热”。总览显示 4 条规则触发、7 个动作、2 处冲突；灯光为运行状态，“累计演练”变为 1。
7. 日志页展开执行详情，显示新联动规则的条件检查、执行顺序、2 处冲突、灯光动作已执行和设备快照。
8. 回到规则页，点击新规则的“删除”，确认对话框出现并点击“删除”；规则数回到 4。
9. 点击“夜晚回南”的“载入并演练”；总览显示夜晚环境、4 条启用规则、“累计演练 2”，灯光为 80% 亮度。
10. 日志页显示 2/24 条记录，最新一条为“夜晚回南”。

界面截图位于 `screenshots/`（共 20 张），演示帧录屏为 `recordings/linked-lab-demo.mp4`（约 59 秒）。Previewer 实际渲染帧由真实交互触发；截图为 1080×2340。录屏包含以上规则优先级调整、自定义规则、两个场景执行、日志验证和规则删除的完整过程；它是 Previewer 渲染帧录制，不是真机屏幕录制。

## 4. 持久化相关说明

- 数据层实现：`entry/src/main/ets/storage/LabRepository.ets` 使用 `@kit.ArkData` 的 `relationalStore`，表结构见需求说明书 5.3 节。
- 状态恢复实现：`restoreState()`、`encodeState()` 与 8 条状态测试覆盖 JSON 编解码、非法规则丢弃、坏数据回退、环境限幅和日志上限。
- **未在当前主机完成**：真实进程结束→重启→恢复的端到端测试。原因是当前 Windows 主机未启用 Hyper-V，无法启动 HarmonyOS 模拟器；DevEco Previewer 打印了 `relationalStore` mock 提示，Previewer 的 RDB 不是真实系统 RDB。该验证应在启用虚拟化的 Windows/macOS、真机或模拟器上执行。

验证步骤（设备/模拟器）：

1. 在 DevEco 中配置调试签名并安装 HAP。
2. 将“高温制冷”改为 P3，设置场景为“午后闷热”，执行一次演练。
3. 在系统设置中强制停止应用（或从最近任务中划掉）。
4. 重新打开应用，检查规则优先级、环境值、设备状态、日志 1 条是否与退出前一致。
5. 在日志页查看“RDB 持久化已连接”状态。

## 5. 结论

- 构建：通过（未配置签名的调试 HAP）。
- 单元测试：16/16 通过，正常、边界、异常三类均有覆盖。
- 界面交互：在 Previewer 中完成主流程验证并保留 20 张截图/完整演示视频。
- 真实 RDB 重启恢复：受主机虚拟化条件限制，尚待设备/模拟器补测；代码与离线恢复逻辑已实现并通过测试。
