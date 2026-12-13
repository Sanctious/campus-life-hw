import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/digits.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';
import '../../services/image_store.dart';
import '../events/event_providers.dart';
import 'profile_providers.dart';

/// Edit name, major, faculty, optional student ID and photo.
class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _major = TextEditingController();
  final _faculty = TextEditingController();
  final _studentId = TextEditingController();
  String? _photo;
  bool _saving = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await ref.read(profileProvider.future);
    if (!mounted) return;
    setState(() {
      _name.text = p?.name ?? '';
      _major.text = p?.major ?? '';
      _faculty.text = p?.faculty ?? '';
      _studentId.text = p?.studentId ?? '';
      _photo = p?.photoPath;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _major.dispose();
    _faculty.dispose();
    _studentId.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final path = await ref.read(imageStoreProvider).pickAndStore('profile');
    if (path != null && mounted) setState(() => _photo = path);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final id = Digits.toLatin(_studentId.text.trim());
    await ref.read(profileRepositoryProvider).save(
          name: _name.text.trim(),
          major: _major.text.trim(),
          faculty: _faculty.text.trim(),
          studentId: id.isEmpty ? null : id,
          photoPath: _photo,
        );
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.savedMessage);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    if (!_loaded) return const Scaffold(body: LoadingView());
    final hasPhoto = ImageStore.exists(_photo);
    return FormPage(
      title: l10n.profileEdit,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      children: [
        Center(
          child: Column(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: t.primaryContainer,
                  shape: BoxShape.circle,
                  image: hasPhoto
                      ? DecorationImage(image: FileImage(File(_photo!)), fit: BoxFit.cover)
                      : null,
                ),
                child: hasPhoto ? null : Icon(Icons.person_rounded, size: 44, color: t.primary),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PrimaryButton(
                    label: hasPhoto ? l10n.photoChange : l10n.photoPick,
                    icon: Icons.photo_camera_outlined,
                    variant: AppButtonVariant.tonal,
                    expand: false,
                    height: 40,
                    onPressed: _pickPhoto,
                  ),
                  if (hasPhoto)
                    IconButton(
                      tooltip: l10n.actionRemove,
                      icon: Icon(Icons.delete_outline_rounded, color: t.error),
                      onPressed: () => setState(() => _photo = null),
                    ),
                ],
              ),
            ],
          ),
        ),
        AppTextField(controller: _name, label: l10n.profileNameLabel, hint: l10n.onboardingNameHint, isRequired: true),
        AppTextField(controller: _major, label: l10n.profileMajorLabel, hint: l10n.profileMajorHint),
        AppTextField(controller: _faculty, label: l10n.profileFacultyLabel, hint: l10n.profileFacultyHint),
        AppTextField(
          controller: _studentId,
          label: l10n.profileStudentIdLabel,
          hint: l10n.profileStudentIdHint,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]'))],
          maxLength: 12,
        ),
      ],
    );
  }
}
