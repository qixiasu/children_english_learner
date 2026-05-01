import 'dart:math';
import 'package:flutter/material.dart';
import 'package:children_english_learner/theme/app_theme.dart';

class StarEarnedAnimation extends StatefulWidget {
  const StarEarnedAnimation({
    super.key,
    required this.stars,
    required this.onDismiss,
  });

  final int stars;
  final VoidCallback onDismiss;

  @override
  State<StarEarnedAnimation> createState() => _StarEarnedAnimationState();
}

class _StarEarnedAnimationState extends State<StarEarnedAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _bounceAnimation;
  late Animation<double> _fadeAnimation;

  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // 整体缩放动画 - 从中心弹出
    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.35, curve: Curves.elasticOut),
      ),
    );

    // 弹跳动画
    _bounceAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.6, curve: Curves.bounceOut),
      ),
    );

    // 渐入动画
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.2),
      ),
    );

    // 启动动画
    _controller.forward();

    // 动画完成后自动关闭
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted) {
            widget.onDismiss();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // 生成彩色粒子
  List<Widget> _buildParticles() {
    final colors = [
      _getStarColor(widget.stars),
      _getStarColor(widget.stars).withValues(alpha: 0.8),
      Colors.white,
    ];

    return List.generate(50, (index) {
      final angle = _random.nextDouble() * pi * 2;
      final distance = 80.0 + _random.nextDouble() * 100;
      final delay = 0.3 + _random.nextDouble() * 0.4;
      final size = 6.0 + _random.nextDouble() * 10;
      final color = colors[_random.nextInt(colors.length)];

      return AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = (_controller.value - delay).clamp(0.0, 1.0) / (1.0 - delay);
          final particleScale = Curves.easeOut.transform(progress);
          final opacity = 1.0 - progress;

          return Positioned(
            left: MediaQuery.of(context).size.width / 2 +
                cos(angle) * distance * particleScale,
            top: MediaQuery.of(context).size.height / 2 +
                sin(angle) * distance * particleScale,
            child: Opacity(
              opacity: opacity,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.6),
                      blurRadius: 4,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }

  // 构建星星
  Widget _buildStar(int index) {
    final starDelay = 0.15 * index.toDouble();
    final isEarned = index < widget.stars;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = (_controller.value - starDelay).clamp(0.0, 1.0) / (1.0 - starDelay);
        final scale = Curves.elasticOut.transform(progress);
        final bounce = sin(progress * pi * 3) * 0.2;
        final rotation = sin(progress * pi * 2) * 0.1;

        return Transform.scale(
          scale: scale * (1 + bounce),
          child: Transform.rotate(
            angle: rotation,
            child: SizedBox(
              width: 50,
              height: 50,
              child: Icon(
                isEarned ? Icons.star_rounded : Icons.star_border_rounded,
                color: isEarned ? Colors.amber : Colors.grey.shade300,
                size: 50,
                shadows: isEarned
                    ? [
                        BoxShadow(
                          color: Colors.amber.withValues(alpha: 0.8),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                        BoxShadow(
                          color: Colors.orange.withValues(alpha: 0.4),
                          blurRadius: 40,
                          spreadRadius: 5,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        );
      },
    );
  }

  // 构建奖章/奖杯
  Widget _buildTrophy() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = const Interval(0.0, 0.4, curve: Curves.elasticOut)
            .transform(_controller.value);
        final scale = progress;
        final rotation = sin(progress * pi * 2) * 0.1;

        return Transform.scale(
          scale: scale,
          child: Transform.rotate(
            angle: rotation,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.amber.shade200,
                    Colors.amber.shade500,
                    Colors.amber.shade700,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withValues(alpha: 0.5),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Icon(
                _getTrophyIcon(),
                color: Colors.white,
                size: 45,
              ),
            ),
          ),
        );
      },
    );
  }

  IconData _getTrophyIcon() {
    switch (widget.stars) {
      case 3:
        return Icons.emoji_events_rounded;
      case 2:
        return Icons.workspace_premium_rounded;
      case 1:
        return Icons.thumb_up_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  Color _getStarColor(int stars) {
    switch (stars) {
      case 3:
        return Colors.amber;
      case 2:
        return Colors.grey.shade400;
      case 1:
        return Colors.orange.shade300;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // 半透明渐变背景
          AnimatedBuilder(
            animation: _fadeAnimation,
            builder: (context, child) {
              return Opacity(
                opacity: _fadeAnimation.value * 0.85,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.green.shade200,
                        Colors.purple.shade200,
                        Colors.pink.shade200,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // 彩色粒子
          ..._buildParticles(),

          // 主内容
          Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value *
                      (1.0 + _bounceAnimation.value * 0.05),
                  child: child,
                );
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 40),
                padding: const EdgeInsets.fromLTRB(32, 40, 32, 32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(40),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 40,
                      spreadRadius: 5,
                    ),
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.3),
                      blurRadius: 60,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 奖杯/奖章
                    _buildTrophy(),
                    const SizedBox(height: 20),

                    // 恭喜文字
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        final textProgress = const Interval(0.2, 0.5,
                            curve: Curves.easeOut)
                            .transform(_controller.value);
                        return Opacity(
                          opacity: textProgress,
                          child: Transform.translate(
                            offset: Offset(0, 20 * (1 - textProgress)),
                            child: Text(
                              _getTitleText(),
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: _getTitleColor(),
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),

                    // 描述文字
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        final textProgress = const Interval(0.3, 0.6,
                            curve: Curves.easeOut)
                            .transform(_controller.value);
                        return Opacity(
                          opacity: textProgress,
                          child: Transform.translate(
                            offset: Offset(0, 15 * (1 - textProgress)),
                            child: Text(
                              _getSubtitleText(),
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey.shade600,
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // 星星行
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) =>
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: _buildStar(index),
                          ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getTitleColor() {
    switch (widget.stars) {
      case 3:
        return AppTheme.yellow;
      case 2:
        return AppTheme.green;
      case 1:
        return AppTheme.blue;
      default:
        return Colors.grey.shade700;
    }
  }

  String _getTitleText() {
    switch (widget.stars) {
      case 3:
        return '太棒了！🎉';
      case 2:
        return '做得好！🌟';
      case 1:
        return '继续加油！💪';
      default:
        return '完成啦！✨';
    }
  }

  String _getSubtitleText() {
    switch (widget.stars) {
      case 3:
        return '完美发音！你获得了 3 颗星星！\n你真是个英语小天才！';
      case 2:
        return '发音很棒！你获得了 2 颗星星！\n再努力一下就能拿满分啦！';
      case 1:
        return '不错哦！你获得了 1 颗星星！\n多练习几遍会更好！';
      default:
        return '完成练习！继续努力，\n下次一定能获得更多星星！';
    }
  }
}
