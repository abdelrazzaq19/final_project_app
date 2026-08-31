import 'package:final_project_app/screens/auth/signup_screen.dart';
import 'package:final_project_app/screens/home/home_screen.dart';
import 'package:final_project_app/services/auth_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:final_project_app/widgets/custom_buttons.dart';
import 'package:final_project_app/widgets/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final authService = context.read<AuthService>();

    try {
      final user = await authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (user != null) {
        await authService.connectRealtime(user);
        if (!mounted) return;
        _showMessage(AppConstants.loginSuccess);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
        return;
      }
    } catch (e) {
      if (mounted) _showMessage(e.toString(), isError: true);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _navigateToSignUp() {
    // pushReplacement so bouncing between login and sign up does not build an
    // ever-growing navigation stack.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SignupScreen()),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppTheme.danger : AppTheme.success,
          duration: Duration(seconds: isError ? 4 : 2),
        ),
      );
  }

  Future<void> _showForgotPasswordDialog() async {
    final emailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final authService = context.read<AuthService>();

    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your email address and we will send you a password '
              'reset link.',
            ),
            const SizedBox(height: AppTheme.spaceM),
            CustomTextField(
              controller: emailController,
              hintText: 'Email',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = emailController.text.trim();
              if (value.isEmpty) return;
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );

    emailController.dispose();
    if (email == null) return;

    try {
      await authService.resetPassword(email);
      if (mounted) _showMessage('Password reset email sent!');
    } catch (e) {
      if (mounted) _showMessage(e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppTheme.brandGradient(brightness)),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.spaceL),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.forum_rounded,
                          size: 44,
                          color: AppTheme.seed,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceL),
                      const Text(
                        'Welcome back',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceS),
                      Text(
                        'Sign in to continue',
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceXL),
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spaceL),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLarge,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            CustomTextField(
                              controller: _emailController,
                              hintText: 'Email',
                              prefixIcon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              validator: TextFieldValidators.email,
                              onSubmitted: (_) => _passwordFocus.requestFocus(),
                            ),
                            const SizedBox(height: AppTheme.spaceM),
                            CustomTextField(
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              hintText: 'Password',
                              prefixIcon: Icons.lock_outline,
                              isPassword: true,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              validator: TextFieldValidators.password,
                              onSubmitted: (_) => _login(),
                            ),
                            const SizedBox(height: AppTheme.spaceXS),
                            Align(
                              alignment: Alignment.centerRight,
                              child: CustomTextButton(
                                text: 'Forgot password?',
                                onPressed: _showForgotPasswordDialog,
                              ),
                            ),
                            const SizedBox(height: AppTheme.spaceM),
                            CustomButtons(
                              text: 'Log in',
                              onPressed: _login,
                              isLoading: _isLoading,
                            ),
                            const SizedBox(height: AppTheme.spaceS),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Don't have an account?",
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                CustomTextButton(
                                  text: 'Sign up',
                                  onPressed: _navigateToSignUp,
                                ),
                              ],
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
      ),
    );
  }
}
