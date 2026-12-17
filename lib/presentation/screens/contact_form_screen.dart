import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/orbit_backdrop.dart';
import '../../core/widgets/pulse_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../../domain/entities/contact_draft.dart';
import '../../domain/validation/contact_validators.dart';
import '../providers/app_providers.dart';
import '../providers/usecase_providers.dart';

class ContactFormScreen extends ConsumerStatefulWidget {
  const ContactFormScreen({super.key, this.contactId});

  final String? contactId;

  bool get isEditing => contactId != null;

  @override
  ConsumerState<ContactFormScreen> createState() => _ContactFormScreenState();
}

class _ContactFormScreenState extends ConsumerState<ContactFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _company = TextEditingController();
  final TextEditingController _jobTitle = TextEditingController();
  final TextEditingController _department = TextEditingController();
  final TextEditingController _addressLine = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _stateName = TextEditingController();
  final TextEditingController _postalCode = TextEditingController();
  final TextEditingController _country = TextEditingController();

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _notFound = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _isLoading = true;
      Future<void>.microtask(_loadContact);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _firstName,
      _lastName,
      _email,
      _phone,
      _company,
      _jobTitle,
      _department,
      _addressLine,
      _city,
      _stateName,
      _postalCode,
      _country,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadContact() async {
    final id = widget.contactId;
    if (id == null) return;
    try {
      final contact = await ref.read(getContactProvider)(id);
      if (!mounted) return;
      if (contact == null) {
        setState(() {
          _isLoading = false;
          _notFound = true;
        });
        return;
      }
      _firstName.text = contact.firstName;
      _lastName.text = contact.lastName;
      _email.text = contact.email;
      _phone.text = contact.phone;
      _company.text = contact.company ?? '';
      _jobTitle.text = contact.jobTitle ?? '';
      _department.text = contact.department ?? '';
      _addressLine.text = contact.addressLine ?? '';
      _city.text = contact.city ?? '';
      _stateName.text = contact.state ?? '';
      _postalCode.text = contact.postalCode ?? '';
      _country.text = contact.country ?? '';
      setState(() => _isLoading = false);
    } on AppException {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _notFound = true;
      });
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

  String? _requiredName(String? value) =>
      ContactValidators.firstName(value);

  String? _requiredEmail(String? value) => ContactValidators.email(value);

  String? _requiredPhone(String? value) => ContactValidators.phone(value);

  Future<void> _save() async {
    if (_isSaving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final form = _formKey.currentState;
    if (form == null) return;
    if (!form.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }
    setState(() => _isSaving = true);
    final draft = ContactDraft(
      firstName: _firstName.text,
      lastName: _lastName.text,
      email: _email.text,
      phone: _phone.text,
      company: _company.text,
      jobTitle: _jobTitle.text,
      department: _department.text,
      addressLine: _addressLine.text,
      city: _city.text,
      state: _stateName.text,
      postalCode: _postalCode.text,
      country: _country.text,
    );
    try {
      final contact = await ref.read(saveContactProvider)(
        id: widget.contactId,
        draft: draft,
      );
      if (!mounted) return;
      final online = ref.read(connectivityStatusProvider).asData?.value ?? true;
      final message = widget.isEditing
          ? (online
                ? 'Changes saved. Syncing now.'
                : 'Changes saved offline. They\'ll sync when you reconnect.')
          : (online
                ? '${contact.fullName} added to your orbit.'
                : '${contact.fullName} saved offline. They\'ll sync when you reconnect.');
      final router = GoRouter.of(context);
      AppSnackBar.show(
        context,
        message: message,
        icon: online ? Icons.check_circle_rounded : Icons.cloud_off_rounded,
        isSuccess: online,
      );
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/contacts/${contact.id}');
      }
    } on ValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
      final firstError = error.fieldErrors.values.isNotEmpty
          ? error.fieldErrors.values.first
          : error.message;
      AppSnackBar.show(
        context,
        message: firstError,
        icon: Icons.error_outline_rounded,
        isError: true,
      );
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppSnackBar.show(
        context,
        message: error.message,
        icon: Icons.error_outline_rounded,
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppSnackBar.show(
        context,
        message: 'Something went wrong while saving. Please try again.',
        icon: Icons.error_outline_rounded,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: OrbitBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    _NavButton(
                      buttonKey: const ValueKey('formBackButton'),
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: _goBack,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.isEditing ? 'Edit contact' : 'New contact',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texts.titleLarge,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const _FormSkeleton()
                    : _notFound
                    ? Center(
                        child: SingleChildScrollView(
                          child: StateView(
                            icon: Icons.person_off_rounded,
                            tone: AppColors.amber,
                            title: 'Contact not found',
                            message:
                                'This person may have been removed, so there\'s nothing to edit.',
                            primaryLabel: 'Back to contacts',
                            primaryIcon: Icons.arrow_back_rounded,
                            onPrimary: _goBack,
                          ),
                        ),
                      )
                    : Form(
                        key: _formKey,
                        autovalidateMode: _autovalidateMode,
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 680),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _FormIntro(isEditing: widget.isEditing),
                                  const SizedBox(height: 20),
                                  StaggeredEntrance(
                                    index: 0,
                                    child: _FormSection(
                                      title: 'Name',
                                      icon: Icons.badge_rounded,
                                      children: [
                                        _ResponsivePair(
                                          first: _Field(
                                            fieldKey: const ValueKey(
                                              'firstNameField',
                                            ),
                                            controller: _firstName,
                                            label: 'First name *',
                                            hint: 'e.g. Ada',
                                            icon: Icons.person_rounded,
                                            textCapitalization:
                                                TextCapitalization.words,
                                            textInputAction:
                                                TextInputAction.next,
                                            validator: _requiredName,
                                          ),
                                          second: _Field(
                                            fieldKey: const ValueKey(
                                              'lastNameField',
                                            ),
                                            controller: _lastName,
                                            label: 'Last name',
                                            hint: 'e.g. Lovelace',
                                            icon: Icons.person_outline_rounded,
                                            textCapitalization:
                                                TextCapitalization.words,
                                            textInputAction:
                                                TextInputAction.next,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  StaggeredEntrance(
                                    index: 1,
                                    child: _FormSection(
                                      title: 'Contact details',
                                      icon: Icons.alternate_email_rounded,
                                      children: [
                                        _Field(
                                          fieldKey: const ValueKey(
                                            'emailField',
                                          ),
                                          controller: _email,
                                          label: 'Email *',
                                          hint: 'name@example.com',
                                          icon: Icons.mail_outline_rounded,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          textInputAction:
                                              TextInputAction.next,
                                          validator: _requiredEmail,
                                        ),
                                        _Field(
                                          fieldKey: const ValueKey(
                                            'phoneField',
                                          ),
                                          controller: _phone,
                                          label: 'Phone *',
                                          hint: '+1 555 123 4567',
                                          icon: Icons.phone_rounded,
                                          keyboardType: TextInputType.phone,
                                          textInputAction:
                                              TextInputAction.next,
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp(r'[0-9+\-()\s.]'),
                                            ),
                                          ],
                                          validator: _requiredPhone,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  StaggeredEntrance(
                                    index: 2,
                                    child: _FormSection(
                                      title: 'Work',
                                      icon: Icons.work_rounded,
                                      children: [
                                        _Field(
                                          fieldKey: const ValueKey(
                                            'companyField',
                                          ),
                                          controller: _company,
                                          label: 'Company',
                                          hint: 'e.g. Orbit Labs',
                                          icon: Icons.apartment_rounded,
                                          textCapitalization:
                                              TextCapitalization.words,
                                          textInputAction:
                                              TextInputAction.next,
                                        ),
                                        _ResponsivePair(
                                          first: _Field(
                                            fieldKey: const ValueKey(
                                              'jobTitleField',
                                            ),
                                            controller: _jobTitle,
                                            label: 'Job title',
                                            hint: 'e.g. Product Designer',
                                            icon: Icons.badge_outlined,
                                            textCapitalization:
                                                TextCapitalization.words,
                                            textInputAction:
                                                TextInputAction.next,
                                          ),
                                          second: _Field(
                                            fieldKey: const ValueKey(
                                              'departmentField',
                                            ),
                                            controller: _department,
                                            label: 'Department',
                                            hint: 'e.g. Design',
                                            icon: Icons.groups_rounded,
                                            textCapitalization:
                                                TextCapitalization.words,
                                            textInputAction:
                                                TextInputAction.next,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  StaggeredEntrance(
                                    index: 3,
                                    child: _FormSection(
                                      title: 'Address',
                                      icon: Icons.home_work_rounded,
                                      children: [
                                        _Field(
                                          fieldKey: const ValueKey(
                                            'addressLineField',
                                          ),
                                          controller: _addressLine,
                                          label: 'Street address',
                                          hint: 'e.g. 221B Baker Street',
                                          icon: Icons.signpost_rounded,
                                          textCapitalization:
                                              TextCapitalization.words,
                                          textInputAction:
                                              TextInputAction.next,
                                        ),
                                        _ResponsivePair(
                                          first: _Field(
                                            fieldKey: const ValueKey(
                                              'cityField',
                                            ),
                                            controller: _city,
                                            label: 'City',
                                            hint: 'e.g. London',
                                            icon: Icons.location_city_rounded,
                                            textCapitalization:
                                                TextCapitalization.words,
                                            textInputAction:
                                                TextInputAction.next,
                                          ),
                                          second: _Field(
                                            fieldKey: const ValueKey(
                                              'stateField',
                                            ),
                                            controller: _stateName,
                                            label: 'State / Region',
                                            hint: 'e.g. Greater London',
                                            icon: Icons.map_rounded,
                                            textCapitalization:
                                                TextCapitalization.words,
                                            textInputAction:
                                                TextInputAction.next,
                                          ),
                                        ),
                                        _ResponsivePair(
                                          first: _Field(
                                            fieldKey: const ValueKey(
                                              'postalCodeField',
                                            ),
                                            controller: _postalCode,
                                            label: 'Postal code',
                                            hint: 'e.g. NW1 6XE',
                                            icon: Icons.markunread_mailbox_rounded,
                                            textInputAction:
                                                TextInputAction.next,
                                          ),
                                          second: _Field(
                                            fieldKey: const ValueKey(
                                              'countryField',
                                            ),
                                            controller: _country,
                                            label: 'Country',
                                            hint: 'e.g. United Kingdom',
                                            icon: Icons.public_rounded,
                                            textCapitalization:
                                                TextCapitalization.words,
                                            textInputAction:
                                                TextInputAction.done,
                                            onFieldSubmitted: (_) => _save(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
              if (!_isLoading && !_notFound)
                Container(
                  decoration: BoxDecoration(
                    color: palette.surface,
                    border: Border(
                      top: BorderSide(color: palette.border.withValues(alpha: 0.8)),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.shadow,
                        blurRadius: 24,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              key: const ValueKey('saveContactButton'),
                              onPressed: _isSaving ? null : _save,
                              icon: _isSaving
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: palette.isDark
                                            ? const Color(0xFF100D3D)
                                            : Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.check_rounded, size: 20),
                              label: Text(
                                _isSaving
                                    ? 'Saving…'
                                    : widget.isEditing
                                    ? 'Save changes'
                                    : 'Add to orbit',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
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

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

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
            child: Icon(icon, size: 21, color: palette.ink),
          ),
        ),
      ),
    );
  }
}

class _FormIntro extends StatelessWidget {
  const _FormIntro({required this.isEditing});

  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: isEditing
                ? AppColors.accentGradient
                : AppColors.brandGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: (isEditing ? AppColors.teal : AppColors.indigo)
                    .withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            isEditing ? Icons.auto_fix_high_rounded : Icons.person_add_alt_1_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing
                    ? 'Refine the details'
                    : 'Who\'s joining your orbit?',
                style: texts.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                isEditing
                    ? 'Changes save instantly and sync in the background. Fields marked * are required.'
                    : 'Saved on this device instantly and synced when you\'re online. Fields marked * are required.',
                style: texts.bodySmall?.copyWith(color: palette.muted, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({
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
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: palette.brandSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: palette.brand),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: texts.labelSmall?.copyWith(
                    color: palette.muted,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _ResponsivePair extends StatelessWidget {
  const _ResponsivePair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 520) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 12),
              Expanded(child: second),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 12), second],
        );
      },
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.inputFormatters,
    this.validator,
    this.onFieldSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: keyboardType ?? TextInputType.text,
      textCapitalization: textCapitalization,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      validator: validator,
      onFieldSubmitted: onFieldSubmitted,
      autocorrect: keyboardType != TextInputType.emailAddress,
      enableSuggestions: true,
      maxLines: 1,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintMaxLines: 1,
        prefixIcon: Icon(icon, size: 19),
      ),
    );
  }
}

class _FormSkeleton extends StatelessWidget {
  const _FormSkeleton();

  @override
  Widget build(BuildContext context) {
    return PulseSkeleton(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          children: [
            const SkeletonBox(height: 56, radius: 16),
            const SizedBox(height: 20),
            const SkeletonBox(height: 190, radius: 24),
            const SizedBox(height: 14),
            const SkeletonBox(height: 250, radius: 24),
            const SizedBox(height: 14),
            const SkeletonBox(height: 250, radius: 24),
          ],
        ),
      ),
    );
  }
}
