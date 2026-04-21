import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/theme/app_theme.dart';

Future<void> showAuthDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => const _AuthDialog(),
  );
}

class _AuthDialog extends StatefulWidget {
  const _AuthDialog();

  @override
  State<_AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<_AuthDialog> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  var _register = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return AlertDialog(
      title: Text(_register ? 'Đăng ký' : 'Đăng nhập'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (auth.lastError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(auth.lastError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            TextField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            TextField(
              controller: _pass,
              decoration: const InputDecoration(labelText: 'Mật khẩu'),
              obscureText: true,
            ),
            if (_register)
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Họ tên (tuỳ chọn)'),
              ),
            if (auth.busy) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator()),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: auth.busy
              ? null
              : () {
                  setState(() => _register = !_register);
                },
          child: Text(_register ? 'Đã có tài khoản?' : 'Chưa có tài khoản?'),
        ),
        FilledButton(
          onPressed: auth.busy
              ? null
              : () async {
                  final a = context.read<AuthController>();
                  if (_register) {
                    await a.register(email: _email.text, password: _pass.text, hoTen: _name.text);
                  } else {
                    await a.login(_email.text, _pass.text);
                  }
                  if (context.mounted && a.isLoggedIn) Navigator.of(context).pop();
                },
          style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
          child: Text(_register ? 'Đăng ký' : 'Đăng nhập'),
        ),
      ],
    );
  }
}
