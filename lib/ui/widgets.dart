import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 一个可以点的任务方块：没完成是白底虚线框，完成后变成彩色糖果块，
/// 右上角出现小勾。点击时会弹一下。
class TaskTile extends StatefulWidget {
  final String emoji;
  final String title;
  final String? subtitle;
  final bool done;
  final HabitColors colors;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool compact;

  const TaskTile({
    super.key,
    required this.emoji,
    required this.title,
    this.subtitle,
    required this.done,
    required this.colors,
    required this.onTap,
    this.onLongPress,
    this.compact = false,
  });

  @override
  State<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<TaskTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 0.86), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.86, end: 1.08), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.08, end: 1), weight: 30),
  ]).animate(CurvedAnimation(parent: _bounce, curve: Curves.easeOut));

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _bounce.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final done = widget.done;
    final compact = widget.compact;
    final radius = BorderRadius.circular(compact ? 14 : 18);

    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        vertical: compact ? 6 : 10,
        horizontal: compact ? 2 : 6,
      ),
      decoration: BoxDecoration(
        color: done ? c.light : Colors.white,
        borderRadius: radius,
        border: done ? null : Border.all(color: c.light, width: 2.2),
        boxShadow: done
            ? [BoxShadow(color: c.dark, offset: const Offset(0, 4))]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.emoji, style: TextStyle(fontSize: compact ? 20 : 26)),
          const SizedBox(height: 2),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 12 : 14,
              fontWeight: FontWeight.w900,
              color: done ? Colors.white : c.dark,
            ),
          ),
          if (widget.subtitle != null)
            Text(
              widget.subtitle!,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 10 : 11,
                color: done ? Colors.white.withValues(alpha: 0.9) : c.dark,
              ),
            ),
        ],
      ),
    );

    return Semantics(
      button: true,
      checked: done,
      label: widget.title,
      child: GestureDetector(
        onTap: _handleTap,
        onLongPress: widget.onLongPress,
        child: ScaleTransition(
          scale: _scale,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.passthrough,
            children: [
              tile,
              Positioned(
                top: -6,
                right: -4,
                child: AnimatedScale(
                  scale: done ? 1 : 0,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.elasticOut,
                  child: Container(
                    width: compact ? 18 : 22,
                    height: compact ? 18 : 22,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Color(0x26000000), blurRadius: 4),
                      ],
                    ),
                    child: Icon(
                      Icons.check,
                      size: compact ? 12 : 15,
                      color: c.dark,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 白色圆角卡片，标题行左边是图标 + 名称，右边可以放状态。
class SectionCard extends StatelessWidget {
  final String icon;
  final String title;
  final Widget? trailing;
  final Widget child;

  const SectionCard({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: AppColors.cardShadow, offset: Offset(0, 4)),
          BoxShadow(
            color: Color(0x26F0AA3C),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textBrown,
                ),
              ),
              const Spacer(),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// 卡片右上角的小标签，例如「已达标」。
class StatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  const StatusBadge(
    this.text, {
    super.key,
    this.color = const Color(0xFFFFB627),
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        color: Colors.white,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

/// 小提示文字，例如「点一下 = 吃了这一份」。
class HintText extends StatelessWidget {
  final String text;
  const HintText(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 12,
      color: AppColors.textSoft,
      fontWeight: FontWeight.w700,
    ),
  );
}

/// 圆形的 −/＋ 小按钮。
class RoundButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final String semanticLabel;
  const RoundButton(
    this.label, {
    super.key,
    required this.onTap,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: onTap == null
                  ? const Color(0x11000000)
                  : const Color(0xFFFFD58A),
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: onTap == null
                ? const Color(0xFFDDC9A8)
                : AppColors.primaryDark,
          ),
        ),
      ),
    ),
  );
}
