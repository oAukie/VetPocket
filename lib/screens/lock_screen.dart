import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/app_lock_service.dart';
import '../services/biometric_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Full-screen PIN keypad gate shown when App Lock is enabled and locked.
class LockScreen extends StatefulWidget {
  final VoidCallback? onBiometricUnlocked;

  const LockScreen({super.key, this.onBiometricUnlocked});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen>
    with SingleTickerProviderStateMixin {
  static const int _minPinLength = 4;
  static const int _maxPinLength = 8;

  late final AnimationController _shakeController;
  String _pin = '';
  String? _errorMessage;
  bool _biometricAvailable = false;
  bool _biometricBusy = false;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _initBiometrics();
  }

  Future<void> _initBiometrics() async {
    final canAuth = await BiometricService.canAuthenticate();
    if (!mounted) return;
    final biometricEnabled = context.read<AppState>().biometricEnabled;
    if (canAuth && biometricEnabled) {
      setState(() => _biometricAvailable = true);
      await _authenticateWithBiometrics();
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    if (_biometricBusy) return;
    setState(() {
      _biometricBusy = true;
      _errorMessage = null;
    });
    final ok = await BiometricService.authenticate(
      title: 'Unlock ${AppConstants.appName}',
      subtitle: 'Confirm your identity to access your pets',
    );
    if (!mounted) return;
    setState(() => _biometricBusy = false);
    if (ok) {
      HapticFeedback.lightImpact();
      widget.onBiometricUnlocked?.call();
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _triggerError([String message = 'Incorrect PIN. Please try again.']) {
    HapticFeedback.heavyImpact();
    setState(() {
      _errorMessage = message;
      _pin = '';
    });
    _shakeController.forward(from: 0);
  }

  void _onDigit(String digit) {
    if (_pin.length >= _maxPinLength) return;
    HapticFeedback.lightImpact();

    final nextPin = '$_pin$digit';
    setState(() {
      _pin = nextPin;
      _errorMessage = null;
    });

    if (nextPin.length >= _minPinLength) {
      final unlocked = context.read<AppState>().verifyAndUnlock(nextPin);
      if (!unlocked && nextPin.length == _maxPinLength) {
        _triggerError();
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorMessage = null;
    });
  }

  void _onClear() {
    if (_pin.isEmpty && _errorMessage == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = '';
      _errorMessage = null;
    });
  }

  void _onUnlockPressed() {
    if (_pin.length < _minPinLength) return;
    final unlocked = context.read<AppState>().verifyAndUnlock(_pin);
    if (!unlocked) {
      _triggerError();
    }
  }

  Widget _buildKeyButton({
    required BuildContext context,
    required Widget child,
    required VoidCallback? onTap,
    String? tooltip,
    bool subtle = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = subtle
        ? Colors.transparent
        : (isDark ? AppColors.darkSurface : AppColors.warmSurface);
    final borderColor = subtle
        ? Colors.transparent
        : (isDark ? const Color(0xFF283B39) : const Color(0xFFE0EAE7));

    Widget button = Material(
      color: bgColor,
      shape: CircleBorder(
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 72,
          height: 72,
          child: Center(child: child),
        ),
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip, child: button);
    }

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: tooltip,
      child: DefaultTextStyle(
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w600,
          color: cs.onSurface,
        ),
        child: button,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dotCount = math.max(_minPinLength, _pin.length);
    final canSubmit = _pin.length >= _minPinLength;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - 40),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.tealPrimary,
                              AppColors.tealDeep,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.tealPrimary.withValues(
                                alpha: isDark ? 0.3 : 0.22,
                              ),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.lock_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        AppConstants.appName,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Enter your PIN to unlock',
                        style: TextStyle(
                          fontSize: 14,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 28),
                      AnimatedBuilder(
                        animation: _shakeController,
                        builder: (context, child) {
                          final t = _shakeController.value;
                          final offsetX =
                              math.sin(t * math.pi * 4) * (1 - t) * 12;
                          return Transform.translate(
                            offset: Offset(offsetX, 0),
                            child: child,
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(dotCount, (i) {
                            final filled = i < _pin.length;
                            final hasError = _errorMessage != null;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              margin: const EdgeInsets.symmetric(horizontal: 7),
                              width: filled ? 15 : 13,
                              height: filled ? 15 : 13,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hasError
                                    ? cs.error
                                    : (filled
                                        ? cs.primary
                                        : Colors.transparent),
                                border: Border.all(
                                  color: hasError
                                      ? cs.error
                                      : (filled
                                          ? cs.primary
                                          : cs.outlineVariant),
                                  width: 2,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 22,
                        child: _errorMessage != null
                            ? Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: cs.error,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            : Text(
                                _pin.isEmpty
                                    ? '4–8 digits'
                                    : '${_pin.length} digit${_pin.length == 1 ? '' : 's'} entered',
                                style: TextStyle(
                                  color: cs.onSurfaceVariant,
                                  fontSize: 12.5,
                                ),
                              ),
                      ),
                      const SizedBox(height: 24),
                      Column(
                        children: [
                          for (final row in const [
                            ['1', '2', '3'],
                            ['4', '5', '6'],
                            ['7', '8', '9'],
                          ]) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: row
                                  .map(
                                    (digit) => _buildKeyButton(
                                      context: context,
                                      onTap: () => _onDigit(digit),
                                      tooltip: digit,
                                      child: Text(digit),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 14),
                          ],
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildKeyButton(
                                context: context,
                                onTap: _pin.isEmpty ? null : _onClear,
                                tooltip: 'Clear',
                                subtle: true,
                                child: Text(
                                  'Clear',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: _pin.isEmpty
                                        ? cs.onSurfaceVariant
                                            .withValues(alpha: 0.4)
                                        : cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              _buildKeyButton(
                                context: context,
                                onTap: () => _onDigit('0'),
                                tooltip: '0',
                                child: const Text('0'),
                              ),
                              _buildKeyButton(
                                context: context,
                                onTap: _pin.isEmpty ? null : _onBackspace,
                                tooltip: 'Backspace',
                                subtle: true,
                                child: Icon(
                                  Icons.backspace_outlined,
                                  size: 24,
                                  color: _pin.isEmpty
                                      ? cs.onSurfaceVariant
                                          .withValues(alpha: 0.4)
                                      : cs.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      SizedBox(
                        width: 220,
                        child: FilledButton.icon(
                          onPressed: canSubmit ? _onUnlockPressed : null,
                          icon: const Icon(Icons.lock_open_rounded, size: 18),
                          label: const Text('Unlock'),
                        ),
                      ),
                      if (_biometricAvailable) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: 240,
                          child: FilledButton.tonalIcon(
                            onPressed: _biometricBusy
                                ? null
                                : _authenticateWithBiometrics,
                            icon: _biometricBusy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.fingerprint_rounded,
                                    size: 22,
                                  ),
                            label: const Text('Unlock with Biometrics'),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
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

/// Dialog helper for configuring and enabling a 4–8 digit App Lock PIN.
Future<void> showSetupPinDialog(BuildContext context) async {
  final state = context.read<AppState>();
  final pinCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  String? errorText;
  bool obscure = true;
  bool saving = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        Future<void> submit() async {
          if (saving) return;
          final pin = pinCtrl.text.trim();
          final confirm = confirmCtrl.text.trim();

          if (!AppLockService.isValidPin(pin)) {
            setLocal(() => errorText = 'Enter a 4 to 8 digit PIN.');
            return;
          }
          if (pin != confirm) {
            setLocal(() => errorText = 'PINs do not match.');
            return;
          }

          setLocal(() {
            saving = true;
            errorText = null;
          });
          await state.enableAppLock(pin);
          if (ctx.mounted) {
            Navigator.of(ctx).pop();
          }
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('App Lock PIN enabled.')),
            );
          }
        }

        return AlertDialog(
          title: const Text('Set App Lock PIN'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose a 4–8 digit PIN to lock ${AppConstants.appName} on this device.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: pinCtrl,
                  autofocus: true,
                  obscureText: obscure,
                  maxLength: 8,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'New PIN (4–8 digits)',
                    counterText: '',
                    suffixIcon: IconButton(
                      tooltip: obscure ? 'Show PIN' : 'Hide PIN',
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setLocal(() => obscure = !obscure),
                    ),
                  ),
                  onChanged: (_) {
                    if (errorText != null) setLocal(() => errorText = null);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  obscureText: obscure,
                  maxLength: 8,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Confirm PIN',
                    counterText: '',
                  ),
                  onChanged: (_) {
                    if (errorText != null) setLocal(() => errorText = null);
                  },
                  onSubmitted: (_) => submit(),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorText!,
                    style: TextStyle(
                      color: Theme.of(ctx).colorScheme.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving ? null : submit,
              child: const Text('Save PIN'),
            ),
          ],
        );
      },
    ),
  );

  pinCtrl.dispose();
  confirmCtrl.dispose();
}
