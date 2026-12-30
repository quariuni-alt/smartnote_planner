import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/sync/sync_service.dart';
import '../data/auth_service.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final user = await AuthService.instance.signUp(
        displayName: _nameCtrl.text,
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      await SyncService.instance.startForUser(user);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AuthHeader(
                    title: 'Tạo tài khoản',
                    subtitle: 'Lưu lịch trình và ghi chú lên đám mây, không lo thất lạc khi đổi máy.',
                  ),
                  const SizedBox(height: 32),
                  AppTextField(
                    label: 'Họ và tên',
                    hint: 'Nguyễn Văn A',
                    icon: Icons.person_outline_rounded,
                    controller: _nameCtrl,
                    keyboardType: TextInputType.name,
                    autofillHints: const [AutofillHints.name],
                    validator: Validators.displayName,
                    enabled: !_loading,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Email',
                    hint: 'ten@email.com',
                    icon: Icons.mail_outline_rounded,
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    validator: Validators.email,
                    enabled: !_loading,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Mật khẩu',
                    hint: 'Tối thiểu 6 ký tự',
                    icon: Icons.lock_outline_rounded,
                    controller: _passwordCtrl,
                    isPassword: true,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: Validators.password,
                    enabled: !_loading,
                  ),
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Xác nhận mật khẩu',
                    hint: 'Nhập lại mật khẩu',
                    icon: Icons.lock_reset_rounded,
                    controller: _confirmCtrl,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    validator: Validators.confirmPassword(
                      () => _passwordCtrl.text,
                    ),
                    onSubmitted: (_) => _submit(),
                    enabled: !_loading,
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: 'Tạo tài khoản',
                    loading: _loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 8),
                  AuthSwitchPrompt(
                    question: 'Đã có tài khoản?',
                    action: 'Đăng nhập',
                    onTap: () => Navigator.pushReplacementNamed(
                      context,
                      AppRoutes.signIn,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
