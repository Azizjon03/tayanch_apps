import 'dart:async';
import 'dart:io';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import '../../Common/constant_message/constant_message.dart';
import '../../helper/router/app_router.dart';
import '../../services/environment_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import 'bloc/login_bloc.dart';
import 'bloc/login_event.dart';
import 'bloc/login_state.dart';

@RoutePage()
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneFocus = FocusNode();
  final _passwordFocus = FocusNode();
  late final LoginBloc _loginBloc;

  final _phoneMask = MaskTextInputFormatter(
    mask: '(##) ### ## ##',
    filter: {'#': RegExp(r'[0-9]')},
  );

  final EnvironmentManager _envManager = EnvironmentManager();
  Timer? _longPressTimer;
  Timer? _tapTimer;
  int _tapCount = 0;

  bool _isPhoneError = false;
  bool _isPasswordError = false;
  bool _passwordVisible = false;

  @override
  void initState() {
    super.initState();
    _loginBloc = LoginBloc();
    _phoneController.addListener(_resetErrors);
    _passwordController.addListener(_resetErrors);
  }

  void _resetErrors() {
    if (_isPhoneError || _isPasswordError) {
      setState(() {
        _isPhoneError = false;
        _isPasswordError = false;
      });
    }
  }

  @override
  void dispose() {
    _longPressTimer?.cancel();
    _tapTimer?.cancel();
    _loginBloc.close();
    _phoneController.dispose();
    _passwordController.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _onTripleTap() {
    _tapCount++;
    _tapTimer?.cancel();
    _tapTimer = Timer(const Duration(milliseconds: 500), () => _tapCount = 0);
    if (_tapCount >= 3) {
      _tapCount = 0;
      _showEnvironmentDialog();
    }
  }

  void _onLongPressStart() {
    final start = DateTime.now().millisecondsSinceEpoch;
    _longPressTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - start;
      if (elapsed >= 3000) {
        timer.cancel();
        _showEnvironmentDialog();
      }
    });
  }

  void _onLongPressEnd() => _longPressTimer?.cancel();

  Future<void> _showEnvironmentDialog() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('test_menu'.tr()),
        content: Text('${'current_mode'.tr()}: ${_envManager.currentMode}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () async {
              await _envManager.toggleMode();
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'switched_to'.tr(args: [_envManager.currentMode]),
                  ),
                  backgroundColor: _envManager.isTestMode
                      ? Colors.orange
                      : Colors.green,
                ),
              );
            },
            child: Text(
              _envManager.isTestMode
                  ? 'switch_to_production'.tr()
                  : 'switch_to_test'.tr(),
            ),
          ),
        ],
      ),
    );
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
      _loginBloc.add(
        LoginButtonPressed(
          phoneNumber: '998$digits',
          password: _passwordController.text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _loginBloc,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) SystemNavigator.pop();
        },
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: BlocListener<LoginBloc, LoginState>(
                listener: (context, state) {
                  if (state is LoginFailure) {
                    setState(() {
                      _isPhoneError = true;
                      _isPasswordError = true;
                    });
                    ErrorMessage.show(context, state.error);
                  } else if (state is LoginSuccess) {
                    SuccessMessage.show(context, "login_successful".tr());
                    context.router.push(MainRoute());
                  }
                },
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.contentPadding,
                      ),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight),
                        child: IntrinsicHeight(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: AppSpacing.xxxl),
                              _brandHeader(),
                              const Spacer(),
                              Form(key: _formKey, child: _fields()),
                              const Spacer(),
                              _submitButton(),
                              SizedBox(height: Platform.isIOS ? 30 : AppSpacing.lg),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandHeader() {
    return GestureDetector(
      onTap: _onTripleTap,
      onLongPressStart: (_) => _onLongPressStart(),
      onLongPressEnd: (_) => _onLongPressEnd(),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Container(
          height: 72,
          width: 72,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.gold, width: 1.2),
          ),
          alignment: Alignment.center,
          child: ClipOval(
            child: Image.asset(
              'assets/app_logo/sguard.jpg',
              height: 72,
              width: 72,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }

  Widget _fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel("login_phone_title".tr()),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _phoneController,
          focusNode: _phoneFocus,
          autofocus: false,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(9),
            _phoneMask,
          ],
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          style: AppTextStyles.bodyLarge,
          decoration: InputDecoration(
            hintText: '(90) 123 45 67',
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 16, right: 8),
              child: Text(
                '+998',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            errorText: _isPhoneError ? '' : null,
            errorStyle: const TextStyle(height: 0),
            suffixIcon: _phoneController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 20),
                    color: AppColors.textMuted,
                    onPressed: () => setState(() => _phoneController.clear()),
                  )
                : null,
          ),
          onChanged: (text) {
            final digits = text.replaceAll(RegExp(r'\D'), '');
            if (digits.length == 9) _passwordFocus.requestFocus();
            setState(() {});
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        _fieldLabel("login_password_title".tr()),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _passwordController,
          focusNode: _passwordFocus,
          obscureText: !_passwordVisible,
          textInputAction: TextInputAction.done,
          style: AppTextStyles.bodyLarge,
          onChanged: (_) => setState(() {}),
          onFieldSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: '••••••',
            errorText: _isPasswordError ? '' : null,
            errorStyle: const TextStyle(height: 0),
            suffixIcon: IconButton(
              icon: Icon(
                _passwordVisible ? Icons.visibility_off : Icons.visibility,
                size: 22,
              ),
              color: AppColors.textMuted,
              onPressed: () =>
                  setState(() => _passwordVisible = !_passwordVisible),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) => Text(
        text,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.textSecondary,
        ),
      );

  Widget _submitButton() {
    return BlocBuilder<LoginBloc, LoginState>(
      builder: (context, state) {
        final isLoading = state is LoginLoading;
        final isFilled = _phoneController.text.isNotEmpty &&
            _passwordController.text.isNotEmpty;
        return AppButton(
          label: "login_button".tr(),
          loading: isLoading,
          onPressed: (isFilled && !isLoading) ? _submit : null,
        );
      },
    );
  }
}
