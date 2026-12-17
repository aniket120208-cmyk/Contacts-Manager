import 'package:flutter/material.dart';

import '../../domain/entities/contact.dart';
import '../theme/app_palette.dart';

class ContactAvatar extends StatelessWidget {
  const ContactAvatar({
    super.key,
    required this.contact,
    this.size = 54,
    this.heroTag,
    this.radiusFactor = 0.34,
    this.showBorder = false,
  });

  final Contact contact;
  final double size;
  final String? heroTag;
  final double radiusFactor;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final gradients = AppPalette.avatarGradientFor(
      contact.id.isEmpty ? contact.fullName : contact.id,
    );
    final radius = BorderRadius.circular(size * radiusFactor);
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradients,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: radius,
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: EdgeInsets.all(size * 0.16),
          child: Text(
            contact.initials,
            style: TextStyle(
              fontFamily: 'Sora',
              fontWeight: FontWeight.w800,
              fontSize: size * 0.34,
              height: 1,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );

    Widget avatar;
    final imageUrl = contact.imageUrl;
    if (imageUrl == null || imageUrl.trim().isEmpty) {
      avatar = fallback;
    } else {
      avatar = ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          width: size,
          height: size,
          child: Image.network(
            imageUrl,
            fit: BoxFit.cover,
            width: size,
            height: size,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => fallback,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded) return child;
              return Stack(
                fit: StackFit.expand,
                children: [
                  fallback,
                  AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOut,
                    child: child,
                  ),
                ],
              );
            },
          ),
        ),
      );
    }

    if (showBorder) {
      avatar = Container(
        padding: EdgeInsets.all(size * 0.045),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(size * radiusFactor + size * 0.06),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0B1020).withValues(alpha: 0.22),
              blurRadius: size * 0.36,
              offset: Offset(0, size * 0.14),
            ),
          ],
        ),
        child: avatar,
      );
    }

    if (heroTag != null) {
      avatar = Hero(tag: heroTag!, child: avatar);
    }

    return Semantics(
      label: '${contact.fullName} avatar',
      image: true,
      child: avatar,
    );
  }
}
