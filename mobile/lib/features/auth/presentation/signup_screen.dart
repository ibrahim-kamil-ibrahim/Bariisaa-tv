import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/styles.dart';
import '../domain/auth_state.dart';
import 'auth_cubit.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  int _step = 0;
  final _pageController = PageController();

  // Step 1: Name
  final _nameController = TextEditingController();
  // Step 4: Username + Password
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  // Step 2: Age
  final _ageController = TextEditingController();

  late final FixedExtentScrollController _ageScrollController;

  String? _selectedGender;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _ageController.text = '11';
    _ageScrollController = FixedExtentScrollController(initialItem: 8);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _ageController.dispose();
    _ageScrollController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_step < 3) {
      setState(() => _step++);
      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevStep() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_step > 0) {
      setState(() => _step--);
      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  bool _validateCurrentStep() {
    switch (_step) {
      case 0:
        if (_nameController.text.trim().length < 2) {
          _showError('Please enter your name');
          return false;
        }
        return true;
      case 1:
        final age = int.tryParse(_ageController.text);
        if (age == null || age < 3 || age > 17) {
          _showError('Please select a valid age (3-17)');
          return false;
        }
        return true;
      case 2:
        if (_selectedGender == null) {
          _showError('Please select your gender');
          return false;
        }
        return true;
      case 3:
        return _validateAccountStep();
      default:
        return true;
    }
  }

  bool _validateAccountStep() {
    final username = _usernameController.text.trim();
    if (username.length < 3) {
      _showError('Username must be at least 3 characters');
      return false;
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
      _showError('Username can only contain letters, numbers, and underscores');
      return false;
    }
    if (_passwordController.text.length < 8) {
      _showError('Password must be at least 8 characters');
      return false;
    }
    return true;
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  void _submit() {
    if (!_validateCurrentStep()) return;
    final name = _nameController.text.trim();
    final age = int.tryParse(_ageController.text);
    final avatar = _selectedGender == 'GIRL' ? '👧' : '👦';
    context.read<AuthCubit>().signupUsername(
      name: name,
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      age: age,
      gender: _selectedGender,
      avatar: avatar,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          context.go(AppRoutes.discovery);
        } else if (state is AuthError) {
          _showError(state.message);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.white,
                        foregroundColor: AppTheme.darkNavy,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _step > 0 ? _prevStep : () => context.pop(),
                      icon: const AppIcon(AppIcons.arrow_back_ios_new, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Step ${_step + 1} of 4',
                            style: AppStyles.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkNavy.withValues(
                                alpha: 0.7,
                              ),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _buildProgressIndicator(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStep1Name(),
                    _buildStep2Age(),
                    _buildStep3Gender(),
                    _buildStep5Account(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Row(
      children: List.generate(4, (i) {
        final isActive = i <= _step;
        return Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            height: 6,
            decoration: BoxDecoration(
              color: isActive ? AppTheme.deepNavy : AppTheme.white,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        );
      }),
    );
  }

  Widget _stepHeroHeader(String greeting) {
    final asset = _selectedGender == 'GIRL'
        ? 'assets/images/signup_girl.gif'
        : 'assets/images/signup_boy.gif';
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: Image.asset(
              asset,
              fit: BoxFit.contain,
              color: AppTheme.offWhite,
              colorBlendMode: BlendMode.multiply,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            greeting,
            textAlign: TextAlign.center,
            style: AppStyles.baloo2(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkNavy,
              height: 1.05,
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 4, bottom: 8),
            height: 4,
            width: 110,
            decoration: BoxDecoration(
              color: AppTheme.sunnyYellow,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }

  /// Shared white card shell for every signup step.
  Widget _stepCard({required Widget child}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.offWhite,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: AppTheme.darkNavy.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: child,
      ),
    );
  }

  // ── Step 1: Full Name ────────────────────────────────────────────────────────

  Widget _buildStep1Name() {
    return _stepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stepHeroHeader('Hi friend!'),
                  Center(
                    child: Text(
                      "What's your name?",
                      textAlign: TextAlign.center,
                      style: AppStyles.baloo2(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      "Let's get to know you!",
                      textAlign: TextAlign.center,
                      style: AppStyles.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.charcoal,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildLabel('Full Name'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    cursorColor: AppTheme.sunnyYellow,
                    style: AppStyles.nunito(
                      fontSize: 16,
                      color: AppTheme.darkNavy,
                    ),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      'Enter your full name',
                      icon: AppIcons.face_outlined,
                    ),
                    autofocus: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildContinueButton(() {
            if (_validateCurrentStep()) _nextStep();
          }),
        ],
      ),
    );
  }

  // ── Step 2: Age ──────────────────────────────────────────────────────────────

  Widget _buildStep2Age() {
    return _stepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepHeroHeader('Pick your age!'),
          Center(
            child: Text(
              'How old are you?',
              textAlign: TextAlign.center,
              style: AppStyles.baloo2(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Pick your age from the wheel',
              textAlign: TextAlign.center,
              style: AppStyles.nunito(fontSize: 15, color: AppTheme.charcoal),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.softGrey),
              ),
              child: ListWheelScrollView.useDelegate(
                controller: _ageScrollController,
                itemExtent: 56,
                physics: const FixedExtentScrollPhysics(),
                diameterRatio: 1.6,
                useMagnifier: true,
                magnification: 1.15,
                onSelectedItemChanged: (i) {
                  _ageController.text = '${i + 3}';
                },
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: 15,
                  builder: (context, i) {
                    final age = i + 3;
                    return Center(
                      child: Text(
                        '$age',
                        style: AppStyles.baloo2(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildContinueButton(() {
            if (_validateCurrentStep()) _nextStep();
          }),
        ],
      ),
    );
  }

  // ── Step 3: Gender ───────────────────────────────────────────────────────────

  Widget _buildStep3Gender() {
    return _stepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stepHeroHeader('You do you!'),
                  Center(
                    child: Text(
                      "What's your gender?",
                      textAlign: TextAlign.center,
                      style: AppStyles.baloo2(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildGenderCard(
                          'Boy',
                          'assets/images/signup_boy.gif',
                          'BOY',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildGenderCard(
                          'Girl',
                          'assets/images/signup_girl.gif',
                          'GIRL',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildContinueButton(() {
            if (_validateCurrentStep()) _nextStep();
          }),
        ],
      ),
    );
  }

  Widget _buildGenderCard(String label, String assetPath, String value) {
    final selected = _selectedGender == value;
    final cardBg = selected
        ? AppTheme.sunnyYellow.withValues(alpha: 0.25)
        : AppTheme.white;
    return GestureDetector(
      onTap: () => setState(() {
        _selectedGender = value;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppTheme.sunnyYellow : AppTheme.softGrey,
            width: selected ? 2.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppTheme.sunnyYellow.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                assetPath,
                height: 86,
                fit: BoxFit.contain,
                color: cardBg,
                colorBlendMode: BlendMode.multiply,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: AppStyles.baloo2(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: selected ? AppTheme.darkNavy : AppTheme.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 4: Account (Username + Password) ──────────────────────────────────────

  Widget _buildStep5Account() {
    return _stepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stepHeroHeader('Grown-up step'),
                  Center(
                    child: Text(
                      'Create your account',
                      textAlign: TextAlign.center,
                      style: AppStyles.baloo2(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      'Pick a username and set your password',
                      textAlign: TextAlign.center,
                      style: AppStyles.nunito(
                        fontSize: 15,
                        color: AppTheme.charcoal,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _buildLabel('Username'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _usernameController,
                    style: AppStyles.nunito(
                      fontSize: 15,
                      color: AppTheme.darkNavy,
                    ),
                    textCapitalization: TextCapitalization.none,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      'Choose a username',
                      icon: AppIcons.alternate_email_rounded,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildLabel('Password'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _passwordController,
                    style: AppStyles.nunito(
                      fontSize: 15,
                      color: AppTheme.darkNavy,
                    ),
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: _inputDecoration(
                      'At least 8 characters',
                      icon: AppIcons.lock_outline_rounded,
                    ).copyWith(
                      suffixIcon: IconButton(
                        icon: AppIcon(
                          _obscurePassword
                              ? AppIcons.visibility_off_rounded
                              : AppIcons.visibility_rounded,
                          color: AppTheme.silver,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) {
              final loading = state is AuthSignupLoading;
              return SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.sunnyYellow,
                    foregroundColor: AppTheme.deepNavy,
                    elevation: 0,
                    shadowColor: AppTheme.sunnyYellow.withValues(alpha: 0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: loading ? null : _submit,
                  child: loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppTheme.deepNavy,
                          ),
                        )
                      : Text(
                          'Create Account',
                          style: AppStyles.baloo2(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.deepNavy,
                          ),
                        ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Your parent may need to help with this step.',
              textAlign: TextAlign.center,
              style: AppStyles.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.silver,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Shared ───────────────────────────────────────────────────────────────────

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: AppStyles.nunito(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: AppTheme.charcoal,
        letterSpacing: 0.4,
      ),
    );
  }

  Widget _buildContinueButton(VoidCallback onPressed) {
    return AnimatedPrimaryButton(
      label: 'Continue',
      height: 56,
      borderRadius: 999,
      backgroundColor: CalmTokens.sunshine,
      textColor: CalmTokens.ink,
      onPressed: onPressed,
    );
  }

  InputDecoration _inputDecoration(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppStyles.nunito(fontSize: 14, color: CalmTokens.inkMuted),
      prefixIcon: icon != null
          ? AppIcon(icon, color: AppTheme.darkNavy, size: 22)
          : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: Color(0xFF2B6CB0), width: 1.6),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: Color(0xFF2B6CB0), width: 1.6),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: Color(0xFF2B6CB0), width: 2.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.errorRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.errorRed, width: 2),
      ),
      errorStyle: AppStyles.nunito(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppTheme.errorRed,
      ),
    );
  }
}
