import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 四项全部完成时的庆祝弹窗：小日跳出来，点任意处关闭。
void showCelebration(BuildContext context) {
  HapticFeedback.mediumImpact();
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭',
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 450),
    pageBuilder: (ctx, _, _) => GestureDetector(
      onTap: () => Navigator.pop(ctx),
      child: Center(
        child: Container(
          width: 280,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [
              BoxShadow(color: AppColors.cardShadow, offset: Offset(0, 6)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/mascot.png', height: 170),
              const SizedBox(height: 8),
              const Text(
                '⭐ 今天全部完成！',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryDark,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '睡眠、饮食、运动、戒糖都点亮啦',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSoft,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
      child: FadeTransition(opacity: anim, child: child),
    ),
  );
}
