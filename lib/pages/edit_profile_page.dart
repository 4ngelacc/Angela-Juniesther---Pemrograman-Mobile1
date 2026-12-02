import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_theme.dart';
import '../core/validators.dart';
import '../services/auth_service.dart';
import '../widgets/glow_background.dart';
import '../widgets/home_widgets.dart';
import '../widgets/pill_text_field.dart';
import '../widgets/plain_scaffold.dart';
import '../widgets/profile_widgets.dart';
import '../widgets/reward_widgets.dart';

/// Ubah Profil: edit username, email, dan foto profil.
/// Foto profil: pilih salah satu avatar bawaan aplikasi, atau dari galeri.
/// Perubahan baru tersimpan saat tombol "Simpan" ditekan.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.user});

  final AppUser user;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _nameController =
      TextEditingController(text: widget.user.name);
  late final TextEditingController _emailController =
      TextEditingController(text: widget.user.email);

  late String _avatarId = widget.user.avatarId;
  Uint8List? _photo;

  String? _nameError;
  String? _emailError;

  @override
  void initState() {
    super.initState();
    _photo = widget.user.photoBytes;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _clearErrors([String _ = '']) {
    if (_nameError != null || _emailError != null) {
      setState(() {
        _nameError = null;
        _emailError = null;
      });
    }
  }

  void _chooseAvatar(String id) {
    FocusScope.of(context).unfocus();
    setState(() {
      _avatarId = id;
      _photo = null; // avatar bawaan menggantikan foto galeri
    });
  }

  Future<void> _pickFromGallery() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null) return; // dibatalkan
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _photo = bytes);
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Tidak bisa membuka galeri')));
    }
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final nameError = Validators.name(_nameController.text);
    final emailError = Validators.email(_emailController.text);
    if (nameError != null || emailError != null) {
      setState(() {
        _nameError = nameError;
        _emailError = emailError;
      });
      return;
    }

    final error = AuthService.instance.updateProfile(
      widget.user,
      name: _nameController.text,
      email: _emailController.text,
      avatarId: _avatarId,
      photoBytes: _photo,
    );
    if (error != null) {
      setState(() => _emailError = error);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          const SnackBar(content: Text('Profil berhasil diperbarui')));
    Navigator.of(context).pop();
  }

  Widget _label(double top, String text) => Positioned(
        left: 46,
        top: top,
        child: Text(text, style: inter(size: 14, weight: FontWeight.w500)),
      );

  Widget _error(double top, String text) => Positioned(
        left: 46,
        top: top,
        child: Text(text, style: inter(size: 12, color: AppColors.error)),
      );

  /// Satu pilihan avatar di kotak "Pilih Avatar".
  Widget _avatarCell(int index) {
    final option = kAvatarOptions[index];
    final col = index % 3;
    final row = index ~/ 3;
    final cx = 59.8 + col * 119.7;
    final cy = 46.0 + row * 80;
    final selected = _photo == null && _avatarId == option.id;

    return Positioned(
      left: cx - 36,
      top: cy - 36,
      width: 72,
      height: 72,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _chooseAvatar(option.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.link : Colors.transparent,
              width: 3,
            ),
          ),
          child: ProfileAvatar(
            size: 62,
            avatarId: option.id,
            shadow: false,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: PlainScaffold(
        glows: GlowPresets.login,
        children: [
          ...buildRewardHeader(context: context, title: 'Ubah Profil'),

          // Pratinjau foto profil + tombol galeri
          Positioned(
            left: 157,
            top: 108,
            width: 98,
            height: 98,
            child: ProfileAvatar(
              size: 98,
              avatarId: _avatarId,
              photoBytes: _photo,
            ),
          ),
          Positioned(
            left: 116,
            top: 222,
            width: 180,
            height: 36,
            child: _GalleryButton(onTap: _pickFromGallery),
          ),

          // Pilih avatar bawaan aplikasi
          const Positioned(
            left: 27,
            top: 282,
            child: SectionTitle('Pilih Avatar', size: 16),
          ),
          Positioned(
            left: 27,
            top: 310,
            width: 359,
            height: 172,
            child: Container(
              decoration: whiteCard(),
              child: Stack(
                children: [
                  for (var i = 0; i < kAvatarOptions.length; i++)
                    _avatarCell(i),
                ],
              ),
            ),
          ),

          // Username
          _label(506, 'Username'),
          Positioned(
            left: 27,
            top: 530,
            width: 359,
            height: 46,
            child: PillTextField(
              controller: _nameController,
              hint: 'Username',
              hasError: _nameError != null,
              textInputAction: TextInputAction.next,
              onChanged: _clearErrors,
            ),
          ),
          if (_nameError != null) _error(580, _nameError!),

          // Email
          _label(604, 'Email'),
          Positioned(
            left: 27,
            top: 628,
            width: 359,
            height: 46,
            child: PillTextField(
              controller: _emailController,
              hint: 'Email',
              hasError: _emailError != null,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onChanged: _clearErrors,
              onSubmitted: (_) => _save(),
            ),
          ),
          if (_emailError != null) _error(678, _emailError!),

          // Simpan
          Positioned(
            left: 51,
            top: 716,
            width: 310,
            height: 40,
            child: ProfilePillButton(label: 'Simpan', onTap: _save),
          ),
        ],
      ),
    );
  }
}

/// Pill putih kecil "Pilih dari Galeri".
class _GalleryButton extends StatelessWidget {
  const _GalleryButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(18));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: kFieldShadow,
      ),
      child: Material(
        color: Colors.white,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.photo_library_outlined,
                  size: 18, color: AppColors.link),
              const SizedBox(width: 8),
              Text('Pilih dari Galeri', style: inter(size: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
