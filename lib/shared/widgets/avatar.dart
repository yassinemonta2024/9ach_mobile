import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/models/models.dart';

class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.user,
    this.size = 42,
    this.online = false,
  });
  final UserProfile user;
  final double size;
  final bool online;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.tileFor(user.id),
            borderRadius: BorderRadius.circular(size * .3),
          ),
          child: user.photoUrl.isEmpty
              ? _initials()
              : Image.network(
                  user.photoUrl,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  semanticLabel: 'Photo de ${user.name}',
                  errorBuilder: (_, _, _) => _initials(),
                ),
        ),
        if (online)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: size * .26,
              height: size * .26,
              decoration: BoxDecoration(
                color: AppColors.online,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _initials() => Text(
    user.initials,
    style: TextStyle(
      color: AppColors.ink,
      fontWeight: FontWeight.w700,
      fontSize: size * .34,
    ),
  );
}
