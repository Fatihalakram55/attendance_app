import 'package:flutter/material.dart';

/// AppBar standar aplikasi agar tampilan judul dan aksi konsisten di setiap halaman.
class ReusableAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool showBackButton;

  const ReusableAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
      ),
      centerTitle: false,
      automaticallyImplyLeading: showBackButton,
      backgroundColor: Colors.white,
      foregroundColor: Colors.blue.shade900,
      elevation: 0,
      scrolledUnderElevation: 1,
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
