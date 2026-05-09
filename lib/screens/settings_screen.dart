import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/models/app_settings.dart';
import 'package:children_english_learner/theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final settings = appProvider.settings;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('设置'),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回',
          onPressed: () => context.go('/home'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 用户资料卡片
          _buildUserProfileCard(settings, appProvider),
          const SizedBox(height: 16),

          // 音频设置
          _buildSectionTitle('音频设置'),
          _buildSwitchTile(
            icon: Icons.play_circle_fill,
            title: '自动播放标准发音',
            subtitle: '进入句子时自动播放标准发音',
            value: settings.autoPlayEnabled,
            onChanged: (value) {
              appProvider.updateSettings(settings.copyWith(autoPlayEnabled: value));
            },
          ),
          _buildSwitchTile(
            icon: Icons.volume_up,
            title: '播放录音反馈',
            subtitle: '录音完成后自动播放录音',
            value: settings.playbackFeedbackEnabled,
            onChanged: (value) {
              appProvider.updateSettings(settings.copyWith(playbackFeedbackEnabled: value));
            },
          ),
          _buildVolumeSlider(settings, appProvider),
          const SizedBox(height: 16),

          // 评估设置
          _buildSectionTitle('发音评估'),
          _buildAssessmentProviderTile(settings, appProvider),
          _buildAssessmentStandardTile(settings, appProvider),
          _buildLanguageTile(settings, appProvider),
          const SizedBox(height: 16),

          // 提醒设置
          _buildSectionTitle('学习提醒'),
          _buildDailyReminderTile(settings, appProvider),
          const SizedBox(height: 16),

          // 外观设置
          _buildSectionTitle('外观设置'),
          _buildSwitchTile(
            icon: Icons.dark_mode,
            title: '深色模式',
            subtitle: '切换应用主题配色',
            value: settings.darkModeEnabled,
            onChanged: (value) {
              appProvider.updateSettings(settings.copyWith(darkModeEnabled: value));
            },
          ),
          const SizedBox(height: 24),

          // 关于
          _buildSectionTitle('关于'),
          const _AboutTile(),
          const SizedBox(height: 24),

          // 开发者选项
          _buildSectionTitle('开发者选项'),
          _buildReimportButton(appProvider),
        ],
      ),
    );
  }

  Widget _buildReimportButton(AppProvider appProvider) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: const Icon(Icons.refresh, color: Colors.orange),
        title: const Text(
          '重新导入句子数据',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          '更新翻译后使用此功能',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        onTap: () => _handleReimport(appProvider),
      ),
    );
  }

  Future<void> _handleReimport(AppProvider appProvider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认重新导入'),
        content: const Text('此操作会清空数据库并重新导入所有句子数据，学习进度不会丢失。是否继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      try {
        final count = await appProvider.reimportAllSentences();
        messenger.showSnackBar(
          SnackBar(content: Text('成功导入 $count 个句子')),
        );
      } on Exception catch (e) {
        messenger.showSnackBar(
          SnackBar(content: Text('导入失败: $e')),
        );
      }
    }
  }

  Widget _buildUserProfileCard(AppSettings settings, AppProvider appProvider) {
    final avatarColors = [
      AppTheme.primary,
      Colors.blue,
      Colors.purple,
      Colors.orange,
      Colors.red,
      Colors.teal,
    ];
    final avatarColor = avatarColors[settings.avatarColorSeed % avatarColors.length];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _showAvatarColorPicker(settings, appProvider),
            child: CircleAvatar(
              radius: 40,
              backgroundColor: avatarColor,
              child: Text(
                settings.userName.isNotEmpty ? settings.userName[0] : '?',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => _showNameEditor(settings, appProvider),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  settings.userName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.edit, size: 18, color: AppTheme.primary),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FutureBuilder<Map<String, dynamic>>(
            future: appProvider.getProgressStats(),
            builder: (context, snapshot) {
              final totalStars = snapshot.data?['totalStars'] as int? ?? 0;
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '已收集 $totalStars 颗星星',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryDark,
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Theme(
        data: ThemeData(
          switchTheme: SwitchThemeData(
            thumbColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppTheme.primary;
              }
              return null;
            }),
            trackColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppTheme.primary.withValues(alpha: 0.5);
              }
              return null;
            }),
          ),
        ),
        child: SwitchListTile(
          secondary: Icon(icon, color: AppTheme.primary),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          subtitle: Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildVolumeSlider(AppSettings settings, AppProvider appProvider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.volume_down, color: AppTheme.primary),
              const SizedBox(width: 12),
              const Text(
                '音量',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              Text(
                '${(settings.volume * 100).round()}%',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: AppTheme.primary,
              thumbColor: AppTheme.primary,
              overlayColor: AppTheme.primary.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: settings.volume,
              min: 0.0,
              max: 1.0,
              divisions: 10,
              onChanged: (value) {
                appProvider.updateSettings(settings.copyWith(volume: value));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssessmentProviderTile(AppSettings settings, AppProvider appProvider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: const Icon(Icons.record_voice_over, color: AppTheme.primary),
        title: const Text(
          '评估服务',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          _getProviderDescription(settings.assessmentProvider),
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        trailing: DropdownButton<String>(
          value: settings.assessmentProvider,
          underline: const SizedBox(),
          onChanged: (value) {
            if (value != null) {
              appProvider.updateSettings(settings.copyWith(assessmentProvider: value));
            }
          },
          items: const [
            DropdownMenuItem(value: 'azure', child: Text('Azure')),
            DropdownMenuItem(value: 'tencent', child: Text('腾讯云')),
            DropdownMenuItem(value: 'local', child: Text('本地')),
          ],
        ),
      ),
    );
  }

  String _getProviderDescription(String provider) {
    switch (provider) {
      case 'azure':
        return '网络评估，准确率高，需要联网';
      case 'tencent':
        return '腾讯云智聆，儿童发音优化，支持弱网';
      case 'local':
        return '本地评估，无需联网，鼓励式评分';
      default:
        return '云端评估';
    }
  }

  Widget _buildAssessmentStandardTile(AppSettings settings, AppProvider appProvider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: const Icon(Icons.speed, color: AppTheme.primary),
        title: const Text(
          '评分标准',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          _getStandardDescription(settings.assessmentStandard),
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        trailing: DropdownButton<String>(
          value: settings.assessmentStandard,
          underline: const SizedBox(),
          onChanged: (value) {
            if (value != null) {
              appProvider.updateSettings(settings.copyWith(assessmentStandard: value));
            }
          },
          items: const [
            DropdownMenuItem(value: 'strict', child: Text('严格')),
            DropdownMenuItem(value: 'standard', child: Text('标准')),
            DropdownMenuItem(value: 'lenient', child: Text('宽松')),
          ],
        ),
      ),
    );
  }

  String _getStandardDescription(String standard) {
    switch (standard) {
      case 'strict':
        return '高分要求，发音必须非常准确';
      case 'standard':
        return '平衡模式，合理的要求';
      case 'lenient':
        return '鼓励模式，更容易获得高分';
      default:
        return '标准评分';
    }
  }

  Widget _buildLanguageTile(AppSettings settings, AppProvider appProvider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: const Icon(Icons.language, color: AppTheme.primary),
        title: const Text(
          '语言设置',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          _getLanguageDescription(settings.language),
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        trailing: DropdownButton<String>(
          value: settings.language,
          underline: const SizedBox(),
          onChanged: (value) {
            if (value != null) {
              appProvider.updateSettings(settings.copyWith(language: value));
            }
          },
          items: const [
            DropdownMenuItem(value: 'en', child: Text('英语')),
            DropdownMenuItem(value: 'zh', child: Text('中文')),
            DropdownMenuItem(value: 'bilingual', child: Text('双语')),
          ],
        ),
      ),
    );
  }

  String _getLanguageDescription(String language) {
    switch (language) {
      case 'en':
        return '全程使用英语';
      case 'zh':
        return '全程使用中文';
      case 'bilingual':
        return '英语句子配中文翻译';
      default:
        return '双语模式';
    }
  }

  Widget _buildDailyReminderTile(AppSettings settings, AppProvider appProvider) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.notifications, color: AppTheme.primary),
            title: const Text(
              '每日学习提醒',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              settings.dailyReminderEnabled
                  ? '每天 ${settings.reminderHour.toString().padLeft(2, '0')}:${settings.reminderMinute.toString().padLeft(2, '0')} 提醒'
                  : '未开启',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            value: settings.dailyReminderEnabled,
            onChanged: (value) {
              appProvider.updateSettings(settings.copyWith(dailyReminderEnabled: value));
            },
          ),
          if (settings.dailyReminderEnabled)
            ListTile(
              leading: const SizedBox(width: 24),
              title: const Text('提醒时间'),
              trailing: TextButton(
                onPressed: () => _selectReminderTime(settings, appProvider),
                child: Text(
                  '${settings.reminderHour.toString().padLeft(2, '0')}:${settings.reminderMinute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _selectReminderTime(AppSettings settings, AppProvider appProvider) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: settings.reminderHour, minute: settings.reminderMinute),
    );
    if (time != null) {
      appProvider.updateSettings(settings.copyWith(
        reminderHour: time.hour,
        reminderMinute: time.minute,
      ));
    }
  }

  void _showNameEditor(AppSettings settings, AppProvider appProvider) {
    _nameController.text = settings.userName;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('修改昵称'),
        content: TextField(
          controller: _nameController,
          autofocus: true,
          maxLength: 10,
          decoration: const InputDecoration(
            hintText: '请输入你的昵称',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              final newName = _nameController.text.trim();
              if (newName.isNotEmpty) {
                appProvider.updateSettings(settings.copyWith(userName: newName));
              }
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showAvatarColorPicker(AppSettings settings, AppProvider appProvider) {
    final avatarColors = [
      AppTheme.primary,
      Colors.blue,
      Colors.purple,
      Colors.orange,
      Colors.red,
      Colors.teal,
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '选择头像颜色',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: avatarColors.length,
              itemBuilder: (context, index) {
                final color = avatarColors[index];
                final isSelected = settings.avatarColorSeed % avatarColors.length == index;
                return GestureDetector(
                  onTap: () {
                    appProvider.updateSettings(settings.copyWith(avatarColorSeed: index));
                    Navigator.pop(context);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(color: Colors.black, width: 3)
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutTile extends StatelessWidget {
  const _AboutTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '儿童英语学习',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(
            '版本 1.0.0',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          SizedBox(height: 8),
          Text(
            '让每个孩子都能快乐地学习英语发音',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
