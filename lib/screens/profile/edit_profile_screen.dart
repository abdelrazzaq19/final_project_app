import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/services/auth_service.dart';
import 'package:final_project_app/services/storage_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:final_project_app/widgets/custom_buttons.dart';
import 'package:final_project_app/widgets/custom_text_field.dart';
import 'package:final_project_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

/// Edit the signed-in user's name, photo and bio.
class EditProfileScreen extends StatefulWidget {
  final UserModel user;

  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _bioController;

  String? _photoUrl;
  bool _isSaving = false;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _bioController = TextEditingController(text: widget.user.bio ?? '');
    _photoUrl = widget.user.photoUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _isUploading = true);

    final storage = context.read<StorageService>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      final url = await storage.pickAndUploadAvatar(
        uid: widget.user.uid,
        source: source,
      );
      if (url != null && mounted) {
        // Cache-bust: the storage path is stable, so without a fresh query
        // string the old image keeps being served from the image cache.
        setState(
          () => _photoUrl =
              '$url&v=${DateTime.now().millisecondsSinceEpoch}',
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not upload photo: $e'),
          backgroundColor: AppTheme.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _useGeneratedAvatar() {
    setState(() => _photoUrl = getUserAvatar(_nameController.text.trim()));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await context.read<AuthService>().updateUserProfile(
        name: _nameController.text.trim(),
        bio: _bioController.text.trim(),
        photoUrl: _photoUrl,
      );
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Profile updated'),
          backgroundColor: AppTheme.success,
        ),
      );
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('$e'), backgroundColor: AppTheme.danger),
      );
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Use generated avatar'),
              subtitle: const Text('Initials on a coloured background'),
              onTap: () {
                Navigator.pop(sheetContext);
                _useGeneratedAvatar();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.spaceL),
          children: [
            Center(
              child: Stack(
                children: [
                  UserAvatar(
                    name: _nameController.text.isEmpty
                        ? widget.user.name
                        : _nameController.text,
                    photoUrl: _photoUrl,
                    size: 116,
                  ),
                  if (_isUploading)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: scheme.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: _isUploading ? null : _showPhotoOptions,
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: const EdgeInsets.all(AppTheme.spaceS),
                          child: Icon(
                            Icons.photo_camera_rounded,
                            size: 20,
                            color: scheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.spaceXL),
            CustomTextField(
              controller: _nameController,
              labelText: 'Display name',
              hintText: 'Your name',
              prefixIcon: Icons.person_outline,
              textCapitalization: TextCapitalization.words,
              maxLength: AppConstants.maxNameLength,
              validator: TextFieldValidators.name,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppTheme.spaceM),
            CustomTextField(
              controller: _bioController,
              labelText: 'Bio',
              hintText: 'Tell people a little about yourself',
              prefixIcon: Icons.notes_rounded,
              maxLines: 3,
              maxLength: AppConstants.maxBioLength,
              textCapitalization: TextCapitalization.sentences,
              validator: TextFieldValidators.bio,
            ),
            const SizedBox(height: AppTheme.spaceM),
            // Email is shown for reference only; changing it needs a separate
            // re-authentication flow, so it is not editable here.
            InputDecorator(
              decoration: InputDecoration(
                labelText: 'Email',
                prefixIcon: const Icon(Icons.email_outlined),
                enabled: false,
              ),
              child: Text(
                widget.user.email,
                style: TextStyle(
                  fontSize: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spaceXL),
            CustomButtons(
              text: 'Save changes',
              onPressed: _save,
              isLoading: _isSaving,
              icon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }
}
