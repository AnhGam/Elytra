import 'package:flutter/material.dart';

import 'package:elytra/core/theme.dart';
import 'package:elytra/features/auth/auth_repository.dart';
import 'package:elytra/features/auth/widgets/auth_widgets.dart';
import 'package:elytra/features/profile/profile_repository.dart';

/// Đổi mật khẩu (ca-nhan-05): mật khẩu mới + nhập lại, cùng luật với màn Đặt
/// mật khẩu mới. Vẫn giữ phiên đăng nhập hiện tại.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.repo});

  /// Mặc định [profileRepo].
  final ProfileRepository? repo;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in [_password, _confirm]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _canSave => !_saving && canSubmitNewPassword(_password.text, _confirm.text);

  Future<void> _save() async {
    if (!_canSave || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await (widget.repo ?? profileRepo).changePassword(_password.text);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = authErrorMessage(e, action: AuthAction.updatePassword);
        });
      }
      return;
    }
    if (!mounted) return;
    nav.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Đã đổi mật khẩu')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        shape: const Border(bottom: BorderSide(color: AppColors.outline)),
        title: const Text(
          'Đổi mật khẩu',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          children: [
            const Text(
              'Mật khẩu mới dùng cho lần đăng nhập sau. Bạn vẫn đăng nhập trên '
              'máy này.',
              style: TextStyle(fontSize: 15, height: 20 / 15, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              AuthErrorBox(_error!),
              const SizedBox(height: 16),
            ],
            const _Label('Mật khẩu mới'),
            PasswordField(
              key: const Key('new-password'),
              controller: _password,
              icon: null,
              helper: 'Tối thiểu $minPasswordLength ký tự',
              textInputAction: TextInputAction.next,
              validator: newPasswordError,
            ),
            const SizedBox(height: 20),
            const _Label('Nhập lại mật khẩu mới'),
            PasswordField(
              key: const Key('confirm-password'),
              controller: _confirm,
              icon: null,
              validator: (v) => confirmPasswordError(v, _password.text),
              onSubmitted: _save,
            ),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.outline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
            child: SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _canSave ? _save : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  disabledBackgroundColor: AppColors.primaryDisabled,
                  foregroundColor: AppColors.surface,
                  disabledForegroundColor: AppColors.surface,
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Đổi mật khẩu',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      );
}
