import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/contact_avatar.dart';
import '../../core/widgets/orbit_backdrop.dart';
import '../../core/widgets/pulse_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sync_status_pill.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/sync_status.dart';
import '../providers/usecase_providers.dart';

final contactStreamProvider =
    StreamProvider.autoDispose.family<Contact?, String>((ref, id) {
      return ref.watch(watchContactProvider)(id);
    });

class ContactDetailScreen extends ConsumerStatefulWidget {
  const ContactDetailScreen({super.key, required this.contactId});

  final String contactId;

  @override
  ConsumerState<ContactDetailScreen> createState() => _ContactDetailScreenState();
}

class _ContactDetailScreenState extends ConsumerState<ContactDetailScreen> {
  bool _isDeleting = false;

  Future<void> _confirmDelete(Contact contact) async {
    if (_isDeleting) return;
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        icon: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: palette.dangerSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.delete_outline_rounded,
            color: palette.danger,
            size: 28,
          ),
        ),
        title: Text(
          'Delete ${contact.fullName}?',
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        content: const Text(
          'This removes the contact from Orbit right away. Deletions made offline are queued and synced when you reconnect.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        actionsOverflowDirection: VerticalDirection.down,
        actionsOverflowButtonSpacing: 8,
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        actions: [
          OutlinedButton(
            key: const ValueKey('cancelDeleteButton'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirmDeleteButton'),
            style: FilledButton.styleFrom(
              backgroundColor: palette.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);
    try {
      await ref.read(deleteContactProvider)(contact.id);
      if (!mounted) return;
      final router = GoRouter.of(context);
      AppSnackBar.show(
        context,
        message: '${contact.fullName} deleted',
        icon: Icons.delete_sweep_rounded,
        isSuccess: true,
      );
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/');
      }
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      AppSnackBar.show(
        context,
        message: error.message,
        icon: Icons.error_outline_rounded,
        isError: true,
      );
    }
  }

  void _goBack() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final contactAsync = ref.watch(contactStreamProvider(widget.contactId));
    final contact = contactAsync.asData?.value;

    return Scaffold(
      body: OrbitBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    _RoundIconButton(
                      buttonKey: const ValueKey('detailBackButton'),
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: _goBack,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Contact',
                        style: context.texts.titleMedium?.copyWith(
                          color: palette.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (contact != null) ...[
                      _RoundIconButton(
                        buttonKey: const ValueKey('detailEditButton'),
                        icon: Icons.edit_rounded,
                        tooltip: 'Edit contact',
                        onTap: () =>
                            context.push('/contacts/${contact.id}/edit'),
                      ),
                      const SizedBox(width: 8),
                      _RoundIconButton(
                        buttonKey: const ValueKey('detailDeleteButton'),
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete contact',
                        color: palette.danger,
                        onTap: _isDeleting ? null : () => _confirmDelete(contact),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: contactAsync.when(
                  loading: () => const _DetailSkeleton(),
                  error: (error, stackTrace) => Center(
                    child: SingleChildScrollView(
                      child: StateView(
                        icon: Icons.cloud_off_rounded,
                        tone: AppColors.rose,
                        title: 'Couldn\'t open this contact',
                        message: 'Something went wrong while loading this profile.',
                        primaryLabel: 'Back to contacts',
                        primaryIcon: Icons.arrow_back_rounded,
                        onPrimary: _goBack,
                      ),
                    ),
                  ),
                  data: (value) {
                    if (value == null) {
                      if (_isDeleting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return Center(
                        child: SingleChildScrollView(
                          child: StateView(
                            icon: Icons.person_off_rounded,
                            tone: AppColors.amber,
                            title: 'Contact not found',
                            message:
                                'This person may have been removed, or the link is out of date.',
                            primaryLabel: 'Back to contacts',
                            primaryIcon: Icons.arrow_back_rounded,
                            onPrimary: _goBack,
                          ),
                        ),
                      );
                    }
                    return _DetailBody(contact: value);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: palette.border),
        ),
        child: InkWell(
          key: buttonKey,
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 21, color: color ?? palette.ink),
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    final email = contact.email.trim();
    final phone = contact.phone.trim();
    final location = contact.location;
    final companyLine = contact.companyLine;
    final hasWork = [
      contact.jobTitle,
      contact.department,
      contact.company,
    ].any((value) => value != null && value.trim().isNotEmpty);
    final hasAddress = [
      contact.addressLine,
      contact.city,
      contact.state,
      contact.postalCode,
      contact.country,
    ].any((value) => value != null && value.trim().isNotEmpty);
    final birthday = _formatBirthDate(contact.birthDate);
    final hasAbout =
        contact.age != null ||
        (contact.gender != null && contact.gender!.trim().isNotEmpty) ||
        birthday != null;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeroCard(contact: contact, companyLine: companyLine),
              const SizedBox(height: 16),
              _SyncCard(status: contact.syncStatus, contactId: contact.id),
              if (email.isNotEmpty || phone.isNotEmpty || location.isNotEmpty) ...[
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Reach out',
                  icon: Icons.contact_page_rounded,
                  children: [
                    if (email.isNotEmpty)
                      _InfoRow(
                        icon: Icons.alternate_email_rounded,
                        label: 'Email',
                        value: email,
                        onTap: () => _copy(context, email, 'Email copied'),
                      ),
                    if (phone.isNotEmpty)
                      _InfoRow(
                        icon: Icons.phone_rounded,
                        label: 'Phone',
                        value: phone,
                        onTap: () => _copy(context, phone, 'Phone number copied'),
                      ),
                    if (location.isNotEmpty)
                      _InfoRow(
                        icon: Icons.location_on_rounded,
                        label: 'Location',
                        value: location,
                      ),
                  ],
                ),
              ],
              if (hasWork) ...[
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Work',
                  icon: Icons.work_rounded,
                  children: [
                    if (_present(contact.jobTitle))
                      _InfoRow(
                        icon: Icons.badge_rounded,
                        label: 'Role',
                        value: contact.jobTitle!.trim(),
                      ),
                    if (_present(contact.department))
                      _InfoRow(
                        icon: Icons.groups_rounded,
                        label: 'Department',
                        value: contact.department!.trim(),
                      ),
                    if (_present(contact.company))
                      _InfoRow(
                        icon: Icons.apartment_rounded,
                        label: 'Company',
                        value: contact.company!.trim(),
                      ),
                  ],
                ),
              ],
              if (hasAddress) ...[
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'Address',
                  icon: Icons.home_work_rounded,
                  children: [
                    if (_present(contact.addressLine))
                      _InfoRow(
                        icon: Icons.signpost_rounded,
                        label: 'Street',
                        value: contact.addressLine!.trim(),
                      ),
                    if (_present(contact.city))
                      _InfoRow(
                        icon: Icons.location_city_rounded,
                        label: 'City',
                        value: contact.city!.trim(),
                      ),
                    if (_present(contact.state))
                      _InfoRow(
                        icon: Icons.map_rounded,
                        label: 'State',
                        value: contact.state!.trim(),
                      ),
                    if (_present(contact.postalCode))
                      _InfoRow(
                        icon: Icons.markunread_mailbox_rounded,
                        label: 'Postal code',
                        value: contact.postalCode!.trim(),
                      ),
                    if (_present(contact.country))
                      _InfoRow(
                        icon: Icons.public_rounded,
                        label: 'Country',
                        value: contact.country!.trim(),
                      ),
                  ],
                ),
              ],
              if (hasAbout) ...[
                const SizedBox(height: 16),
                _SectionCard(
                  title: 'About',
                  icon: Icons.auto_awesome_rounded,
                  children: [
                    if (contact.age != null)
                      _InfoRow(
                        icon: Icons.cake_rounded,
                        label: 'Age',
                        value: '${contact.age}',
                      ),
                    if (_present(contact.gender))
                      _InfoRow(
                        icon: Icons.diversity_1_rounded,
                        label: 'Gender',
                        value: _capitalize(contact.gender!.trim()),
                      ),
                    if (birthday != null)
                      _InfoRow(
                        icon: Icons.celebration_rounded,
                        label: 'Birthday',
                        value: birthday,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    contact.isLocalOnly
                        ? Icons.smartphone_rounded
                        : Icons.cloud_done_rounded,
                    size: 14,
                    color: palette.muted.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      contact.isLocalOnly
                          ? 'Saved on this device'
                          : 'Synced with the DummyJSON directory',
                      textAlign: TextAlign.center,
                      style: texts.bodySmall?.copyWith(
                        color: palette.muted.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _present(String? value) =>
      value != null && value.trim().isNotEmpty;

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  static void _copy(BuildContext context, String value, String message) {
    Clipboard.setData(ClipboardData(text: value));
    AppSnackBar.show(
      context,
      message: message,
      icon: Icons.copy_rounded,
      isSuccess: true,
      duration: const Duration(seconds: 2),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.contact, required this.companyLine});

  final Contact contact;
  final String? companyLine;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: AppColors.brandGradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.indigo.withValues(alpha: 0.32),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _HeroOrbitPainter()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
            child: Column(
              children: [
                Hero(
                  tag: 'contact-avatar-${contact.id}',
                  child: ContactAvatar(
                    contact: contact,
                    size: 94,
                    showBorder: true,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  contact.fullName,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Sora',
                    fontWeight: FontWeight.w800,
                    fontSize: 24,
                    height: 1.2,
                    letterSpacing: -0.5,
                    color: Colors.white,
                  ),
                ),
                if (companyLine != null) ...[
                  const SizedBox(height: 7),
                  Text(
                    companyLine!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      height: 1.35,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SyncStatusPill(status: contact.syncStatus, onDark: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroOrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = Colors.white.withValues(alpha: 0.14);
    final center = Offset(size.width * 0.86, size.height * 0.12);
    canvas.drawCircle(center, size.width * 0.34, paint);
    canvas.drawCircle(center, size.width * 0.52, paint);
    canvas.save();
    canvas.translate(size.width * 0.06, size.height * 1.02);
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.62,
        height: size.width * 0.24,
      ),
      paint,
    );
    canvas.restore();
    canvas.drawCircle(
      Offset(size.width * 0.1, size.height * 0.16),
      5,
      Paint()..color = const Color(0xFF5EEAD4).withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      Offset(size.width * 0.93, size.height * 0.86),
      4,
      Paint()..color = const Color(0xFFFCD34D).withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _HeroOrbitPainter oldDelegate) => false;
}

class _SyncCard extends StatelessWidget {
  const _SyncCard({required this.status, required this.contactId});

  final ContactSyncStatus status;
  final String contactId;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    final String title;
    final String message;
    final IconData icon;
    final Color tone;
    final Color background;
    switch (status) {
      case ContactSyncStatus.synced:
        title = 'In sync';
        message = 'This profile is saved on your device and up to date.';
        icon = Icons.cloud_done_rounded;
        tone = palette.success;
        background = palette.successSoft;
      case ContactSyncStatus.pending:
        title = 'Waiting to sync';
        message =
            'Your changes are safe on this device and will sync automatically.';
        icon = Icons.cloud_upload_rounded;
        tone = palette.warning;
        background = palette.warningSoft;
      case ContactSyncStatus.failed:
        title = 'Sync needs a nudge';
        message =
            'The last sync attempt failed. Your changes are still saved locally.';
        icon = Icons.sync_problem_rounded;
        tone = palette.danger;
        background = palette.dangerSoft;
    }
    return Container(
      key: ValueKey('detailSyncCard_$contactId'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: tone, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: texts.titleSmall?.copyWith(
                    color: palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: texts.bodySmall?.copyWith(
                    color: palette.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (status != ContactSyncStatus.synced) ...[
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'Open sync centre',
              onPressed: () => context.push('/sync'),
              icon: Icon(Icons.arrow_forward_rounded, color: tone),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: palette.brand),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: texts.labelSmall?.copyWith(
                    color: palette.muted,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(color: palette.border.withValues(alpha: 0.7)),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.surfaceMuted.withValues(
                alpha: palette.isDark ? 0.7 : 0.9,
              ),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: palette.brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: texts.labelSmall?.copyWith(
                    color: palette.muted,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: texts.bodyLarge?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Icon(
                Icons.copy_rounded,
                size: 16,
                color: palette.muted.withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: content,
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PulseSkeleton(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
        child: Column(
          children: [
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: palette.brandSoft,
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            const SizedBox(height: 16),
            const SkeletonBox(height: 74, radius: 22),
            const SizedBox(height: 16),
            const SkeletonBox(height: 180, radius: 22),
            const SizedBox(height: 16),
            const SkeletonBox(height: 150, radius: 22),
          ],
        ),
      ),
    );
  }
}

String? _formatBirthDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return raw.trim();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
}
