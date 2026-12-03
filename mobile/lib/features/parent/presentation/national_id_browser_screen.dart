import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../domain/parent_identity_models.dart';

/// In-app browser handoff for the Fayda eSignet authorization code flow.
///
/// The WebView only loads the provider URL. It never sees a client secret or
/// private key; the backend exchanges the code. The redirect is intercepted
/// locally so the auth code never leaves the app except to our API.
class NationalIdBrowserScreen extends StatefulWidget {
  final NationalIdStart start;

  const NationalIdBrowserScreen({super.key, required this.start});

  @override
  State<NationalIdBrowserScreen> createState() =>
      _NationalIdBrowserScreenState();
}

class _NationalIdBrowserScreenState extends State<NationalIdBrowserScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _handled = false;
  String? _error;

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
            final loading = progress < 100;
            if (loading != _loading) setState(() => _loading = loading);
          },
          onNavigationRequest: (request) {
            if (_handleRedirect(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageStarted: _handleRedirect,
          onWebResourceError: (error) {
            if (_handled || !mounted) return;
            if (error.isForMainFrame == false) return;
            setState(() {
              _loading = false;
              _error =
                  'We could not open National ID verification. Check your connection or use a code instead.';
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.start.authorizationUrl));
  }

  /// Returns true when the URL is our redirect and has been consumed.
  bool _handleRedirect(String url) {
    if (_handled) return true;
    if (!url.startsWith(widget.start.redirectUri)) return false;

    _handled = true;
    final uri = Uri.tryParse(url);
    var params = uri?.queryParameters ?? const <String, String>{};
    if (params.isEmpty && uri != null && uri.fragment.isNotEmpty) {
      // Some providers return the code in the fragment; support both.
      params = Uri.splitQueryString(uri.fragment);
    }
    final callback = NationalIdCallback(
      code: params['code'],
      state: params['state'] ?? widget.start.state,
      error: params['error'] ?? params['error_description'],
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop(callback);
    });
    return true;
  }

  void _cancel() {
    if (_handled) return;
    _handled = true;
    context.pop(const NationalIdCallback(error: 'cancelled'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: CalmTokens.ink,
        leading: IconButton(
          tooltip: 'Cancel',
          onPressed: _cancel,
          icon: const AppIcon(AppIcons.close_rounded),
        ),
        title: Text(
          'National ID',
          style: AppStyles.baloo2(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: CalmTokens.ink,
          ),
        ),
      ),
      body: _error == null
          ? Stack(
              children: [
                WebViewWidget(controller: _controller),
                if (_loading)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: CalmTokens.sunshine,
                    backgroundColor: CalmTokens.line,
                  ),
              ],
            )
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: const BoxDecoration(
                        color: CalmTokens.surfaceMuted,
                        shape: BoxShape.circle,
                      ),
                      child: const AppIcon(AppIcons.wifi_off_rounded,
                        size: 36,
                        color: CalmTokens.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'National ID is unavailable',
                      textAlign: TextAlign.center,
                      style: AppStyles.baloo2(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: CalmTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppStyles.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: CalmTokens.inkMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    AnimatedPrimaryButton(
                      label: 'Try again',
                      icon: AppIcons.refresh_rounded,
                      onPressed: () {
                        setState(() {
                          _error = null;
                          _loading = true;
                        });
                        _controller.loadRequest(
                          Uri.parse(widget.start.authorizationUrl),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    AnimatedSecondaryButton(
            height: 56,
                      label: 'Use a code instead',
                      icon: AppIcons.mail_outline_rounded,
                      textColor: CalmTokens.ink,
                      borderColor: CalmTokens.line,
                      onPressed: _cancel,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
