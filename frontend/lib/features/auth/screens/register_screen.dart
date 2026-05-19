import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../home/screens/main_screen.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import 'login_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;

  void _register() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(localizationsProvider).locale.languageCode == 'ar'
                ? 'الرجاء ملء جميع الحقول'
                : 'Please fill in all fields',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final success = await _authService.register(name, email, password);

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (success) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainScreen()),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ref.read(localizationsProvider).locale.languageCode == 'ar'
                  ? 'فشل إنشاء الحساب، يرجى المحاولة مرة أخرى'
                  : 'Registration failed, please try again',
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(localizationsProvider);
    final isAr = l10n.locale.languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.background(context),
        appBar: AppBar(
          backgroundColor: AppColors.cardBackground(context),
          elevation: 0,
          centerTitle: false,
          automaticallyImplyLeading: false,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back,
              color: AppColors.textPrimary(context),
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            isAr ? 'إنشاء حساب جديد' : 'Create New Account',
            style: TextStyle(
              color: AppColors.textPrimary(context),
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'Tajawal',
            ),
          ),
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              
              // Name Field
              TextField(
                controller: _nameController,
                style: TextStyle(color: AppColors.textPrimary(context), fontSize: 16),
                decoration: InputDecoration(
                  hintText: isAr ? 'الاسم' : 'Name',
                  hintStyle: TextStyle(
                    color: AppColors.textSecondary(context).withOpacity(0.7),
                    fontSize: 15,
                  ),
                  prefixIcon: Icon(
                    Icons.person_outline, 
                    color: AppColors.textPrimary(context).withOpacity(0.6),
                    size: 22,
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.border(context).withOpacity(0.8),
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Email Field
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: AppColors.textPrimary(context), fontSize: 16),
                decoration: InputDecoration(
                  hintText: isAr ? 'البريد الإلكتروني' : 'Email',
                  hintStyle: TextStyle(
                    color: AppColors.textSecondary(context).withOpacity(0.7),
                    fontSize: 15,
                  ),
                  prefixIcon: Icon(
                    Icons.email_outlined, 
                    color: AppColors.textPrimary(context).withOpacity(0.6),
                    size: 22,
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.border(context).withOpacity(0.8),
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Password Field
              TextField(
                controller: _passwordController,
                obscureText: true,
                style: TextStyle(color: AppColors.textPrimary(context), fontSize: 16),
                decoration: InputDecoration(
                  hintText: isAr ? 'كلمة المرور' : 'Password',
                  hintStyle: TextStyle(
                    color: AppColors.textSecondary(context).withOpacity(0.7),
                    fontSize: 15,
                  ),
                  prefixIcon: Icon(
                    Icons.lock_outline, 
                    color: AppColors.textPrimary(context).withOpacity(0.6),
                    size: 22,
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.border(context).withOpacity(0.8),
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              
              const SizedBox(height: 48),
              
              // Pill-Shaped Soft Green Button
              _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1B3B2B) : const Color(0xFFF3F7F4),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.12),
                          width: 1,
                        ),
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        onPressed: _register,
                        child: Text(
                          isAr ? 'تسجيل' : 'Register',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
              
              const SizedBox(height: 24),
              
              // Redirect to Login
              TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                  );
                },
                child: Text(
                  isAr ? 'لديك حساب بالفعل؟ تسجيل الدخول' : 'Already have an account? Login',
                  style: TextStyle(
                    color: AppColors.textSecondary(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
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
