import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/profile_header.dart';
import '../../widgets/reusable_app_bar.dart';

/// Halaman Profil pengguna (Admin dan Participant).
/// Nama dan nomor telepon disimpan ke Firestore, sedangkan email dan role read-only.
class ProfileScreen extends StatefulWidget {
  final UserModel user;
  final bool embeddedInTab;

  const ProfileScreen({
    super.key,
    required this.user,
    this.embeddedInTab = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _roleController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.displayName);
    _phoneController = TextEditingController(text: widget.user.phone);
    _emailController = TextEditingController(text: widget.user.email);
    _roleController = TextEditingController(
      text: widget.user.role.toUpperCase(),
    );
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.displayName != widget.user.displayName) {
      _nameController.text = widget.user.displayName;
    }
    if (oldWidget.user.phone != widget.user.phone) {
      _phoneController.text = widget.user.phone;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await _firestoreService.updateUserProfile(
        uid: widget.user.uid,
        displayName: _nameController.text,
        phone: _phoneController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui profil: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await ConfirmationDialog.show(
      context: context,
      title: 'Keluar dari Akun?',
      message: 'Anda perlu login kembali untuk mengakses aplikasi.',
      confirmText: 'Keluar',
      isDestructive: true,
    );

    if (confirm) {
      await _authService.logout();
      // AuthWrapper otomatis mengarahkan kembali ke LoginScreen.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: ReusableAppBar(
        title: 'Profil Saya',
        showBackButton: !widget.embeddedInTab,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ProfileHeader(
              name: widget.user.displayName,
              email: widget.user.email,
              role: widget.user.role,
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _nameController,
              label: 'Nama Lengkap',
              prefixIcon: Icons.person_outline,
              validator: (v) => Validators.requiredField(v, 'Nama lengkap'),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _phoneController,
              label: 'Nomor Telepon',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _emailController,
              label: 'Email (Tidak dapat diubah)',
              prefixIcon: Icons.email_outlined,
              readOnly: true,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _roleController,
              label: 'Role (Tidak dapat diubah)',
              prefixIcon: Icons.badge_outlined,
              readOnly: true,
            ),
            const SizedBox(height: 24),
            CustomButton(
              text: 'Simpan Profil',
              icon: Icons.save_outlined,
              isLoading: _isSaving,
              onPressed: _saveProfile,
            ),
            const SizedBox(height: 12),
            CustomButton(
              text: 'Keluar (Logout)',
              icon: Icons.logout,
              isOutlined: true,
              backgroundColor: Colors.red.shade600,
              onPressed: _isSaving ? null : _handleLogout,
            ),
          ],
        ),
      ),
    );
  }
}
