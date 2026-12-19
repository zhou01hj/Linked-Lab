import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { promptAction } from '@kit.ArkUI';
import {
  EnvironmentState,
  ExecutionResult,
  LabRule,
  LabScene,
  LabState
} from '../model/LabModels';
import {
  createBlankRule,
  createInitialState,
  cloneRule
} from '../model/LabDefaults';
import { runRules } from '../model/RuleEngine';
import { validateRule } from '../model/RuleValidator';
import {
  activeSceneName,
  clearLogs,
  deleteRule,
  environmentFromScene,
  recordExecution,
  resetState,
  restoreState,
  setRuleEnabled,
  updateEnvironment,
  upsertRule
} from '../service/LabStateService';
import { LabRepository } from '../storage/LabRepository';
import { Palette } from '../theme/Palette';
import { DashboardView } from '../components/DashboardView';
import { RulesView } from '../components/RulesView';
import { SimulationView } from '../components/SimulationView';
import { LogsView } from '../components/LogsView';
import { RuleEditor } from '../components/RuleEditor';

@Entry
@Component
struct Index {
  @State lab: LabState = createInitialState(Date.now());
  @State ready: boolean = false;
  @State activeTab: number = 0;
  @State editorVisible: boolean = false;
  @State editingNew: boolean = true;
  @State draftRule: LabRule = createBlankRule(Date.now());
  @State lastSavedAt: number = 0;
  @State saveOk: boolean = true;
  private pageScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.bootstrap();
  }

  private async bootstrap(): Promise<void> {
    try {
      const context: common.UIAbilityContext =
        this.getUIContext().getHostContext() as common.UIAbilityContext;
      if (!context) {
        throw new Error('无法获取应用上下文');
      }
      await LabRepository.initialize(context);
      const raw: string = await LabRepository.loadRaw();
      const restored = restoreState(raw, Date.now());
      this.lab = restored.state;
      this.ready = true;
      if (!restored.hadSavedData || restored.recovered) {
        try {
          await LabRepository.save(this.lab);
          this.lastSavedAt = Date.now();
        } catch (error) {
          this.saveOk = false;
        }
      }
      if (restored.recovered && restored.message.length > 0) {
        promptAction.showToast({ message: restored.message, duration: 4000 });
      }
    } catch (error) {
      this.lab = createInitialState(Date.now());
      this.ready = true;
      this.saveOk = false;
      promptAction.showToast({
        message: '本地数据库初始化失败，本次修改可能无法保存',
        duration: 4000
      });
    }
  }

  private persist(state: LabState): void {
    LabRepository.save(state).then(() => {
      this.lastSavedAt = Date.now();
      this.saveOk = true;
    }).catch((error: BusinessError) => {
      this.saveOk = false;
      promptAction.showToast({
        message: '本地保存失败，请检查数据库状态',
        duration: 3000
      });
    });
  }

  private commit(next: LabState): void {
    this.lab = next;
    this.persist(next);
  }

  private switchTab(index: number): void {
    this.activeTab = index;
    setTimeout(() => {
      this.pageScroller.scrollEdge(Edge.Top);
    }, 0);
  }

  private findRule(ruleId: string): LabRule | null {
    for (let i = 0; i < this.lab.rules.length; i++) {
      if (this.lab.rules[i].id === ruleId) {
        return this.lab.rules[i];
      }
    }
    return null;
  }

  private openAddRule(): void {
    this.draftRule = createBlankRule(Date.now());
    this.editingNew = true;
    this.editorVisible = true;
  }

  private openEditRule(ruleId: string): void {
    const rule: LabRule | null = this.findRule(ruleId);
    if (rule === null) {
      return;
    }
    this.draftRule = cloneRule(rule);
    this.editingNew = false;
    this.editorVisible = true;
  }

  private handleSaveRule(rule: LabRule): boolean {
    const validation = validateRule(rule);
    if (!validation.valid) {
      promptAction.showToast({ message: validation.message, duration: 3000 });
      return false;
    }
    const newName: string = rule.name.trim().toLowerCase();
    for (let i = 0; i < this.lab.rules.length; i++) {
      const existing: LabRule = this.lab.rules[i];
      if (existing.id !== rule.id && existing.name.trim().toLowerCase() === newName) {
        promptAction.showToast({ message: '规则名称已存在，请更换名称', duration: 3000 });
        return false;
      }
    }
    this.commit(upsertRule(this.lab, rule));
    this.editorVisible = false;
    promptAction.showToast({
      message: this.editingNew ? '规则已创建' : '规则已更新',
      duration: 2000
    });
    return true;
  }

  private handleToggleRule(ruleId: string, enabled: boolean): void {
    this.commit(setRuleEnabled(this.lab, ruleId, enabled));
  }

  private handleDeleteRule(ruleId: string): void {
    const rule: LabRule | null = this.findRule(ruleId);
    if (rule === null) {
      return;
    }
    AlertDialog.show({
      title: '删除规则',
      message: '确定删除“' + rule.name + '”吗？删除后无法撤销。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Palette.DANGER,
        action: () => {
          this.commit(deleteRule(this.lab, ruleId));
          promptAction.showToast({ message: '规则已删除', duration: 2000 });
        }
      }
    });
  }

  private handleEnvironmentChange(environment: EnvironmentState, activeSceneId: string,
    save: boolean): void {
    const next: LabState = updateEnvironment(this.lab, environment, activeSceneId);
    this.lab = next;
    if (save) {
      this.persist(next);
    }
  }

  private handleRunManual(): void {
    const sceneName: string = this.lab.activeSceneId.length > 0 ?
      activeSceneName(this.lab.activeSceneId) : '手动环境';
    const result: ExecutionResult = runRules(this.lab.rules, this.lab.environment, this.lab.devices,
      '手动演练', sceneName, Date.now());
    this.commit(recordExecution(this.lab, result));
    this.switchTab(0);
    promptAction.showToast({ message: result.log.summary, duration: 3000 });
  }

  private handleApplyScene(scene: LabScene): void {
    const environment: EnvironmentState = environmentFromScene(scene.id);
    const staged: LabState = updateEnvironment(this.lab, environment, scene.id);
    const result: ExecutionResult = runRules(staged.rules, staged.environment, staged.devices,
      '场景演练', scene.name, Date.now());
    this.commit(recordExecution(staged, result));
    this.switchTab(0);
    promptAction.showToast({
      message: scene.name + '：' + result.log.summary,
      duration: 3000
    });
  }

  private handleClearLogs(): void {
    AlertDialog.show({
      title: '清空日志',
      message: '将清空全部执行记录，规则和设备状态不受影响。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清空',
        fontColor: Palette.DANGER,
        action: () => {
          this.commit(clearLogs(this.lab));
        }
      }
    });
  }

  private handleResetDemo(): void {
    AlertDialog.show({
      title: '重置演示数据',
      message: '规则、环境、设备状态和日志都会恢复到初始演示数据。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '重置',
        fontColor: Palette.DANGER,
        action: () => {
          this.commit(resetState(Date.now()));
          this.switchTab(0);
          promptAction.showToast({ message: '演示数据已重置', duration: 2000 });
        }
      }
    });
  }

  @Builder
  private LoadingView() {
    Column() {
      Image($r('app.media.startIcon'))
        .width(84)
        .height(84)
        .borderRadius(23)
      Text('联动实验室')
        .fontSize(26)
        .fontWeight(FontWeight.Bold)
        .fontColor(Palette.SURFACE)
        .margin({ top: 18 })
      Text('正在恢复本地规则与日志...')
        .fontSize(12)
        .fontColor('#B8D2C4')
        .margin({ top: 8 })
      LoadingProgress()
        .width(28)
        .height(28)
        .color(Palette.LIME)
        .margin({ top: 22 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Palette.FOREST)
  }

  @Builder
  private NavItem(index: number, glyph: string, label: string) {
    Column() {
      Text(glyph)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.activeTab === index ? Palette.SURFACE : Palette.MUTED)
        .textAlign(TextAlign.Center)
        .width(36)
        .height(28)
        .backgroundColor(this.activeTab === index ? Palette.FOREST : '#00000000')
        .borderRadius(10)
      Text(label)
        .fontSize(10)
        .fontWeight(this.activeTab === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.activeTab === index ? Palette.INK : Palette.MUTED)
        .margin({ top: 3 })
    }
    .layoutWeight(1)
    .onClick(() => {
      this.switchTab(index);
    })
  }

  @Builder
  private BottomNav() {
    Column() {
      Row() {
        this.NavItem(0, '总', '总览')
        this.NavItem(1, '规', '规则')
        this.NavItem(2, '演', '演练')
        this.NavItem(3, '志', '日志')
      }
      .width('100%')
      .padding({ left: 6, right: 6, top: 8, bottom: 8 })
      .backgroundColor(Palette.SURFACE)
      .borderRadius(24)
      .shadow({ radius: 18, color: Palette.SHADOW, offsetX: 0, offsetY: 7 })
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 4, bottom: 10 })
    .backgroundColor(Palette.BACKGROUND)
  }

  build() {
    Stack() {
      if (!this.ready) {
        this.LoadingView()
      } else {
        Column() {
          Scroll(this.pageScroller) {
            Column() {
              if (this.activeTab === 0) {
                DashboardView({
                  lab: $lab,
                  onGoRules: () => {
                    this.switchTab(1);
                  },
                  onGoSimulation: () => {
                    this.switchTab(2);
                  },
                  onGoLogs: () => {
                    this.switchTab(3);
                  }
                })
              } else if (this.activeTab === 1) {
                RulesView({
                  lab: $lab,
                  onAddRule: () => {
                    this.openAddRule();
                  },
                  onEditRule: (ruleId: string) => {
                    this.openEditRule(ruleId);
                  },
                  onToggleRule: (ruleId: string, enabled: boolean) => {
                    this.handleToggleRule(ruleId, enabled);
                  },
                  onDeleteRule: (ruleId: string) => {
                    this.handleDeleteRule(ruleId);
                  },
                  onGoSimulation: () => {
                    this.switchTab(2);
                  }
                })
              } else if (this.activeTab === 2) {
                SimulationView({
                  lab: $lab,
                  onEnvironmentChange: (environment: EnvironmentState, activeSceneId: string,
                    save: boolean) => {
                    this.handleEnvironmentChange(environment, activeSceneId, save);
                  },
                  onRunManual: () => {
                    this.handleRunManual();
                  },
                  onApplyScene: (scene: LabScene) => {
                    this.handleApplyScene(scene);
                  }
                })
              } else {
                LogsView({
                  lab: $lab,
                  lastSavedAt: this.lastSavedAt,
                  saveOk: this.saveOk,
                  onClearLogs: () => {
                    this.handleClearLogs();
                  },
                  onResetDemo: () => {
                    this.handleResetDemo();
                  },
                  onGoSimulation: () => {
                    this.switchTab(2);
                  }
                })
              }
            }
            .width('100%')
          }
          .layoutWeight(1)
          .width('100%')
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .align(Alignment.TopStart)
          .backgroundColor(Palette.BACKGROUND)

          this.BottomNav()
        }
        .width('100%')
        .height('100%')
        .backgroundColor(Palette.BACKGROUND)

        if (this.editorVisible) {
          Stack() {
            RuleEditor({
              initialRule: this.draftRule,
              isNew: this.editingNew,
              onSave: (rule: LabRule): boolean => {
                return this.handleSaveRule(rule);
              },
              onCancel: () => {
                this.editorVisible = false;
              }
            })
          }
          .width('100%')
          .height('100%')
          .backgroundColor(Palette.BACKGROUND)
          .zIndex(20)
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Palette.BACKGROUND)
  }
}
