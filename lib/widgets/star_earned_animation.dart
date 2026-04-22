import 'package:flutter/material.dart';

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
  late Animation<double> _opacityAnimation;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // 缩放动画 - 从小到大
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.3, curve: Curves.easeOutBack),
      ),
    );

    // 透明度过渡
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.2),
      ),
    );

    // 弹跳动画
    _bounceAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.6, curve: Curves.elasticOut),
      ),
    );

    // 启动动画
    _controller.forward();

    // 动画完成后自动关闭
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 800), () {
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

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _opacityAnimation.value,
            child: Transform.scale(
              scale: _scaleAnimation.value * (1.0 + _bounceAnimation.value * 0.1),
              child: child,
            ),
          );
        },
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 星星图标
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 400 + index * 150),
                        curve: Curves.elasticOut,
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: value,
                            child: child,
                          );
                        },
                        child: Icon(
                          index < widget.stars ? Icons.star : Icons.star_border,
                          color: index < widget.stars ? Colors.amber : Colors.grey.shade300,
                          size: 50,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),

                // 恭喜文字
                Text(
                  _getTitleText(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 8),

                // 描述文字
                Text(
                  _getSubtitleText(),
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getTitleText() {
    switch (widget.stars) {
      case 3:
        return '太棒了！';
      case 2:
        return '做得不错！';
      case 1:
        return '继续加油！';
      default:
        return '练习完成！';
    }
  }

  String _getSubtitleText() {
    switch (widget.stars) {
      case 3:
        return '完美发音！你获得了 3 颗星星！';
      case 2:
        return '发音很棒！你获得了 2 颗星星！';
      case 1:
        return '继续练习，获得更多星星！';
      default:
        return '多加练习，争取获得星星！';
    }
  }
}
