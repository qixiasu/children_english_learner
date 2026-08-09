# 内容供应链设计文档

**日期**: 2026-08-09
**阶段**: 阶段 1（打通内容供应链）
**目标用户**: 自家孩子（尚未养成学习习惯）
**核心问题**: 补充内容的成本过高（CSV → Python → 清数据重装），导致内容供给跟不上，直接影响孩子养成每日练习习惯。

## 背景与诊断

### 现状
- 内置 584 句、6 个分类、3 个难度（`daily` 分类在 `constants.dart` 已删除，但 `sentences.json` 仍残留尸体数据）。
- 补充内容流程：编辑 CSV → 运行 `csv_to_json.py` → 生成 `sentences.json` → 清除 App 数据重装才能生效。
- `SentenceRepository` 已具备 `addCustomSentence()` / `reimportAllFromAssets()` 能力，但无 UI 入口。
- 孩子尚未养成习惯，需要持续有新内容吸引每日打开。

### 核心矛盾
现有内容供应链是为"批量生产 + 一次性播种"设计的，不是为"日常增量喂养"设计的。家长每次想加几句话都要跑完整流程并清数据，摩擦过高导致供给中断。

## 范围

### 本期做
1. 新增独立「内容管理」屏幕，支持句子增删改查。
2. 内容管理页内提供「重新导入内置句子」按钮。
3. 清理 `daily` 分类尸体数据。
4. 确认并固化 TTS 兜底播放逻辑（无 MP3 时自动 TTS）。

### 本期不做
- 宠物 / 段位 / 学习计划 / 翻译服务的减法（阶段 2，暂不做）。
- 每日推荐、连胜日历、难度自适应（阶段 3）。
- 编辑 MP3 上传功能（保留 `audioPath` 字段，但本期不提供 UI 上传入口）。
- CSV/批量导入 UI（`csv_to_json.py` 脚本保留，作为批量导入的备选通道）。

## 设计

### 1. 内容管理屏幕（`ContentManagementScreen`）

**路由**: `/content` （新增，加入 `AppRouter`）

**入口**: 
- `HomeScreen` AppBar 增加一个图标按钮（`Icons.library_books`，tooltip「内容管理」）。
- 不放设置页，因为这是高频使用入口，不是一次性设置。

**布局**（自上而下）：
1. **AppBar**
   - 标题「内容管理」
   - 右侧动作：`重新导入` 按钮（`Icons.refresh`），点击弹出二次确认 Dialog（提示「将清空所有自定义句子并恢复内置内容，确定吗？」），确认后调用 `reimportAllFromAssets()` 并刷新列表。
   - 右侧动作：`添加` 按钮（`Icons.add`），进入添加表单。
2. **筛选栏**
   - 分类下拉（全部 / animals / family / school / food / transport / colors）
   - 难度下拉（全部 / 简单 / 中等 / 困难）
   - 搜索框（按文本模糊匹配，复用 `SentenceRepository.searchSentences()`）
3. **句子列表**
   - `ListView.builder`，每行展示：英文文本（单行省略）、中文翻译（灰色小字）、分类标签 + 难度星标。
   - 行尾 `IconButton`（`Icons.edit`）→ 编辑表单。
   - 行尾 `IconButton`（`Icons.delete`）→ 二次确认后删除。
   - 空状态：显示「还没有句子，点击右上角 + 添加」。

### 2. 添加 / 编辑表单（`SentenceFormDialog`，底部弹出的 `ModalBottomSheet`）

**字段**：
| 字段 | 类型 | 必填 | 说明 |
|------|------|:----:|------|
| 英文句子 | 多行文本 | ✅ | 最大 500 字符 |
| 中文翻译 | 单行文本 | ❌ | |
| 分类 | 下拉 | ✅ | 选项来自 `AppConstants.CATEGORIES` |
| 难度 | 分段选择 | ✅ | 简单/中等/困难，默认中等 |
| 关键词 | 单行文本 | ❌ | 逗号分隔，最多 20 个 |
| 音频路径 | 单行文本 | ❌ | 留空则用 TTS，填写则为本地 MP3 路径 |

**行为**：
- 添加：调用 `SentenceRepository.addCustomSentence()`，校验失败在字段下方红字提示。
- 编辑：复用同一表单，预填数据；保存时调用新增的 `updateSentence()` 方法。
- 保存成功后 `dismiss` 弹窗并刷新列表。

### 3. Repository / Database 扩展

**`SentenceRepository` 新增方法**：
- `getAllSentences()` — 返回所有句子（当前 Repository 无此方法，仅有 `getSentencesGroupedByCategory()`；新增一个直接代理 `_databaseService.getAllSentences()` 的方法，供管理页列表使用）。
- `updateSentence({required String id, required String text, String? translationZh, required String category, required int difficulty, List<String> keywords, String? audioPath})` — 更新已有句子。
- `deleteSentence(String id)` — 删除单个句子。
- 修改 `reimportAllFromAssets()`：改为"先加载内置 JSON 到内存 → 清空表 → 批量插入"的安全顺序，避免清空后导入失败导致空库（现有实现是"先清空再导入"，需调整）。

**`DatabaseService` 新增方法**：
- `updateSentence(...)` — `UPDATE sentences SET ... WHERE id = ?`
- `deleteSentence(String id)` — `DELETE FROM sentences WHERE id = ?`
- 同时删除关联的 `user_progress` 记录（外键约束），避免孤儿数据。

**实现约束**：
- 复用现有的 `addCustomSentence()` 校验逻辑（文本非空、≤500 字符、分类非空、关键词 ≤20）。
- 不引入新的抽象层，直接在 Repository 加方法。

### 4. `daily` 分类清理

- `assets/data/sentences.json` 中删除 `daily` 分类的定义和所有 `category: "daily"` 的句子。
- 数据库中已有的 `daily` 句子：在 `reimportAllFromAssets()` 时随清空一起删除，不需要单独迁移逻辑。
- 用户若曾手动添加过 `daily` 句子，删除后丢失——可接受（自家使用场景，无外部用户）。

### 5. TTS 兜底播放确认

**验证点**：在 `LearningScreen` 中，当 `sentence.audioPath` 为空或文件不存在时，`TtsService` 是否自动播放 `sentence.text`。

**预期行为**：
- `audioPath` 为空字符串 `''` → 直接走 TTS。
- `audioPath` 非空但文件不存在 → 回退到 TTS，并在 debug 日志打印警告。
- `audioPath` 非空且文件存在 → 播放本地 MP3。

**本期动作**：阅读 `learning_screen.dart` 的播放逻辑，若已实现兜底则不动；若未实现则补上回退分支。不新增 UI。

## 数据流

```
[内容管理页]
   ├─ 加载 → SentenceRepository.getAllSentences() → DatabaseService → 列表
   ├─ 筛选 → 按分类/难度/搜索字段过滤（Repository 层完成）
   ├─ 添加 → SentenceFormDialog → addCustomSentence() → DB INSERT → 刷新列表
   ├─ 编辑 → SentenceFormDialog → updateSentence() → DB UPDATE → 刷新列表
   ├─ 删除 → 二次确认 → deleteSentence() → DB DELETE → 刷新列表
   └─ 重新导入 → 二次确认 → reimportAllFromAssets() → DB 清空+INSERT → 刷新列表
```

## 错误处理

- 数据库操作失败：`SnackBar` 提示「操作失败，请重试」，列表保持原状。
- 表单校验失败：字段下方红字提示，不关闭弹窗。
- `reimportAllFromAssets()` 失败：`SnackBar` 提示且不清空列表（方法内部已改为"先加载到内存成功 → 再清空 → 再插入"的安全顺序，清空前任何步骤失败都不会破坏现有数据）。

## 测试策略

- **Repository 单元测试**：`updateSentence` / `deleteSentence` 的正常路径和校验失败路径，复用 `sentence_repository_test.dart` 现有 fixture。
- **DatabaseService 测试**：新增 `updateSentence` / `deleteSentence` 测试，验证关联 `user_progress` 一并删除。
- **Widget 测试**：`ContentManagementScreen` 的列表渲染、空状态、添加流程（填表 → 保存 → 列表出现新项）、删除流程（确认 → 列表移除）。
- **不写**：重新导入的集成测试（涉及 asset 加载，成本高收益低，手动验证即可）。

## 验收标准

1. 从 Home 页一键进入内容管理，能看到全部 584 句的列表。
2. 能按分类/难度/搜索词筛选。
3. 能添加新句子，添加后立即可见，重启 App 后仍在。
4. 能编辑已有句子的任意字段，保存后立即反映。
5. 能删除句子，二次确认后从列表消失，重启后不再出现。
6. 「重新导入」能恢复内置内容（用于本地 CSV 改完之后）。
7. `daily` 分类不再出现在任何位置。
8. 无 MP3 的句子在学习页能正常听到 TTS 发音。

## 不做这些（YAGNI 记录）

- **MP3 文件上传 UI**：自家使用，MP3 可直接放 `assets/audio/` 目录或填本地路径，不需要 App 内上传。
- **CSV/Excel 批量导入 UI**：已有 Python 脚本，批量场景用它；App 内逐条添加覆盖日常增量。
- **句子排序/拖拽**：学习页已有难度排序逻辑，管理页不需要。
- **多用户/账号**：单用户场景。
- **云同步**：本地 SQLite 足够。
- **内容审核/敏感词过滤**：自家添加，无需审核。
