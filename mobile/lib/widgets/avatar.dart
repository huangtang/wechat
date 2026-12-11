import 'package:flutter/material.dart';

import '../theme.dart';

class UserAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool online;

  const UserAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.online = false,
  });

  @override
  Widget build(BuildContext context) {
    final letter = name.isNotEmpty ? name.characters.first.toUpperCase() : '?';
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: WeChatColors.brand.withOpacity(0.85),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            letter,
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (online)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: WeChatColors.brand,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}
