import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ChalokLogo extends StatelessWidget {
  const ChalokLogo({super.key, this.size = 56, this.light = false, this.compact = false});
  final double size;
  final bool light;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * .3),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.amber, Color(0xFFFFA62B)],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.amber.withValues(alpha: .25),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(Icons.route_rounded, size: size * .55, color: AppColors.ink),
          ),
          if (!compact) ...[
            SizedBox(width: size * .22),
            Text(
              'চালক',
              style: TextStyle(
                fontSize: size * .52,
                height: 1,
                fontWeight: FontWeight.w900,
                color: light ? Colors.white : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ],
      );
}

