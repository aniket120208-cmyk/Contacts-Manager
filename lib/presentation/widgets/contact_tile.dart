import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/contact_avatar.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../../core/widgets/sync_status_pill.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/sync_status.dart';

class ContactTile extends StatelessWidget {
  const ContactTile({
    super.key,
    required this.contact,
    required this.index,
    required this.onTap,
  });

  final Contact contact;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    final email = contact.email.trim();
    final phone = contact.phone.trim();
    final hasSyncChip = contact.syncStatus != ContactSyncStatus.synced;

    return StaggeredEntrance(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: palette.surface,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            key: ValueKey('contactTile_${contact.id}'),
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: contact.syncStatus == ContactSyncStatus.failed
                      ? palette.danger.withValues(alpha: 0.35)
                      : palette.border.withValues(alpha: 0.85),
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ContactAvatar(
                      contact: contact,
                      size: 54,
                      heroTag: 'contact-avatar-${contact.id}',
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            contact.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: texts.titleMedium?.copyWith(
                              color: palette.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (email.isNotEmpty)
                            _MetaLine(
                              icon: Icons.alternate_email_rounded,
                              text: email,
                            ),
                          if (email.isNotEmpty && phone.isNotEmpty)
                            const SizedBox(height: 2),
                          if (phone.isNotEmpty)
                            _MetaLine(
                              icon: Icons.phone_rounded,
                              text: phone,
                            ),
                          if (email.isEmpty && phone.isEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'No contact details yet',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: texts.bodySmall?.copyWith(
                                color: palette.muted,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (hasSyncChip)
                      SyncStatusPill(status: contact.syncStatus, dense: true)
                    else
                      Icon(
                        Icons.chevron_right_rounded,
                        color: palette.muted.withValues(alpha: 0.7),
                        size: 22,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    return Row(
      children: [
        Icon(icon, size: 13, color: palette.muted.withValues(alpha: 0.85)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: texts.bodySmall?.copyWith(color: palette.muted, height: 1.25),
          ),
        ),
      ],
    );
  }
}
