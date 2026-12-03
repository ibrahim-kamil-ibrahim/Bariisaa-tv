import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/calm_tokens.dart';

/// In-app hosted checkout (ChechePay).
///
/// Works even on devices without a system browser, and returns to the pending
/// screen automatically when the provider redirects to our return page.
class CheckoutWebViewScreen extends StatefulWidget {
  final String url;

  const CheckoutWebViewScreen({super.key, required this.url});

  @override
  State<CheckoutWebViewScreen> createState() => _CheckoutWebViewScreenState();
}

class _CheckoutWebViewScreenState extends State<CheckoutWebViewScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(CalmTokens.surface)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _loading = progress < 100);
          },
          onPageStarted: _maybeFinish,
          onPageFinished: _maybeFinish,
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) return;
            setState(() => _loading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  /// The ChechePay return page means the hosted flow is over; go back to the
  /// pending screen, which verifies the real status with the backend.
  void _maybeFinish(String url) {
    if (_finishing || !url.contains('/payments/chechepay/return')) return;
    _finishing = true;
    Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.plans);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const AppIcon(AppIcons.close_rounded, color: AppTheme.darkNavy),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.plans);
            }
          },
        ),
        title: Text(
          'ChechePay',
          style: AppStyles.baloo2(
            fontSize: AppTheme.titleSize,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkNavy,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Reload',
            icon: const AppIcon(AppIcons.refresh_rounded, color: AppTheme.darkNavy),
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(minHeight: 3, color: AppTheme.skyBlue),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
