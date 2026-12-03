import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/styles.dart';
import 'animated_icon_button.dart';
import 'app_icons.dart';
import 'icon_data.dart';
import 'kid_icons.dart';

/// Hidden dev-only visual regression screen for the SVG icon set.
///
/// Route: `/icon-gallery`. It only renders when dev mode is enabled (or when a
/// test passes [devModeOverride]).
class IconGalleryScreen extends StatefulWidget {
  final bool? devModeOverride;

  const IconGalleryScreen({super.key, this.devModeOverride});

  @override
  State<IconGalleryScreen> createState() => _IconGalleryScreenState();
}

class _IconGalleryScreenState extends State<IconGalleryScreen> {
  bool? _allowed;
  String _background = 'white';
  bool _reducedMotion = false;

  static const _backgrounds = <String, Color>{
    'yellow': Color(0xFFFFC53D),
    'white': Color(0xFFFFFDF7),
    'navy': Color(0xFF1F2A4A),
  };

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  Future<void> _checkAccess() async {
    if (widget.devModeOverride != null) {
      setState(() => _allowed = widget.devModeOverride);
      return;
    }
    final allowed = getIt.isRegistered<SecureStorageService>()
        ? await getIt<SecureStorageService>().isDevMode()
        : false;
    if (mounted) setState(() => _allowed = allowed);
  }

  @override
  Widget build(BuildContext context) {
    if (_allowed == null) {
      return const Scaffold(
        backgroundColor: CalmTokens.surface,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_allowed == false) {
      return Scaffold(
        backgroundColor: CalmTokens.surface,
        appBar: AppBar(
          backgroundColor: CalmTokens.surface,
          title: const Text('Icon Gallery'),
        ),
        body: const Center(
          child: Text('Dev mode is required to open this screen.'),
        ),
      );
    }

    final background = _backgrounds[_background]!;
    final dark = _background == 'navy';
    final ink = dark ? Colors.white : CalmTokens.ink;
    final names = AppIcons.byName.keys.toList()..sort();

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: _reducedMotion),
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          backgroundColor: background.withValues(alpha: 0.94),
          foregroundColor: ink,
          title: Text(
            'Icon Gallery · ${names.length}',
            style: AppStyles.baloo2(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final entry in _backgrounds.entries)
                    ChoiceChip(
                      label: Text(entry.key),
                      selected: _background == entry.key,
                      showCheckmark: false,
                      onSelected: (_) =>
                          setState(() => _background = entry.key),
                    ),
                  FilterChip(
                    label: const Text('Reduced motion'),
                    selected: _reducedMotion,
                    onSelected: (value) =>
                        setState(() => _reducedMotion = value),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Text(
                    'Mono',
                    style: AppStyles.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: ink.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Kids',
                    style: AppStyles.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: ink.withValues(alpha: 0.75),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Tap any icon',
                    style: AppStyles.nunito(
                      fontSize: 12,
                      color: ink.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 28),
                gridDelegate:
                    const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.25,
                ),
                itemCount: names.length,
                itemBuilder: (context, index) {
                  final name = names[index];
                  final mono = AppIcons.byName[name];
                  final kid = KidIcons.byName[name];
                  return _GalleryTile(
                    name: name,
                    mono: mono,
                    kid: kid,
                    monoAsset: mono == null ? null : AppIcons.assets[mono.codePoint],
                    kidAsset: kid == null ? null : KidIcons.assets[kid.codePoint],
                    dark: dark,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryTile extends StatelessWidget {
  final String name;
  final IconData? mono;
  final IconData? kid;
  final IconAsset? monoAsset;
  final IconAsset? kidAsset;
  final bool dark;

  const _GalleryTile({
    required this.name,
    required this.mono,
    required this.kid,
    required this.monoAsset,
    required this.kidAsset,
    required this.dark,
  });

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : CalmTokens.ink;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      decoration: BoxDecoration(
        color: dark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.14)
              : CalmTokens.line,
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (mono != null)
                  TapAnimatedIcon(
                    icon: mono!,
                    asset: monoAsset,
                    size: 30,
                    color: ink,
                    onTap: () {},
                    enableHaptics: false,
                    semanticLabel: '$name mono',
                  ),
                if (kid != null)
                  TapAnimatedIcon(
                    icon: kid!,
                    asset: kidAsset,
                    size: 32,
                    tinted: false,
                    onTap: () {},
                    enableHaptics: false,
                    semanticLabel: '$name kids',
                  ),
              ],
            ),
          ),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyles.nunito(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: ink.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }
}
