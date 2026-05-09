# 项目待办清单 - 口语喵 (Children English Learner)

> 最后更新: 2026-05-07

## 项目概述

已完成基础架构、句子学习流程、游戏化系统（徽章、星星、进度条、宠物）。

## 腾讯云 SOE 语音评测集成 ✅ 新增

**状态**: 开发完成，真机测试中

**问题修复 (2026-05-09)**:
- ⚠️ 问题: 评测结果始终为0，提示"没有检测到发音"
- 原因: `TAIDataSource(true)` 启用内置录音，但实际流程是先录音再评测
- 修复: 改为 `TAIDataSource(false)` + 手动传输音频数据

**集成内容**:
- [x] 腾讯云 SOE SDK (v2.0.9) 添加到 `android/app/libs/`
- [x] `TencentSoePlugin.kt` 原生插件
- [x] `TencentAssessmentService.dart` Flutter 服务
- [x] 设置页面添加腾讯云选项

**使用方式**:
```bash
flutter run -d android \
  --dart-define=TENCENT_APP_ID=xxx \
  --dart-define=TENCENT_SECRET_ID=xxx \
  --dart-define=TENCENT_SECRET_KEY=xxx \
  --dart-define=TENCENT_TOKEN=xxx
```

---

## 待完成 Phase

### Phase 5: 设置和用户管理

**状态**: ✅ 已完成

- [x] 设置页面
  - [x] 音效开关 (开/关)
  - [x] 评分标准选择 (严格/标准/宽松)
  - [x] 语言设置 (英语/双语/自动)
  - [x] 深色模式切换
  - [x] 评估服务选择 (云端/本地)
  - [x] 每日学习提醒时间设置
  - [x] 用户头像颜色选择
  - [x] 昵称修改

- [x] 用户Profile页面
  - [x] 头像和昵称
  - [x] 学习历史统计
  - [x] 总星星数
  - [x] 连续学习天数记录
  - [x] 分类进度详情
  - [x] 徽章预览

- [x] 每日学习提醒
  - [x] 推送通知时间设置
  - [x] 提醒开关

**关联文件**:
- `lib/screens/settings_screen.dart` - ✅ 已更新
- `lib/screens/profile_screen.dart` - ✅ 已创建

---

### Phase 6: 测试和优化

**状态**: 进行中

**测试**:
- [x] 单元测试覆盖率已有基础（10个测试文件）
- [x] PetService 测试 (新建 test/services/pet_service_test.dart)
- [x] Widget 测试 (新建 test/widgets/pet_display_test.dart)
- [ ] AppProvider 测试完善（已有基础测试）
- [ ] DatabaseService 测试
- [ ] 集成测试 (学习流程)

**性能优化**:
- [x] 大数据列表懒加载 (ListView.builder/GridView.builder已使用)
- [ ] 图片/资源预加载
- [ ] 数据库查询优化

**错误处理**:
- [x] 错误边界组件 (ErrorBoundary, ErrorPage)
- [x] 网络异常恢复 (云API失败自动降级到本地评估)
- [x] 离线模式支持（LocalAssessmentService已实现）

---

## 已完成功能清单

### ✅ Phase 1: 基础架构
- GoRouter 路由管理
- Provider 状态管理
- AppProvider 核心状态

### ✅ Phase 2: 主界面和分类选择
- HomeScreen 6分类网格
- CategoryCard 组件
- 分类选择逻辑

### ✅ Phase 3: 句子学习流程
- 音频播放 (AudioService)
- 录音功能
- Azure 语音评估
- 学习进度指示器
- 评估结果展示

### ✅ Phase 4: 游戏化系统
- [x] 徽章系统 (Badge)
- [x] 星星评级 (3星制)
- [x] 动态进度条 (无限滚动模式)
- [x] XP 等级系统
- [x] 宠物模型 (6种宠物)
- [x] 宠物数据库表
- [x] PetService 服务层
- [x] 宠物UI集成 (PetDisplay, PetSelectionGrid, PetSelectionScreen)
- [x] 解锁庆祝动画
- [x] 宠物切换功能

### ✅ Phase 5: 设置和用户管理
- [x] 设置页面
  - [x] 音效开关 (开/关)
  - [x] 评分标准选择 (严格/标准/宽松)
  - [x] 语言设置 (英语/双语/自动)
  - [x] 深色模式切换
  - [x] 评估服务选择 (云端/本地)
  - [x] 每日学习提醒时间设置
  - [x] 用户头像颜色选择
  - [x] 昵称修改

- [x] 用户Profile页面
  - [x] 头像和昵称
  - [x] 学习历史统计
  - [x] 总星星数
  - [x] 连续学习天数记录
  - [x] 分类进度详情
  - [x] 徽章预览

- [x] 每日学习提醒
  - [x] 推送通知时间设置
  - [x] 提醒开关

### ✅ Phase 6: 测试和优化 (部分完成)
- [x] PetService 测试
- [x] Widget 测试 (pet_display)
- [x] 错误边界组件 (ErrorBoundary, ErrorPage)
- [x] 网络异常恢复 (云API失败自动降级)
- [x] 离线模式支持

**关联文件**:
- `lib/screens/settings_screen.dart` - ✅ 已更新
- `lib/screens/profile_screen.dart` - ✅ 已创建

---
## 技术栈

- **Framework**: Flutter
- **State Management**: Provider (ChangeNotifier)
- **Database**: SQLite (sqflite + sqflite_common_ffi)
- **Router**: GoRouter
- **Speech Assessment**: Azure Speech API
- **Audio**: just_audio + record

---

## 项目结构

```
lib/
├── main.dart
├── app.dart
├── models/           # 数据模型
│   ├── sentence.dart
│   ├── badge.dart
│   ├── pet.dart      # ✅ 已完成
│   ├── user_progress.dart
│   └── ...
├── providers/        # 状态管理
│   └── app_provider.dart
├── services/         # 业务逻辑
│   ├── database_service.dart  # SQLite
│   ├── pet_service.dart       # ✅ 已完成
│   ├── audio_service.dart
│   └── speech_assessment_service.dart
├── screens/          # 页面
│   ├── splash_screen.dart
│   ├── home_screen.dart
│   ├── learning_screen.dart
│   ├── progress_screen.dart
│   ├── badges_screen.dart
│   ├── pet_selection_screen.dart  # ✅ 新建
│   └── settings_screen.dart   # 待创建
├── widgets/           # UI组件
│   ├── pet_display.dart       # ✅ 已完成
│   ├── pet_unlock_celebration.dart  # ✅ 新建
│   ├── error_boundary.dart    # ✅ 新建
│   └── ...
└── navigation/
    └── app_router.dart
```

---

## 下一步行动建议

1. **立即**: 完成设置页面（Phase 5）
   - 音效开关
   - 评分标准选择
   - 语言设置
   - 深色模式切换

2. **短期**: 用户Profile页面（Phase 5）

3. **中期**: 完善测试覆盖（Phase 6）

---

## 备注

- 数据库版本: 4 (user_pets 表)
- 用户ID简化为: 'default_user'
- 宠物解锁条件:
  - 猫: 默认
  - 狗: 100颗星
  - 兔子: 14天连续
  - 老鹰: 5个类别满星
  - 独角兽: Lv.5
  - 神龙: Lv.6