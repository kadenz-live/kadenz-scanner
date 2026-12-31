import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_services.dart';
import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/type.dart';
import 'event_picker_screen.dart';
import 'no_door_view.dart';

enum _Step { password, code, recovery, passkeyOnly, noDoor }

/// Signing in: password, then the second step where the account has one.
///
/// With [relogin] it is the sign-in after an ended session: the address is
/// filled in and [waiting] entries are still on the phone.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.services,
    this.relogin = false,
    this.waiting = 0,
    this.onSignedIn,
  });

  final AppServices services;
  final bool relogin;
  final int waiting;

  /// Defaults to opening the event picker.
  final void Function(BuildContext context)? onSignedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _recovery = TextEditingController();
  final _codeFocus = FocusNode();

  _Step _step = _Step.password;
  SecondFactorRequired? _challenge;
  PendingSession? _pending;
  bool _busy = false;
  bool _showPassword = false;
  String? _error;
  String? _emailError;
  String? _passwordError;
  String? _recoveryError;

  AuthService get _auth => widget.services.auth;

  @override
  void initState() {
    super.initState();
    if (widget.relogin) unawaited(_fillEmail());
  }

  Future<void> _fillEmail() async {
    final user = await _auth.currentUser();
    if (mounted && user != null && _email.text.isEmpty) {
      _email.text = user.email;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _auth.language = AppLocalizations.of(context)!.localeName;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    _recovery.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _done() {
    final next = widget.onSignedIn;
    if (next != null) {
      next(context);
    } else {
      openEventPicker(context, widget.services);
    }
  }

  Future<void> _run(Future<void> Function() step) async {
    if (_busy) return;
    final l = AppLocalizations.of(context)!;
    setState(() {
      _busy = true;
      _error = null;
      _emailError = _passwordError = _recoveryError = null;
    });
    try {
      await step();
      if (mounted) _done();
    } on SecondFactorRequired catch (challenge) {
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        // Offer the password to the password manager before it is gone.
        TextInput.finishAutofillContext();
        _password.clear();
        _code.clear();
        _recovery.clear();
        _step = challenge.hasTotp
            ? _Step.code
            : challenge.hasRecoveryCode
            ? _Step.recovery
            : _Step.passkeyOnly;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _refused(l, e));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _code.clear();
        _error = l.loginNoNetwork;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refused(AppLocalizations l, AuthException e) {
    _code.clear();
    switch (e.problem) {
      case AuthProblem.noScanAccess:
        _pending = e.pending;
        _step = _Step.noDoor;
        return;
      case AuthProblem.codeExpired:
        _step = _Step.password;
        _password.clear();
        _error = l.codeExpired;
        return;
      case AuthProblem.wrongCredentials:
        _passwordError = l.loginWrong;
      case AuthProblem.wrongCode:
        if (_step == _Step.recovery) {
          _recoveryError = l.codeWrong;
        } else {
          _error = l.codeWrong;
        }
      case AuthProblem.codeUnreadable:
        _error = l.codeUnreadable;
      case AuthProblem.locked:
        _error = l.loginLocked;
      case AuthProblem.tooManyTries:
        _error = l.loginTooMany;
      case AuthProblem.unexpected:
        _error = e.message ?? l.loginFailed;
    }
  }

  Future<void> _signIn() async {
    final missing = AppLocalizations.of(context)!.fieldMissing;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() {
        _error = null;
        _emailError = email.isEmpty ? missing : null;
        _passwordError = _password.text.isEmpty ? missing : null;
      });
      return;
    }
    await _run(() => _auth.signIn(email, _password.text));
  }

  Future<void> _sendCode(String code) async {
    if (code.length != 6) return;
    await _run(() => _auth.verifySecondFactor(_challenge!, totp: code));
    if (!mounted || _step != _Step.code) return;
    // The field takes the focus only once it is enabled again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _codeFocus.requestFocus();
    });
  }

  Future<void> _sendRecovery() async {
    final code = _recovery.text.trim();
    if (code.isEmpty) {
      setState(() {
        _error = null;
        _recoveryError = AppLocalizations.of(context)!.fieldMissing;
      });
      return;
    }
    await _run(() => _auth.verifySecondFactor(_challenge!, recoveryCode: code));
  }

  void _backToPassword() => setState(() {
    _step = _Step.password;
    _challenge = null;
    _error = null;
  });

  Future<void> _leaveNoDoor() async {
    final pending = _pending;
    _pending = null;
    if (pending != null) unawaited(_auth.discardPending(pending));
    _password.clear();
    _backToPassword();
  }

  Future<void> _forgot() {
    final l = AppLocalizations.of(context)!;
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: KadenzBrand.card,
        scrollable: true,
        title: Text(
          l.loginForgot,
          style: KadenzBrand.display(30, color: KadenzBrand.paper),
        ),
        content: Text(l.loginForgotBody, style: KadenzBrand.text(17)),
        actions: [LinkButton(l.gotIt, onPressed: () => Navigator.pop(context))],
      ),
    );
  }

  Widget _errorLine() {
    final error = _error;
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Semantics(
        liveRegion: true,
        child: Text(
          error,
          style: KadenzBrand.text(
            16,
            weight: FontWeight.w600,
            color: KadenzBrand.problem,
          ),
        ),
      ),
    );
  }

  Widget _lead(String text) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Text(text, style: KadenzBrand.text(17, color: KadenzBrand.soft)),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return PopScope(
      // An ended session is left by signing in or signing out, nothing else.
      canPop: !widget.relogin && _step == _Step.password,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && (_step == _Step.code || _step == _Step.recovery)) {
          _backToPassword();
        }
      },
      child: Scaffold(
        body: switch (_step) {
          _Step.password => _passwordStep(l),
          _Step.code => _codeStep(l),
          _Step.recovery => _recoveryStep(l),
          _Step.passkeyOnly => _passkeyStep(l),
          _Step.noDoor => NoDoorView(
            email: _email.text.trim(),
            busy: _busy,
            onReload: () => unawaited(
              _run(() async {
                final pending = _pending;
                if (pending != null) {
                  await _auth.completePending(pending);
                } else {
                  await _auth.signIn(_email.text.trim(), _password.text);
                }
              }),
            ),
            onSignOut: () => unawaited(_leaveNoDoor()),
          ),
        },
      ),
    );
  }

  Widget _passwordStep(AppLocalizations l) {
    final relogin = widget.relogin;
    return DoorPage(
      top: [
        if (!relogin) ...[
          const SizedBox(height: 10),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Wordmark(height: 38),
          ),
          const SizedBox(height: 26),
          Headline(l.loginHeadline),
          _lead(l.loginLead),
        ] else ...[
          const SizedBox(height: 10),
          Headline(l.reloginHeadline),
          _lead(
            [
              l.reloginLead,
              if (widget.waiting > 0) l.reloginWaiting(widget.waiting),
            ].join(' '),
          ),
        ],
      ],
      bottom: [
        const SizedBox(height: 24),
        AutofillGroup(
          child: Column(
            children: [
              PillField(
                label: l.loginEmail,
                controller: _email,
                error: _emailError,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
              ),
              const SizedBox(height: 14),
              PillField(
                label: l.loginPassword,
                controller: _password,
                error: _passwordError,
                obscure: !_showPassword,
                textInputAction: TextInputAction.go,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => unawaited(_signIn()),
                suffix: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 14),
                  child: LinkButton(
                    _showPassword ? l.loginHide : l.loginShow,
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),
            ],
          ),
        ),
        _errorLine(),
        const SizedBox(height: 20),
        PrimaryButton(
          relogin ? l.reloginButton : l.loginButton,
          onPressed: () => unawaited(_signIn()),
          busy: _busy,
        ),
        if (!relogin)
          LinkButton(l.loginForgot, onPressed: () => unawaited(_forgot()))
        else
          LinkButton(l.signOut, onPressed: () => unawaited(_signOutInstead())),
      ],
    );
  }

  Future<void> _signOutInstead() async {
    await widget.services.signOut();
    if (!mounted) return;
    unawaited(
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => LoginScreen(services: widget.services),
        ),
        (_) => false,
      ),
    );
  }

  Widget _codeStep(AppLocalizations l) {
    final challenge = _challenge!;
    return DoorPage(
      top: [
        BackLink(l.back, onPressed: _backToPassword),
        const SizedBox(height: 10),
        Headline(l.codeHeadline),
        _lead(l.codeLead),
        const SizedBox(height: 26),
        _CodeBoxes(
          controller: _code,
          focusNode: _codeFocus,
          label: [l.codeFieldLabel, ?_error].join('. '),
          enabled: !_busy,
          onChanged: (value) => unawaited(_sendCode(value)),
        ),
        _errorLine(),
        if (_busy)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Center(
              child: CircularProgressIndicator(semanticsLabel: l.loading),
            ),
          ),
        if (challenge.hasRecoveryCode)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: LinkButton(
                l.codeOtherWay,
                onPressed: () => setState(() {
                  _step = _Step.recovery;
                  _error = null;
                }),
              ),
            ),
          ),
      ],
    );
  }

  Widget _recoveryStep(AppLocalizations l) => DoorPage(
    top: [
      BackLink(l.back, onPressed: _backToPassword),
      const SizedBox(height: 10),
      Headline(l.recoveryHeadline),
      _lead(l.recoveryLead),
      const SizedBox(height: 26),
      PillField(
        label: l.recoveryLabel,
        controller: _recovery,
        error: _recoveryError,
        accent: true,
        autofocus: true,
        textInputAction: TextInputAction.go,
        onSubmitted: (_) => unawaited(_sendRecovery()),
      ),
      _errorLine(),
      const SizedBox(height: 20),
      PrimaryButton(
        l.recoveryConfirm,
        onPressed: () => unawaited(_sendRecovery()),
        busy: _busy,
      ),
      if (_challenge!.hasTotp)
        LinkButton(
          l.recoveryUseApp,
          onPressed: () => setState(() {
            _step = _Step.code;
            _error = null;
          }),
        ),
    ],
  );

  Widget _passkeyStep(AppLocalizations l) => DoorPage(
    top: [
      BackLink(l.back, onPressed: _backToPassword),
      const SizedBox(height: 10),
      Headline(l.passkeyHeadline, live: true),
      _lead(l.passkeyBody),
    ],
  );
}

/// The wordmark without the empty margin of its image file.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.height});

  /// Height of the letters.
  final double height;

  // The drawn part of `wordmark.png`, 1024 x 695, lies centred in it.
  static const double _width = 882 / 1024;
  static const double _height = 284 / 695;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Align(
      widthFactor: _width,
      heightFactor: _height,
      child: Image.asset(
        'assets/brand/wordmark.png',
        height: height / _height,
        semanticLabel: 'Kadenz',
      ),
    ),
  );
}

/// Six boxes over one real, invisible text field, so that the keyboard, paste,
/// autofill and screen readers work as they do anywhere.
class _CodeBoxes extends StatelessWidget {
  const _CodeBoxes({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.onChanged,
    required this.enabled,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ExcludeSemantics(
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 66),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: i == value.text.length
                          ? Border.all(color: KadenzBrand.bronze, width: 3)
                          : Border.all(color: KadenzBrand.muted, width: 1.5),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        i < value.text.length ? value.text[i] : ' ',
                        style: KadenzBrand.display(
                          34,
                          color: KadenzBrand.paper,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      Positioned.fill(
        child: Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            autofocus: true,
            expands: true,
            maxLines: null,
            showCursor: false,
            enableInteractiveSelection: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: const TextStyle(color: Colors.transparent, fontSize: 1),
            decoration: null,
            onChanged: onChanged,
          ),
        ),
      ),
    ],
  );
}
