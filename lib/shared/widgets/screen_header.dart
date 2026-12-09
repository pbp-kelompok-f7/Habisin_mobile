import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/auth/screens/login_screen.dart';
import 'package:habisin_mobile/features/auth/screens/profile_screen.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';

const screenBackground = Color(0xFFF8EDDD);
const _titleColor = Color(0xFF0B332E);
const _avatarBackground = Color(0xFFF7DFBA);
const _avatarForeground = Color(0xFF304B3D);

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.actions = const [],
    this.onSignIn,
  });

  final String title;
  final List<Widget> actions;
  final VoidCallback? onSignIn;

  void _signIn(BuildContext context) {
    if (onSignIn != null) return onSignIn!();
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(returnOnSuccess: true),
      ),
    );
  }

  void _openProfile(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => const ProfileScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const avatar = CircleAvatar(
      radius: 19,
      backgroundColor: _avatarBackground,
      foregroundColor: _avatarForeground,
      child: Icon(Icons.person_outline),
    );
    final auth = AuthService.instance;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 27,
                height: 1.15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
                color: _titleColor,
              ),
            ),
          ),
        ),
        ...actions,
        ListenableBuilder(
          listenable: auth,
          builder: (context, _) => auth.isLoggedIn
              ? IconButton(
                  tooltip: 'Profile',
                  onPressed: () => _openProfile(context),
                  icon: avatar,
                )
              : IconButton(
                  tooltip: 'Log in',
                  onPressed: () => _signIn(context),
                  icon: avatar,
                ),
        ),
      ],
    );
  }
}