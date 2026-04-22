# 批量导入句子工具

这个工具可以让你用 Excel/Google Sheets 批量编辑句子，然后一键转换成 `sentences.json` 导入应用。

## 使用步骤

### 1. 编辑 CSV 文件

1. 复制 `sentences_template.csv` 作为基础
2. 在 Excel、Google Sheets 或 Numbers 中打开
3. 按格式填写你的句子

**CSV 列说明：**

| 列 | 必填 | 说明 | 示例 |
|---|:---:|---|---|
| id | 可选 | 句子唯一ID，留空会自动生成 | `animal_001` |
| text | ✅ 必填 | 英文句子 | `The cat is sleeping.` |
| translation_zh | 可选 | 中文翻译 | `小猫正在睡觉。` |
| category | ✅ 必填 | 分类ID，必须和分类一致 | `animals` |
| difficulty | 可选 | 难度 `1=简单 2=中等 3=难`，默认 `1` | `1` |
| keywords | 可选 | 关键词，用逗号分隔 | `cat, sleep, animal` |
| audio_filename | 可选 | MP3 文件名，留空用 `id.mp3` | `animal_001.mp3` |

**已有分类列表：**

| 分类ID | 中文名称 |
|---|---|
| animals | 动物世界 |
| family | 家庭生活 |
| school | 学校生活 |
| food | 食物水果 |
| transport | 交通工具 |
| colors | 颜色形状 |
| daily | 日常生活 |

如果你需要添加新分类，编辑 `csv_to_json.py` 中的 `DEFAULT_CATEGORIES` 列表。

### 2. 放置 MP3 文件

将你的 MP3 文件按分类放入对应文件夹：

```
assets/audio/
├── animals/      # animals 分类 MP3
├── family/       # family 分类 MP3
├── school/       # school 分类 MP3
├── food/         # food 分类 MP3
├── transport/    # transport 分类 MP3
├── colors/       # colors 分类 MP3
└── daily/        # daily 分类 MP3
```

> 文件名和 CSV 中 `audio_filename` 保持一致即可。

### 3. 转换为 JSON

运行 Python 脚本转换：

```bash
cd /path/to/children_english_learner
python scripts/csv_to_json.py scripts/your_sentences.csv
```

示例：
```bash
python scripts/csv_to_json.py scripts/sentences_template.csv
```

脚本会自动生成 `assets/data/sentences.json`。

### 4. 导入到数据库

启动应用，`SentenceRepository` 会自动导入：

- **首次启动 / 数据库为空**：自动从 `assets/data/sentences.json` 导入全部句子
- **已有数据**：启动时跳过，需要重新导入请看下方

### 5. 重新导入（修改数据后）

如果你修改了 CSV 并重新生成了 JSON，需要清空数据库重新导入：

**选项 A：清除应用数据**
- Android：设置 → 应用 → 找到应用 → 存储 → 清除数据
- iOS：卸载重装应用
- Windows/macOS：删除数据库文件

**选项 B：调用 API 重新导入**

在代码中调用：
```dart
final count = await sentenceRepository.reimportAllFromAssets();
print('重新导入完成，共 $count 个句子');
```

## 完整示例

假设你有 100 个句子：

1. 在 Excel 中填好 100 行数据
2. 从 Excel 导出 CSV 到 `scripts/my_sentences.csv`
3. 运行 `python scripts/csv_to_json.py scripts/my_sentences.csv`
4. 得到 `assets/data/sentences.json`
5. 清除应用数据，重新启动，自动导入完成！

## 提示

- 关键词用于搜索，不需要可以留空
- difficulty 默认为 1，不需要可以留空
- audio_filename 默认为 `id.mp3`，不需要可以留空
- id 留空会自动按 `{category}_{编号}` 格式生成
- 脚本会自动检查分类拼写，不一致会发出警告
