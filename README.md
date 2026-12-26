# 联动实验室 · Linked Lab

《鸿蒙高级应用开发工程师认证》期末大作业（主题三：联动实验室）  
**智能宿舍自动化规则编排 App** —— 用规则把环境变化变成设备动作。

**课程：** 鸿蒙高级应用开发工程师认证  
**选题：** 主题三 联动实验室  
**团队：** 周红杰（20230313131，[@zhou01hj](https://github.com/zhou01hj)）、韩瑾（20230313137，[@hanjin0410](https://github.com/hanjin0410)）  
**联系人/仓库维护：** 周红杰（GitHub：zhou01hj）  
**GitHub 仓库：** https://github.com/zhou01hj/Linked-Lab  
**软件需求说明书：** [Word 版](软件需求说明书.docx) · [Markdown 版](docs/软件需求说明书.md)

> 目标：在 Mock 环境里调整温度、湿度、光照，让 4 条以上规则按明确优先级联动 5 类设备，并留下可展开、可追溯的执行日志；规则、环境、设备和日志通过本地 RDB 持久化。

![应用总览](screenshots/01-overview-initial.png)

## 功能

- **规则管理**：默认 4 条规则（其中「闷热联合通风」由 2 个条件 AND 触发），支持新增、编辑、启停和删除。
- **冲突预判**：当多条规则写同一设备字段时，规则页/总览页直接提示冲突、赢家和优先级原因。
- **Mock 环境**：温度 16–40°C、湿度 20–100%、光照 0–1000lx 三个滑块，拖动即刷新预判。
- **3 组场景演练**：午后闷热、夜晚回南、清晨通风；载入场景后自动执行规则。
- **规则引擎**：先按 `priority↑ → createdAt↑ → id` 排序，再将命中规则的动作按 `device.field` 归并；优先级数字越小越先裁决，同优先级按创建时间更早者优先；相同目标值记为 `duplicate`，不重复造成冲突。
- **设备联动**：空调（电源/模式/目标温度）、灯光（电源/亮度）、窗帘（开合度）、加湿器（电源/档位）、净化器（电源）。
- **可审计日志**：记录环境输入、每条条件检查、执行顺序、动作 `applied/overridden/duplicate`、冲突及设备快照；最多保留 24 条。
- **数据恢复**：`lab_state` 表以 JSON 保存 `LabState` 快照；启动时校验规则、设备、环境和日志，自动修复可识别异常。
- **界面操作**：加载页、空状态、确认对话框、规则编辑浮层、滑块释放保存、Toast 保存状态。

## 截图

| 规则冲突预判 | 优先级调整（P3） |
|---|---|
| ![Rules conflict](screenshots/02-rules-conflict.png) | ![Priority](screenshots/05-edit-priority-p3.png) |

| 场景演练 | 执行日志详情 |
|---|---|
| ![Scenes](screenshots/12-simulation-env-scenes.png) | ![Log details](screenshots/16-logs-actions-overridden.png) |

| 新增自定义规则（P1、双条件、灯光动作） | 日志中的自定义规则 |
|---|---|
| ![Custom rule](screenshots/09-add-rule-p1-two-conditions-light.png) | ![Custom log](screenshots/15-logs-expanded.png) |

| 删除确认 | 两个场景后的日志 |
|---|---|
| ![Delete dialog](screenshots/18-delete-confirm.png) | ![Two logs](screenshots/22-logs-two-records.png) |

| 重启后规则与统计恢复 | 重启后执行日志仍在 |
|---|---|
| ![Restart rules and stats](screenshots/23-restart-rules-stats.png) | ![Restart logs](screenshots/24-restart-logs.png) |

完整截图共 27 张（其中第 16/17 张为同一张图），见 [`screenshots/`](screenshots/) 及其[文件与操作标题对应表](screenshots/README.md)。截图来自项目最终版本的真实运行环境，覆盖初始总览、规则冲突、优先级调整、自定义规则、场景演练、日志展开、删除、夜晚/清晨场景、重启恢复和清空日志；保留了模拟器边框与控制栏，未做裁剪。

## 演示视频

[`recordings/linked-lab-demo.mp4`](recordings/linked-lab-demo.mp4)（约 3 分 50 秒，544×960）

视频在本机 DevEco Studio 模拟器中运行复验并录制，覆盖以下演示流程：

1. 启动总览 → 规则页的冲突预判。
2. 将「高温制冷」从 P2 改为 P3，冲突赢家切回「回南天除湿」。
3. 新增自定义规则：优先级设为 **P1**，条件设为“温度 ≥ 28°C 且湿度 ≥ 70%”，动作改为“灯光·电源 → 开启”，保存后规则数 4 → 5。
4. 进入演练页执行“午后闷热”；总览显示 5 条启用规则、累计演练 1 次，规则预判 4 条将触发；日志记录 4 条规则触发、7 个动作、2 处冲突，灯光运行。
5. 展开日志，查看「新联动规则」的条件、执行顺序和“灯光·电源 = 开启（已执行）”。
6. 删除该规则并确认，规则数回到 4；再执行“夜晚回南”，日志显示触发 3 条规则、执行 8 个动作；随后展示“清晨通风”未触发、设备保持原状态。
7. 日志页显示 3/24 条记录；清空日志并确认后回到 0/24 空状态。

本机 DevEco Studio 模拟器已完成运行复验；运行截图另见 `screenshots/`，其中第 23/24 张覆盖“结束进程重开后数据仍在”，第 26/27 张覆盖清空日志确认与空状态。详见“验证说明”。

## 运行方法

### 环境

- DevEco Studio **5.0.13.230**（Windows）
- HarmonyOS SDK **5.0.5（API 17）**，Stage 模型
- ArkTS / ArkUI
- 可选：DevEco 内置 Previewer；要运行 HAP 需在 DevEco 中配置自动签名并使用模拟器或真机

> `hvigorw` 对项目路径有校验：请将仓库放在只含 ASCII 字符的路径下（例如 `E:\Linked-Lab`）。当前工作区路径含中文时，构建命令会报 `Invalid project path`。

### 在 DevEco Studio 中运行

1. 克隆仓库到 ASCII 路径，例如：
   ```bash
   git clone https://github.com/zhou01hj/Linked-Lab.git E:\Linked-Lab
   ```
2. 用 DevEco Studio 打开该目录，等待 Sync 完成。
3. 如需在模拟器/真机运行，在 **File > Project Structure > Signing Configs** 配置调试签名，或使用 DevEco 的自动签名。
4. 选择 `entry` 设备和 `entry` 模块，点击 Run。
5. 不连接设备时，打开 `entry/src/main/ets/pages/Index.ets`，在 DevEco Previewer 中预览。

### 命令行构建与测试

```bash
# 需要 DEVECO_SDK_HOME、JAVA_HOME 和 DevEco Studio 自带 node；在 ASCII 路径下执行
hvigorw --mode module -p module=entry@default -p product=default assembleHap --no-daemon
hvigorw --mode module -p module=entry@default -p product=default test --no-daemon
```

本机实测：

- `assembleHap`：**BUILD SUCCESSFUL**，输出 `entry/build/default/outputs/default/entry-default-unsigned.hap`（未配置签名）。
- `test`：**Tests run: 16, Failure: 0, Error: 0, Pass: 16, Ignore: 0**。

## 验收路径

1. 启动 → **总览**显示 31°C / 76% / 220lx、4 条启用规则和“2 处控制冲突”。默认「回南天除湿」和「高温制冷」在空调字段上竞争；创建时间更早的「高温制冷」暂时胜出。
2. 进入 **规则** → 点击「高温制冷」的编辑 → 将优先级从 P2 改为 P3 → 保存。冲突预判变成「回南天除湿」以 P2 胜出。
3. 在规则页点击 **+ 新增** → 优先级设为 P1 → 在“触发条件”点一次“+ 添加”（得到湿度 ≥ 70%）→ 将“执行动作”的设备从“空调”改为“灯光” → 保存。规则数从 4 变为 5，新规则位于列表首位。
4. 进入 **演练** → 向下滚动到环境场景 → 点击「午后闷热」的“重新演练”。应用执行 4 条规则、7 个动作并自动回到总览；此时空调为“除湿 · 26°C”，灯光为“运行”。
5. 在 **日志** 展开执行详情：环境、执行顺序、2 处冲突、每条条件与动作、设备快照都可核对；其中「新联动规则」的“灯光·电源 = 开启”标记为已执行。
6. 回到 **规则** → 删除新增的「新联动规则」并确认 → 规则数回到 4 → 进入 **演练** → 点击「夜晚回南」的“载入并演练”。应用执行 3 条规则、8 个动作；日志页显示 2/24 条记录。
7. 在 **日志** 点击“清空日志”或“重置演示数据”可清空/重置；删除规则、清空和重置都需要确认。

## 架构

![Architecture](docs/images/architecture-zhou.png)

分层说明、模块表、数据模型、接口签名和数据流见 [`docs/软件需求说明书.md`](docs/软件需求说明书.md)，Word 版 [`软件需求说明书.docx`](软件需求说明书.docx) 位于仓库根目录。

核心模块：

- `entry/src/main/ets/model/`：类型、默认数据、规则引擎、校验、格式化；负责人 **周红杰**。
- `entry/src/main/ets/service/LabStateService.ets`：不可变状态更新、环境限幅、执行日志、启动恢复；负责人 **韩瑾**。
- `entry/src/main/ets/storage/LabRepository.ets`：RDB 表初始化与 JSON 快照读写；负责人 **韩瑾**。
- `entry/src/main/ets/pages/Index.ets` + `components/`：四 Tab 页面、规则编辑浮层、日志展开、确认反馈；负责人 **韩瑾**。
- `entry/src/test/`：16 条 Hypium 本地单元测试（每人 8 条）。

## 数据持久化

数据库为应用私有 RDB `linked_lab.db`，核心表只有一张：

```sql
CREATE TABLE IF NOT EXISTS lab_state (
  id INTEGER PRIMARY KEY,
  payload TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);
```

每次业务操作提交时，`LabState` 被整体序列化为 JSON 并用 `INSERT OR REPLACE` 写入 `id = 1` 的行。启动时 `LabRepository.loadRaw()` 取回字符串，`restoreState()` 完成版本检查、规则校验、环境/设备范围校验、日志过滤和损坏回退。

**已验证的范围：** 序列化/反序列化、规则 CRUD、日志截断、异常 JSON 回退、非法规则丢弃等由本地单元测试覆盖；RDB API 使用 `@kit.ArkData` 的 `relationalStore`。项目提供的真实运行截图 [`23-restart-rules-stats.png`](screenshots/23-restart-rules-stats.png) 和 [`24-restart-logs.png`](screenshots/24-restart-logs.png) 显示结束进程重开后规则、演练统计和 2/24 条日志仍在，日志页状态为“已从本地数据库恢复”。

**本机复验：** 已在本机 DevEco Studio 模拟器中完成运行复验；`recordings/linked-lab-demo.mp4` 记录了运行流程，`screenshots/23-restart-rules-stats.png` 与 `screenshots/24-restart-logs.png` 记录了结束应用重开后的恢复结果。Previewer 的 RDB 为 Mock，仅用于界面预览，不能作为真实 SQLite 重启证明。

## 测试

原始结果：[`docs/test-results.txt`](docs/test-results.txt)  
可视化日志：[`docs/images/test-results.png`](docs/images/test-results.png)

| 成员 | 测试文件 | 条数 | 覆盖 |
|---|---|---:|---|
| 周红杰 | `entry/src/test/RuleEngine.test.ets` | 8 | 正常命中、两条件 AND、边界比较符、停用规则、优先级冲突、同优先级创建顺序、无触发、非法规则 |
| 韩瑾 | `entry/src/test/StateService.test.ets` | 8 | 初始种子、场景执行、规则 CRUD、日志上限与不可变、编码恢复、坏 JSON 回退、非法规则丢弃、环境限幅 |

测试日志显示 16/16 通过；测试使用 Hypium，在本地通过 `hvigorw test` 执行。

## 目录结构

```text
.
├── AppScope/                         # 应用级配置与图标
├── entry/
│   ├── src/main/ets/
│   │   ├── model/                    # 领域模型、规则引擎、校验、格式化（周红杰）
│   │   ├── service/LabStateService.ets
│   │   ├── storage/LabRepository.ets
│   │   ├── pages/Index.ets
│   │   ├── components/               # 页面与可复用组件（韩瑾）
│   │   └── theme/Palette.ets
│   ├── src/test/                     # 16 条本地单元测试
│   └── src/ohosTest/                 # 预留设备测试模块
├── docs/
│   ├── 软件需求说明书.md
│   ├── images/                       # 架构图、流程图、测试结果与报告合成图
│   └── test-results.txt
├── reports/                          # 两位成员的个人报告（Word）
├── screenshots/                      # 27 张真实运行截图（含重启恢复）
├── recordings/linked-lab-demo.mp4    # 演示录屏
├── 软件需求说明书.docx                # Word 版软件需求说明书（根目录）
└── README.md
```

## 团队与贡献

- **周红杰 / zhou01hj**：领域建模、`RuleEngine`、`RuleValidator`、冲突与排序算法、`Formatters`、8 条引擎测试。
- **韩瑾 / hanjin0410**：`LabStateService`、`LabRepository`、四个主页面与交互组件、`Index` 状态编排与启动恢复、8 条状态/恢复测试。

本地 Git 历史按阶段记录需求、领域引擎、应用集成、测试和文档；最终报告中的 Git 提交记录表列出对应提交哈希。

## 报告与交付文件

- 周红杰个人报告：`reports/鸿蒙高级应用开发工程师认证-20230313131-周红杰-期末大作业报告.docx`
- 韩瑾个人报告：`reports/鸿蒙高级应用开发工程师认证-20230313137-韩瑾-期末大作业报告.docx`
- 软件需求说明书：[`软件需求说明书.docx`](软件需求说明书.docx)（另见 [`docs/软件需求说明书.md`](docs/软件需求说明书.md)）
- 项目 GitHub 仓库：https://github.com/zhou01hj/Linked-Lab

## 已知限制

1. 已在本机 DevEco Studio 模拟器复验；未在实体真机上测试性能、权限和异常重启。
2. Previewer 中 `relationalStore` 为 Mock；真实 RDB 与重启恢复以本机模拟器运行、`screenshots/23-restart-rules-stats.png`、`24-restart-logs.png` 和 16 条测试为准，不以 Previewer 截图代替。
3. 规则编辑器目前面向每条规则 1–2 个条件和 1–4 个动作；不支持任意布尔表达式（OR/NOT）。
4. 规则优先级固定为 1–5，同优先级由创建时间裁决；这是显式设计选择，不是随机结果。

## 参考资料

- HarmonyOS 官方文档：ArkTS / ArkUI 状态管理、`@kit.ArkData` relationalStore、DevEco Studio 5.0 预览器与模拟器说明。
- 本项目需求说明书中的版本、接口和测试记录。
- Hypium 单元测试框架：DevEco Studio 自带 `@ohos/hypium` 1.0.21。
