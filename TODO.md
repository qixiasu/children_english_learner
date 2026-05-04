# 项目待办清单 - 口语喵 (Children English Learner)

> 最后更新: 2026-05-05

## 项目概述

已完成基础架构、句子学习流程、游戏化系统（徽章、星星、进度条、宠物）。

## 待完成 Phase

### Phase 4: 游戏化系统 - 剩余任务

**状态**: 部分完成（徽章、星星、进度条、宠物模型已完成）

- [ ] 宠物选择页面 - 从 ProgressScreen 或独立页面访问宠物选择
- [ ] HomeScreen 宠物状态显示 - 在首页显示当前活跃宠物和解锁进度
- [ ] 解锁宠物庆祝动画 - 新宠物解锁时的通知/动画
- [ ] 宠物切换功能 - 让用户能在已解锁宠物中选择活跃宠物

**关联文件**:
- `lib/widgets/pet_display.dart` - 已创建 PetDisplay 和 PetSelectionGrid
- `lib/providers/app_provider.dart` - 已集成 petService
- 需要创建: `lib/screens/pet_selection_screen.dart` 或在 HomeScreen 添加宠物入口

---

### Phase 5: 设置和用户管理

**状态**: 未开始

- [ ] 设置页面
  - 音效开关 (开/关)
  - 评分标准选择 (严格/标准/宽松)
  - 语言设置 (英语/双语)
  - 深色模式切换

- [ ] 用户Profile页面
  - 头像和昵称
  - 学习历史统计
  - 总学习时长
  - 连续学习天数记录

- [ ] 每日学习提醒
  - 推送通知时间设置
  - 提醒文案自定义

**关联文件**:
- `lib/screens/settings_screen.dart` - 待创建
- `lib/screens/profile_screen.dart` - 待创建
- `lib/models/app_settings.dart` - 已存在，可扩展

---

### Phase 6: 测试和优化

**状态**: 未开始

**测试**:
- [ ] 单元测试覆盖率提升至 80%
- [ ] AppProvider 测试完善
- [ ] PetService 测试
- [ ] DatabaseService 测试
- [ ] Widget 测试 (关键UI组件)
- [ ] 集成测试 (学习流程)

**性能优化**:
- [ ] 大数据列表懒加载
- [ ] 图片/资源预加载
- [ ] 数据库查询优化

**错误处理**:
- [ ] 错误边界组件
- [ ] 网络异常恢复
- [ ] 离线模式支持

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

### ✅ Phase 4 (部分): 游戏化系统
- [x] 徽章系统 (Badge)
- [x] 星星评级 (3星制)
- [x] 动态进度条 (无限滚动模式)
- [x] XP 等级系统
- [x] 宠物模型 (6种宠物)
- [x] 宠物数据库表
- [x] PetService 服务层
- [ ] 宠物UI集成 (待完成)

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
│   └── settings_screen.dart   # 待创建
├── widgets/           # UI组件
│   ├── pet_display.dart       # ✅ 已完成
│   └── ...
└── navigation/
    └── app_router.dart
```

---

## 下一步行动建议

1. **立即**: 完成宠物UI集成（Phase 4 剩余）
   - 创建宠物选择页面或入口
   - 在 HomeScreen 添加宠物状态显示

2. **短期**: 完成设置和用户管理（Phase 5）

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