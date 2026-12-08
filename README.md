<div align="center">
  <img src="docs/assets/logo.png" width="132" alt="栖居 QIJU logo" />
  <h1>栖居 QIJU · 智能宿舍联动实验室</h1>
  <p><b>Habitat Lab</b> —— 把宿舍的温度、湿度、光照、空气变成可编排的自动化规则</p>
</div>

<div align="center">

[![HarmonyOS](https://img.shields.io/badge/HarmonyOS-API%2026-35E0C8?style=flat-square&logo=harmonyos&logoColor=white)](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/application-dev-guide-V5)
[![ArkTS](https://img.shields.io/badge/ArkTS-strict-7C8CFF?style=flat-square)](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/arkts-get-started-V5)
[![ArkUI V2](https://img.shields.io/badge/ArkUI-状态管理%20V2-35E0C8?style=flat-square)](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/arkts-new-observedV2-and-trace-V5)
[![DevEco Studio](https://img.shields.io/badge/DevEco%20Studio-26.0.1.450-FFB55C?style=flat-square)](https://developer.huawei.com/consumer/cn/deveco-studio/)
[![Hypium](https://img.shields.io/badge/%40ohos%2Fhypium-1.0.29-4ADE80?style=flat-square)](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/arkxtest-guidelines-V5)
[![Tests](https://img.shields.io/badge/unit%20tests-13%20passed-4ADE80?style=flat-square)](#-单元测试)
[![License](https://img.shields.io/badge/license-MIT-7C8CFF?style=flat-square)](LICENSE)
[![Solo](https://img.shields.io/badge/独立完成-100%25-FF6B81?style=flat-square)](#-团队分工与贡献)

[GitHub 仓库](https://github.com/1556451067-a11y/wangqi) · [快速开始](#-快速开始) · [功能特性](#-功能特性) · [界面预览](#-界面预览) · [系统架构](#-系统架构) · [单元测试](#-单元测试) · [需求说明书](#-文档与素材) · [FAQ](#-常见问题-faq)

</div>

---

## 📖 简介

**栖居 QIJU** 是面向大学宿舍（2–4 人间）的 **智能设备自动化规则编排 App**，选题为《鸿蒙高级应用开发工程师认证》期末大作业 **主题三：联动实验室 —— 智能宿舍自动化规则编排 App**。

四个人的宿舍里，灯、空调、窗帘、加湿器、净化器各自为政：进门要开灯、闷热要开空调、梅雨天要关窗、雾霾天要开净化器，全靠人记；而一旦把「什么时候做什么」写成自动化，又会出现 `高温降温` 想把空调开到 24℃、`闷热除湿` 却想开到 25℃ 的真冲突——用户既看不见，也说不清为什么最终是 25℃。

栖居把这件事做成一个**看得见、可测试、可回溯的实验台**：

- **环境即输入**：温度 / 湿度 / 光照 / PM2.5 四项 Mock 环境数据实时可调，联动执行时按快照计算；
- **规则即可视逻辑**：条件组合（ALL / ANY）、动作编排、优先级、冲突裁决全程可见，执行轨迹分步回放；
- **一切可回溯**：执行日志、触发次数、覆盖关系、杀进程重启后的完整恢复。

> 核心体验闭环：**创建规则 → 调整 Mock 环境 → 观察设备联动与执行轨迹 → 发现冲突并调整优先级 → 杀进程重启后规则/设备/日志完整恢复。**

| 维度 | 说明 |
|---|---|
| 作品名 | 栖居 QIJU · 智能宿舍联动实验室（Habitat Lab） |
| 桌面应用名 / Bundle | 栖居 / `com.qiju.habitat` |
| 目标用户 | 2–4 人大学宿舍住宿学生（本作品以 `A-307 四人间` 为演示宿舍） |
| 指定主题 | 主题三 联动实验室 —— 智能宿舍自动化规则编排 App（自拟作品名，不沿用主题名） |
| 开发方式 | **独立完成**（无小组成员） |
| 版本 | `v1.0.0` |

---

## 🧭 目录

- [功能特性](#-功能特性)
- [界面预览](#-界面预览)
- [系统架构](#-系统架构)
- [技术栈](#-技术栈)
- [目录结构](#-目录结构)
- [快速开始](#-快速开始)
- [单元测试](#-单元测试)
- [设计语言](#-设计语言)
- [数据持久化](#-数据持久化)
- [提交记录](#-提交记录)
- [文档与素材](#-文档与素材)
- [常见问题 FAQ](#-常见问题-faq)
- [团队分工与贡献](#-团队分工与贡献)
- [License](#-license)

---

## ✨ 功能特性

### 1. 设备控制（5 类设备 · 每类 1 台）

| 设备 | 可写属性 | 种子状态 |
|---|---|---|
| 主灯 LIGHT | 开关、亮度 0–100%、色温 2700–6500K | 开 / 亮度 60% / 4200K |
| 空调 AC | 开关、目标温度 16–30℃、模式 COOL/DRY/FAN/AUTO | 关 / 26℃ / 制冷 |
| 窗帘 CURTAIN | 开合度 0–100% | 开合 80% |
| 加湿器 HUMIDIFIER | 开关、档位 1–3 | 关 / 1 档 |
| 空气净化器 PURIFIER | 开关、档位 1–3 | 关 / 1 档 |

- 设备卡片实时显示主属性与状态，开=能量青光晕描边、关=灰化；卡片开关与底部控制面板都可修改属性，修改立即落库。

### 2. 模拟环境（4 项可调 Mock 指标）

| 指标 | 范围 | 步长 | 单位 |
|---|---|---|---|
| 温度 | 16–35 | 0.5 | ℃ |
| 湿度 | 20–95 | 1 | % |
| 光照 | 0–2000 | 10 | lx |
| PM2.5 | 0–300 | 1 | μg/m³ |

- 滑杆实时更新全局状态并防抖持久化（300ms），阈值附近文本变色；联动执行时对环境做**快照**，保证「执行用的输入」与「界面上的输入」可解释。

### 3. 规则编排（新增 / 修改 / 启停 / 删除）

- 条件 1–3 个，支持 **ALL（全部满足）/ ANY（任一满足）**，运算符 `≥ > ≤ < =`；
- 动作 1–3 个，按设备类型联动属性控件（布尔 Toggle / 数值滑杆 / 档位 Stepper / 模式下拉）；
- 优先级 1–10（数字越大越优先），保存前做**冲突预检**并与其余启用规则比对；
- 表单校验：名称非空且 ≤20 字、条件与动作不得为空、值域越界直接拒绝并红字提示、失败抖动。

### 4. 规则引擎（真实计算，不造假命中）

- 逐条件求值并保留 `ConditionEval`（期望值 / 实际值 / 是否满足）用于轨迹回放；
- 候选规则按 **优先级降序 → 创建时间升序 → id 升序** 稳定排序后执行；
- 动作值写入前**钳制**（亮度/开合度 0–100、目标温度 16–30、档位 1–3），非法设备/属性/取值写入 `skipped` 并跳过，不崩溃；
- 同设备同属性被多规则写入时做**冲突裁决**：优先级高者胜；同优先级按创建时间早者胜，后写标记 `overridden` 并注明「被『高温降温』(P9) 覆盖」；
- 执行结果产出 `ExecutionPlan`（命中规则 / 动作顺序 / 设备最终变化 / 冲突 / 跳过 / 耗时），UI 与日志复用同一份结果。

### 5. 执行轨迹与日志

- 联动后弹出执行轨迹：命中规则与逐条件判定 → 执行顺序（before → after，覆盖项橙色标注）→ 冲突裁决说明 → 设备变化汇总 chips，分步 90ms 依次出现；
- 执行日志时间线：时间、场景、命中规则数、设备变化摘要、冲突徽标，支持展开详情、按「含冲突 / 手动」筛选、清空（二次确认）；RDB 自动保留最近 200 条。

### 6. 场景演练

- 4 组预设场景一键载入并执行；进入页面时用引擎**预计算**命中规则，不写日志；
- 当前环境可「保存为场景」，自定义场景写入 RDB（最多 8 个）；
- 最近 5 次演练记录可点击回看执行轨迹。

### 7. 持久化与恢复

- RDB（`qiju.db`，4 张表）+ Preferences（`qiju_prefs`，6 个键）双通道；
- 首次启动自动建表并播种 5 设备 / 5 规则 / 4 场景 / 偏好；杀进程重启后规则、设备状态、日志、主题、最近环境完整恢复；
- RDB 打开失败或数据损坏时捕获异常、降级为内存数据 + 顶部错误条，页面仍可渲染。

### 8. 视觉与交互

- 深色玻璃拟态默认主题 + 可即时切换的浅色主题，全部颜色 / 圆角 / 字号 / 动效来自 `Theme.ets` 令牌，禁止硬编码；
- Canvas 舒适度环（0→score 700ms 增长）、设备卡开关回弹、页面进入淡入上移、执行轨迹分步动效；
- 空态引导、表单校验红字、Toast、危险操作确认弹窗一应俱全；触控目标 ≥44vp。

---

## 🖼️ 界面预览

> 截图采集环境：DevEco Studio 26.0.1.450 · HarmonyOS SDK API 26 · 模拟器 HarmonyOS 7.0.0.107（API 26）。图片位于 `docs/screenshots/`。

| 界面 | 预览 |
|---|---|
| **01 控制台**<br>品牌栏、舒适度环、4 项环境滑杆、立即联动、设备网格、场景 chips | <a href="docs/screenshots/01_dashboard.jpeg"><img src="docs/screenshots/01_dashboard.jpeg" width="300" alt="控制台"></a> |
| **02 执行轨迹**<br>命中规则逐条件判定、执行顺序、冲突裁决、设备变化 | <a href="docs/screenshots/02_dashboard_trace.jpeg"><img src="docs/screenshots/02_dashboard_trace.jpeg" width="300" alt="执行轨迹"></a> |
| **03 设备控制面板**<br>底部弹层修改开关 / 亮度 / 色温 / 目标温度 / 档位 | <a href="docs/screenshots/03_device_sheet.jpeg"><img src="docs/screenshots/03_device_sheet.jpeg" width="300" alt="设备控制面板"></a> |
| **04 规则中心**<br>规则卡、优先级徽标、条件/动作摘要、启停与筛选 | <a href="docs/screenshots/04_rules.jpeg"><img src="docs/screenshots/04_rules.jpeg" width="300" alt="规则中心"></a> |
| **05 规则编辑器**<br>条件 1–3 / 动作 1–3、ALL-ANY、优先级 Stepper | <a href="docs/screenshots/05_rule_editor.jpeg"><img src="docs/screenshots/05_rule_editor.jpeg" width="300" alt="规则编辑器"></a> |
| **06 冲突预检提示**<br>保存前提示与其他启用规则可能写同一设备属性 | <a href="docs/screenshots/06_rule_editor_warning.jpeg"><img src="docs/screenshots/06_rule_editor_warning.jpeg" width="300" alt="冲突预检"></a> |
| **07 场景演练**<br>4 张预设场景卡、命中规则预览、演练记录 | <a href="docs/screenshots/07_scenario.jpeg"><img src="docs/screenshots/07_scenario.jpeg" width="300" alt="场景演练"></a> |
| **08 执行日志**<br>时间线、冲突徽标、展开详情、筛选与清空 | <a href="docs/screenshots/08_logs.jpeg"><img src="docs/screenshots/08_logs.jpeg" width="300" alt="执行日志"></a> |
| **09 关于/设置**<br>数据统计、持久化信息、开发环境、危险区、仓库链接 | <a href="docs/screenshots/09_about.jpeg"><img src="docs/screenshots/09_about.jpeg" width="300" alt="关于设置"></a> |
| **10 浅色主题**<br>全页令牌即时切换，同一套组件双主题适配 | <a href="docs/screenshots/10_theme_light.jpeg"><img src="docs/screenshots/10_theme_light.jpeg" width="300" alt="浅色主题"></a> |
| **11 持久化前**<br>联动执行后规则触发计数 / 设备状态 / 日志 | <a href="docs/screenshots/11_persistence_before.jpeg"><img src="docs/screenshots/11_persistence_before.jpeg" width="300" alt="持久化前"></a> |
| **12 持久化后恢复**<br>杀进程重启后规则、设备、日志、主题完整恢复 | <a href="docs/screenshots/12_persistence_after.jpeg"><img src="docs/screenshots/12_persistence_after.jpeg" width="300" alt="恢复后"></a> |
| **13 单元测试运行**<br>13 条 Hypium 用例全部通过的真机/模拟器结果 | <a href="docs/screenshots/13_test_run.jpeg"><img src="docs/screenshots/13_test_run.jpeg" width="300" alt="测试运行"></a> |
| **14 表单校验**<br>空名称 / 空动作 / 越界值等错误红字提示 | <a href="docs/screenshots/14_validation.jpeg"><img src="docs/screenshots/14_validation.jpeg" width="300" alt="表单校验"></a> |

---

## 🏗️ 系统架构

![系统架构图](docs/diagrams/architecture.png)

**分层设计（自上而下，单向依赖）**：

| 层次 | 组成 | 职责 | 关键源码 |
|---|---|---|---|
| 表现层 | 5 个页面 + 15 个组件 | 页面渲染、交互反馈、动效、空态/校验/Toast | `pages/`、`view/`、`components/` |
| 状态层 | `AppStore`（`@ObservedV2` / `@Trace`） | 全局单一状态源，编排「读取 → 计算 → 落库 → 刷新」 | `viewmodel/AppStore.ets` |
| 业务核心层 | `RuleEngine` / `RuleValidator` / `Metrics` / `SeedData` | 纯逻辑：条件判定、排序、冲突裁决、校验、舒适度评分 | `core/` |
| 数据访问层 | `Repository`（门面）/ `Database`（RDB）/ `PreferenceStore` | 统一读写、事务、异常降级、首启播种 | `data/` |
| 平台能力 | ArkUI V2 / Navigation / Canvas / `@kit.ArkData` / Hypium | 声明式 UI、路由、绘制、RDB 与 Preferences、测试 | 系统能力 |

**模块表**：

| 模块 | 主要职责 | 输入 → 输出 |
|---|---|---|
| 设备管理 | 5 类设备状态读写、属性兼容与钳制 | 用户操作 / 动作值 → `DeviceState[]` |
| 环境模拟 | 4 项指标滑杆、阈值变色、快照 | 滑杆值 → `EnvMetrics` |
| 规则编辑 | 条件/动作/模式/优先级、校验与冲突预检 | 表单 → `ValidationResult` / `Rule` |
| 规则引擎 | 匹配、稳定排序、执行、冲突裁决、跳过 | `Rule[] + EnvMetrics + DeviceState[]` → `ExecutionPlan` |
| 联动编排 | 执行计划落库、触发计数、写日志、Toast | `ExecutionPlan` → `TriggerLog` + `DeviceState[]` |
| 场景演练 | 预设/自定义场景、预计算命中、一键执行 | `Scenario` → `EnvMetrics` + `ExecutionPlan` |
| 日志中心 | 时间线、筛选、展开、清空 | `TriggerLog[]` → UI |
| 持久化 | RDB 4 表 + Preferences 6 键、事务、降级 | 领域对象 ↔ SQLite / 偏好 |
| 关于/设置 | 统计、持久化信息、主题、重置 | `stats()` → UI |

> 一次「立即联动」的数据流：环境滑杆 → `AppStore.setMetric()`（`EnvMetrics`）→ 点击「立即联动」→ `AppStore.runLinkage()` → `RuleEngine.execute()`（纯函数，返回 `ExecutionPlan`）→ `Repository.saveLog()` / `saveDeviceStates()` / 规则触发计数落库 → `@Trace` 字段更新 → 设备卡与轨迹弹层刷新。

---

## 🧱 技术栈

| 类别 | 技术 / 组件 | 版本 | 用途 |
|---|---|---|---|
| 开发工具 | DevEco Studio | 26.0.1.450 | 工程创建、预览、构建、调试 |
| SDK | HarmonyOS SDK | API 26（`targetSdkVersion 26.0.1`，`compatibleSdkVersion 6.1.0(23)`） | Stage 模型应用开发 |
| 开发语言 | ArkTS（严格模式） | API 26 工具链 | 类型安全、无 `any`、无动态属性 |
| UI 框架 | ArkUI 声明式开发 | API 26 | 组件化页面、自定义布局 |
| 状态管理 | **状态管理 V2**：`@ObservedV2` / `@Trace` / `@ComponentV2` / `@Local` / `@Param` / `@Event` / `@Monitor` | API 12+ 引入、API 26 可用 | 全局单一状态源与细粒度刷新 |
| 路由 | `Navigation` + `NavPathStack` + `NavDestination` | API 26 | 单入口 + 规则编辑全屏页 |
| 绘制 | `Canvas` / `CanvasRenderingContext2D` | API 26 | 舒适度环、动态弧线 |
| 数据持久化 | `@kit.ArkData`：`relationalStore`（RDB / SQLite）、`preferences` | API 26 | 结构化数据与轻量偏好 |
| 测试 | `@ohos/hypium` | 1.0.29 | 13 条单元测试（正常 / 边界 / 异常） |
| 构建 | Hvigor（DevEco 内置） | 26.0.1 | `assembleHap` 构建产物 |
| 图标 | `ic_*.svg` 24×24 线性图标 | 自绘 | `Image().fillColor()` 主题着色 |

> 关于「为什么选择 ArkUI 状态管理 V2」等资料分析，见需求说明书第 4 章与个人报告；版本依据为 HarmonyOS 官方开发者文档与 DevEco Studio 26.0.1.450 的 SDK 声明。

---

## 📁 目录结构

```text
WQNZ/
├─ AppScope/app.json5                    # bundleName=com.qiju.habitat，应用名「栖居」
├─ build-profile.json5                   # targetSdkVersion 26.0.1
├─ hvigorfile.ts / hvigor/               # 构建配置
├─ entry/
│  ├─ build-profile.json5                # default / ohosTest 两个 target
│  └─ src/
│     ├─ main/
│     │  ├─ module.json5                 # 入口 Ability、pages 配置
│     │  ├─ ets/
│     │  │  ├─ common/
│     │  │  │  ├─ Theme.ets              # 深/浅色令牌、间距、圆角、字号、动效
│     │  │  │  └─ Formatters.ets         # 设备/条件/动作/时间/舒适度文案
│     │  │  ├─ model/                    # 6 个领域模型 + JSON 序列化
│     │  │  │  ├─ Device.ets  Env.ets  Rule.ets
│     │  │  │  ├─ Log.ets  Scenario.ets  Settings.ets
│     │  │  ├─ core/                     # 纯逻辑（无 UI / DB 依赖）
│     │  │  │  ├─ RuleEngine.ets         # 条件判定、排序、执行、冲突裁决
│     │  │  │  ├─ RuleValidator.ets      # 校验、规范化、冲突预检
│     │  │  │  ├─ Metrics.ets            # 舒适度评分与等级
│     │  │  │  └─ SeedData.ets           # 5 设备 / 5 规则 / 4 场景种子
│     │  │  ├─ data/                     # 持久化
│     │  │  │  ├─ Database.ets           # qiju.db v1，4 表、事务、日志裁剪
│     │  │  │  ├─ PreferenceStore.ets    # qiju_prefs 6 键
│     │  │  │  └─ Repository.ets         # 统一门面、异常降级
│     │  │  ├─ viewmodel/AppStore.ets    # @ObservedV2 全局状态
│     │  │  ├─ pages/                    # Index.ets、RuleEditorPage.ets
│     │  │  ├─ view/                     # Home / Rules / Scenario / Logs / About
│     │  │  ├─ components/               # 玻璃卡、舒适度环、设备卡、轨迹弹层等
│     │  │  └─ entryability/EntryAbility.ets
│     │  └─ resources/base/              # 图标 SVG、字符串、颜色、启动图
│     ├─ ohosTest/ets/test/              # Hypium 13 条用例
│     └─ test/                           # 本地单元测试入口
├─ docs/
│  ├─ assets/logo.png                    # 品牌 logo（512×512，透明底）
│  ├─ diagrams/                          # 架构图 / 业务流程图 / 数据流图
│  ├─ screenshots/                       # 运行截图 01–14
│  └─ 需求说明书-栖居-智能宿舍联动实验室.docx
└─ README.md
```

---

## 🚀 快速开始

### 环境要求

| 项 | 要求 |
|---|---|
| 操作系统 | Windows 10/11 x64（macOS 亦可，工程本身跨平台） |
| IDE | **DevEco Studio 26.0.1.450** |
| SDK | **HarmonyOS SDK API 26**（工程 `targetSdkVersion 26.0.1`） |
| 运行设备 | HarmonyOS 模拟器 **7.0.0.107（API 26）** 或 HarmonyOS 真机 |
| 测试框架 | `@ohos/hypium 1.0.29`（工程已声明，无需单独安装） |
| 其它 | 无需后端服务、无需真实硬件、无需云平台；模拟器可安装未签名 HAP |

### 1. 获取代码

```bash
git clone https://github.com/1556451067-a11y/wangqi.git
cd wangqi
```

### 2. 用 DevEco Studio 打开并同步

1. DevEco Studio → **File → Open** → 选择仓库根目录；
2. 等待 **hvigor Sync** 完成（首次会下载/校验 `@ohos/hypium`、`@ohos/hamock` 依赖）；
3. 若提示 SDK 缺失：**File → Settings → SDK** 选择 API 26 SDK 后重新 Sync。

### 3. 运行

1. 启动 HarmonyOS 模拟器（API 26）或连接真机；
2. 顶部运行配置选择 **entry → default**，点击 **Run ▶**；
3. 首次启动自动建表并播种默认数据（5 设备 / 5 规则 / 4 场景），可直接体验「立即联动」。

### 4. 命令行构建 HAP

```bash
# 在仓库根目录（DevEco 自带 hvigor 已就绪时）
hvigorw --mode module -p module=entry@default -p product=default assembleHap --no-daemon
```

等价的纯命令行方式（按本机 DevEco 安装路径调整）：

```powershell
$env:DEVECO_SDK_HOME = 'D:\DevEco Studio\sdk'
& 'D:\DevEco Studio\tools\node\node.exe' 'D:\DevEco Studio\tools\hvigor\bin\hvigorw.js' `
  --mode module -p module=entry@default -p product=default assembleHap --no-daemon
```

构建产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`。

```powershell
# 安装并启动（hdc 位于 SDK 的 toolchains 目录）
hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap
hdc shell aa start -a EntryAbility -b com.qiju.habitat
```

### 5. 常用操作速览

| 想做什么 | 操作路径 |
|---|---|
| 体验一次联动 | 控制台 → 拖动环境滑杆 → 点「立即联动」→ 查看执行轨迹 |
| 复现冲突裁决 | 载入场景「深夜闷热」（29.5℃ / 78%）→ 立即联动 → 观察「闷热除湿 P9」覆盖「高温降温 P8」 |
| 新建规则 | 规则中心 → 新建规则 → 配置条件/动作/优先级 → 保存（含冲突预检） |
| 查看历史 | 底部导航「日志」→ 筛选「含冲突」→ 展开详情 |
| 验证持久化 | 完成联动后从最近任务列表**杀掉进程** → 重新打开 → 规则触发次数、设备状态、日志、主题均恢复 |
| 恢复默认数据 | 关于/设置 → 危险区「重置全部数据」→ 确认（清库并重新播种） |

---

## 🧪 单元测试

测试代码位于 `entry/src/ohosTest/ets/test/`，基于 `@ohos/hypium 1.0.29`，共 **13 条**用例（正常 6 / 边界 4 / 异常 3），全部只依赖纯逻辑与序列化，不依赖 UIAbility Context：

| # | 文件 | 用例名称 | 类型 | 输入 | 期望 |
|---|---|---|---|---|---|
| 1 | `RuleEngine.test` | 单条件高温触发空调 | 正常 | 温度 29、规则 1 | 命中，AC 开 24℃ |
| 2 | `RuleEngine.test` | 双条件除湿规则 | 正常 | 温度 26 / 湿度 72、规则 2 | 命中，AC 开 25℃ DRY |
| 3 | `RuleEngine.test` | 双条件缺一不命中 | 边界 | 温度 26 / 湿度 69 | 不命中 |
| 4 | `RuleEngine.test` | 阈值相等按 ≥ 命中 | 边界 | 温度 28.0 vs 27.99 | 命中 / 不命中 |
| 5 | `RuleEngine.test` | 同属性冲突高优先级胜 | 正常 | 规则 1 + 2 同触发 | 冲突 2（目标温度 24→25、模式 制冷→除湿），目标温度最终 25℃ |
| 6 | `RuleEngine.test` | 同优先级按创建时间裁决 | 边界 | 两规则 P8、不同 `createdAt` | 早创建者胜 |
| 7 | `RuleEngine.test` | 非法动作被跳过 | 异常 | 动作指向不存在设备 | `skipped` 1 条，不崩溃 |
| 8 | `RuleEngine.test` | 越界值被钳制 | 边界 | 亮度 120 / 目标温度 10 | 100 / 16 |
| 9 | `Validator.test` | 空名称 / 空动作 / 空条件拒绝 | 异常 | 非法 `Rule` | `ok=false`，`errors≥1` |
| 10 | `Validator.test` | 优先级与名称规范化 | 正常 | `priority=99`、名称含空格 | 10、trim |
| 11 | `Metrics.test` | 舒适度评分与等级 | 正常 | 理想环境 | `score≥85`、等级「优」 |
| 12 | `Persistence.test` | 序列化往返与仓储恢复 | 正常 | `Rule → JSON → Rule` | 字段完全一致 |
| 13 | `Persistence.test` | 空库 / 坏 JSON 不崩溃 | 异常 | `''` / `'{bad}'` | 返回安全默认 / 捕获异常 |

**运行方式**：

```bash
# 1) 构建测试 HAP
hvigorw --mode module -p module=entry@ohosTest -p product=default assembleHap --no-daemon

# 2) 安装测试包并发起测试（产物名以构建输出为准）
hdc install -r entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap
hdc shell aa test -b com.qiju.habitat -m entry_test -s unittest OpenHarmonyTestRunner
```

也可在 DevEco Studio 中右键 `entry/src/ohosTest` → **Run Tests**。预期结果：13/13 通过（运行截图见 `docs/screenshots/13_test_run.jpeg`）。

**覆盖设计**：正常路径验证「触发 → 执行 → 冲突裁决」主链路；边界覆盖阈值相等、双条件缺一、同优先级并列、取值越界；异常覆盖非法动作、非法规则、空数据/坏 JSON，对应需求说明书第 9 章与 SPEC 第 8 节。

---

## 🎨 设计语言

设计基调：**HarmonyOS 原生深色 + 青绿能量色 + 玻璃拟态**。所有页面统一使用 `common/Theme.ets` 令牌（`Palette` / `AppTheme` / `Space` / `Radius` / `FontS` / `Motion`），禁止硬编码色值、圆角与字号。

**核心色板（深色默认）**

| 令牌 | 值 | 用途 |
|---|---|---|
| `bgTop` / `bgBottom` | `#050A13` / `#0B1424` | 页面背景线性渐变（angle 160） |
| `surface` / `surfaceStrong` | `rgba(255,255,255,0.055)` / `0.10` | 玻璃卡底色 / 强调卡片 |
| `stroke` / `strokeStrong` | `rgba(255,255,255,0.10)` / `0.20` | 1px 描边 / 选中描边 |
| `textPrimary` / `textSecondary` / `textTertiary` | `#F2F6FF` / 0.66 / 0.42 | 主 / 次 / 辅助文字 |
| `primary` / `primarySoft` | `#35E0C8` / `rgba(53,224,200,0.14)` | 能量青绿主色 |
| `secondary` | `#7C8CFF` | 蓝紫次色 |
| `warning` / `danger` / `success` | `#FFB55C` / `#FF6B81` / `#4ADE80` | 冲突警告 / 错误 / 成功 |

浅色主题提供整套对应值（背景 `#F4F7FC → #E7EDF8`、卡片 `rgba(255,255,255,0.78)` 等），通过 `AppTheme.of(themeMode)` 获取，切换时全页即时更新。

**字号 / 间距 / 圆角 / 动效**：display 34、h1 26、h2 20、h3 17、body 15、caption 13、micro 11（vp）；间距阶梯 4/8/12/16/20/24/32，页面水平边距 20vp；圆角 hero 28 / card 22 / chip 14 / input 16 / button 18；动效 180ms（开关）、280ms（页面进入）、700ms（舒适度环）、90ms（轨迹分步）。触控目标 ≥44vp，列表点击态 scale 0.97。

**图标**：`resources/base/media/ic_*.svg`（24×24 线性图标，`stroke=currentColor`，由 `Image().fillColor()` 按主题着色）。

---

## 💾 数据持久化

### RDB：`qiju.db`（`SecurityLevel.S1`，version 1，4 张表）

| 表 | 主键 | 作用 | 关键字段 |
|---|---|---|---|
| `rule` | `id` | 规则持久化 | name、enabled、priority、match_mode、conditions(JSON)、actions(JSON)、created_at、updated_at、last_triggered_at、trigger_count |
| `device_state` | `device_id` | 设备状态持久化 | type、name、power、brightness、color_temp、target_temp、ac_mode、open_percent、level、updated_at |
| `trigger_log` | `id` | 执行日志 | ts、source、scenario_name、env(JSON)、matched_rule_ids(JSON)、matched_rule_names(JSON)、actions(JSON)、changes(JSON)、conflicts(JSON)、trigger_count |
| `scenario` | `id` | 预设/自定义场景 | name、description、icon、env(JSON)、is_preset、created_at |

- 首次启动 `Database.init()` 幂等建表，并按 `seed_version` 播种；日志插入后按时间清理，**保留最近 200 条**；
- 规则保存 + 日志写入使用事务（`beginTransaction / commit / rollback`），失败回滚；
- 所有 RDB 异常在 `Repository` 层被捕获，返回安全默认值并设置 `lastError`，不把异常抛到 UI。

### Preferences：`qiju_prefs`（6 个键）

| 键 | 类型 | 含义 |
|---|---|---|
| `theme_mode` | string | `dark` / `light` |
| `launch_count` | number | 启动次数（关于页统计） |
| `seed_version` | number | 种子数据版本（当前 1，用于幂等播种） |
| `last_env` | string(JSON) | 最近一次环境快照 |
| `last_scenario_id` | string | 最近载入的场景 |
| `last_saved_at` | number | 最近保存时间戳 |

### 恢复与降级

1. 冷启动 → `EntryAbility.onWindowStageCreate` → `AppStore.init(context)`；
2. `Database.init()` 建表 / 播种 → `Repository` 读取规则、设备、日志、场景、偏好；
3. 若 RDB 打开失败或数据损坏：捕获异常 → 内存数据兜底 → 顶部错误条提示，页面照常渲染；
4. 杀进程重启后：规则（含触发次数与最后触发时间）、设备状态、日志、主题、最近环境均恢复。

---

## 📝 提交记录

仓库提交按「工程 → 模型 → 引擎 → 持久化 → 状态 → UI → 测试 → 文档 → 修复」分阶段真实提交，每个提交只包含对应文件，提交作者为 `1556451067-a11y <366519226+1556451067-a11y@users.noreply.github.com>`：

| # | Commit | 提交说明 | 主要内容 |
|---|---|---|---|
| 1 | `407feca` | `chore: 初始化鸿蒙工程与视觉设计令牌` | 工程骨架、Theme/Formatters、模型、37 个 SVG 图标 |
| 2 | `8ff1256` | `feat(model): 建立设备、环境、规则与日志数据模型` | Device / Env / Rule / Log / Scenario / Settings |
| 3 | `521a116` | `feat(engine): 实现规则匹配、优先级排序与冲突裁决引擎` | RuleEngine.execute 核心执行链路 |
| 4 | `7e586a8` | `feat(engine): 增加规则校验、舒适度评分与种子数据` | RuleValidator / Metrics / SeedData |
| 5 | `50d14ab` | `feat(data): 接入关系型数据库与 Preferences 持久化` | Database / PreferenceStore / Repository |
| 6 | `399eecf` | `feat(store): 实现 ArkUI V2 全局状态与联动执行编排` | AppStore（`@ObservedV2` / `@Trace`） |
| 7 | `42ef6bc` | `feat(ui): 搭建玻璃拟态基础组件与视觉令牌` | 12 个基础组件与 UiHelpers |
| 8 | `39d2ffe` | `feat(ui): 实现规则中心与规则编辑器（冲突预检）` | RulesView、RuleEditorPage、RuleCard |
| 9 | `6408401` | `feat(ui): 实现控制台、设备控制、场景演练与执行日志` | Home/Scenario/Logs/About、DeviceSheet、TraceSheet |
| 10 | `ebc05b1` | `style: 适配沉浸式系统栏、主题切换与设备卡片排版` | EntryAbility、module.json5、图标、Formatters |
| 11 | `09d6f6a` | `test: 补充 13 条规则引擎/校验/持久化单元测试` | ohosTest 13 条 Hypium 用例（8+2+1+2） |
| 12 | `43fde75` | `docs: README、需求说明书、架构图与运行截图` | 文档、架构图、14 张运行截图 |
| 13 | `d064621` | `fix: 修正规则冲突计数与文档口径，补充工程脚手架` | 同值不冲突修复、文档口径、mock 配置 |

> 后续还有 3 次提交用于收尾：「浅色主题层次、场景摘要、日志列表与 Hero 等级色」视觉打磨、最终截图/报告归档、演示视频与推送说明；完整哈希以 `git log --oneline --graph` 为准。GitHub 账号 **1556451067-a11y**，仓库：<https://github.com/1556451067-a11y/wangqi>。

> 提交哈希以仓库实际历史为准，可通过 `git log --oneline --graph` 核验；GitHub 账号 **1556451067-a11y**，仓库：<https://github.com/1556451067-a11y/wangqi>。

---

## 📚 文档与素材

| 文档 / 素材 | 路径 | 说明 |
|---|---|---|
| 软件需求说明书 | [`docs/需求说明书-栖居-智能宿舍联动实验室.docx`](docs/需求说明书-栖居-智能宿舍联动实验室.docx) | 封面 + 目录 + 10 章：背景、用户场景、功能/非功能需求、模块划分、数据模型、接口定义、分工、测试计划、验收方式 |
| 系统架构图 | `docs/diagrams/architecture.png` | 五层架构与数据流 |
| 业务流程图 | `docs/diagrams/flow.png` | 建规则 → 校验 → 联动 → 冲突 → 日志 |
| 数据流图 | `docs/diagrams/dataflow.png` | RDB / Preferences 与冷启动恢复链路 |
| 运行截图 | `docs/screenshots/01–14*.jpeg` | 见[界面预览](#-界面预览) |
| 品牌 logo | `docs/assets/logo.png` | 512×512 透明底，白色/青色房子 + 星光 |
| 单元测试日志 | `docs/evidence/test_run.log` | hdc + aa test 原始输出：Tests run: 13, Pass: 13 |
| 测试结果图 | `docs/figures/fig5_1.png` | 13 条 Hypium 用例执行结果渲染图 |
| 期末个人报告 | `docs/期末大作业报告-20230313208-刘保罗.docx` | 42 页，按课程模板撰写（第 1–6 章 + 参考资料） |
| 运行演示视频 | docs/demo/qiju-demo.mp4 | 模拟器真实操作：首页 → 场景演练 → 轨迹与冲突 → 日志 → 主题切换 → 规则编辑 |
| 推送说明 | docs/如何推送到GitHub.md | 远程配置、Token 推送与交付核验清单 |

---

## ❓ 常见问题 FAQ

**Q1：环境数据是真的吗？需要真实硬件吗？**
不需要。本作品是「联动实验室」：4 项环境指标由滑杆模拟（Mock），规则引擎基于**当前环境快照**真实计算，设备状态也是本地状态模型。课程主题三明确不要求真实硬件或云平台；这样的好处是可以任意构造 29.5℃/78% 等场景来复现冲突裁决。

**Q2：为什么 13 条测试而不是 6 条？**
课程要求「项目至少 6 条有效自动化测试」，本作品按 SPEC 设计 13 条（正常 6 / 边界 4 / 异常 3），覆盖规则引擎、校验器、舒适度评分与序列化持久化四条主线，并保证全部可独立运行、不依赖设备。

**Q3：为什么 RDB 是 4 张表？**
数据模型共 6 个领域类，但只有 4 类需要独立建表（规则、设备状态、执行日志、场景）；`EnvMetrics` / `AppSettings` 以 JSON 字段或 Preferences 键存储，`Comparator` / `RuleAction` 随规则以 JSON 列存储，避免过度拆表。完整字段与源码一一对应，见需求说明书第 6 章。

**Q4：为什么用 ArkUI 状态管理 V2，而不是 V1？**
V2 的 `@ObservedV2` / `@Trace` 支持对**类实例字段**的细粒度观测，`@ComponentV2` + `@Param` / `@Event` 的数据流更明确，适合 `AppStore` 这种单一状态源 + 多个页面共享的场景；V1 的 `@State` / `@Observed` 在深层对象变更时容易出现刷新不可控。局限是 V2 要求组件避免混用 V1 装饰器，且部分旧 API 示例需改写，本工程通过统一的 `store` 传递规避。

**Q5：杀进程后数据真的会恢复吗？怎么验证？**
会。规则、设备状态、日志、场景写入 RDB（`qiju.db`），主题/最近环境/启动次数写入 Preferences（`qiju_prefs`）。验证方法：完成一次联动 → 从最近任务列表杀掉应用 → 重新打开 → 关于页查看统计与最近保存时间、规则卡查看触发次数、日志页查看历史记录，并与 `docs/screenshots/11_persistence_before.jpeg` / `12_persistence_after.jpeg` 对照。

**Q6：如何恢复默认数据？**
关于/设置 → 危险区「重置全部数据」→ 确认弹窗 → `Repository.resetAll()` 清空规则/设备/日志/场景并重新播种（5 设备 / 5 规则 / 4 场景），同时重置 Preferences 中的种子版本。

**Q7：启动后顶部出现错误条怎么办？**
说明 RDB 打开失败或数据损坏，应用已降级为内存数据（页面仍可正常渲染与操作）。可检查设备存储空间或通过「重置全部数据」重建数据库；异常会被捕获并记录在 `Repository.lastError`，不会导致崩溃。

**Q8：为什么模拟器可以直接装未签名 HAP？**
DevEco Studio 的模拟器默认允许安装本地 debug/未签名 HAP；真机安装需要配置签名（Project Structure → Signing Configs → 自动签名）后重新构建。

---

## 👤 团队分工与贡献

本项目为**独立完成**，无小组成员；选题、需求、设计、编码、测试、文档与交付均由本人承担：

| 工作项 | 内容 | 负责人 |
|---|---|---|
| 需求与设计 | 选题分析、需求说明书、视觉设计系统、信息架构 | 刘保罗（20230313208） |
| 数据模型 | 6 个领域类 + JSON 序列化 + 属性兼容表 | 刘保罗 |
| 业务核心 | RuleEngine / RuleValidator / Metrics / SeedData | 刘保罗 |
| 持久化 | RDB 4 表、Preferences 6 键、事务与异常降级 | 刘保罗 |
| 状态层 | AppStore（ArkUI 状态管理 V2）与联动编排 | 刘保罗 |
| 界面实现 | 5 页面 + 15 组件、深浅主题、动效与反馈 | 刘保罗 |
| 测试 | 13 条 Hypium 用例（正常/边界/异常） | 刘保罗 |
| 交付 | README、需求说明书、截图、架构图、录屏、Git 提交 | 刘保罗 |

- **GitHub 账号**：`1556451067-a11y`
- **仓库地址**：<https://github.com/1556451067-a11y/wangqi>
- 课程：《鸿蒙高级应用开发工程师认证》期末大作业 · 信息工程学院 · 物联网工程（华为班）23物联2 · 指导教师：王旗

---

## 📄 License

本项目基于 **MIT License** 开源，可自由学习、修改与分发，保留版权声明即可。

```text
MIT License

Copyright (c) 2026 刘保罗 (Liu Baoluo) · 1556451067-a11y

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

<div align="center">
  <sub>栖居 QIJU · 智能宿舍联动实验室 · 把条件变成动作，把动作变成可回溯的证据。</sub>
</div>
