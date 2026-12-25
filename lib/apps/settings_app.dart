import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/phone_state.dart';
import '../app/settings_state.dart';
import '../app/theme.dart';

/// Pebble OS Settings app with persisted accessibility options, Storage page
/// (showing a locked Blocked item only when story state allows), Chapters link,
/// and debug-only K1 ripple triggers (tree-shaken in release builds).
class SettingsAppScreen extends ConsumerStatefulWidget {
  const SettingsAppScreen({
    super.key,
    required this.onOpenChapters,
  });

  final VoidCallback onOpenChapters;

  @override
  ConsumerState<SettingsAppScreen> createState() => _SettingsAppScreenState();
}

class _SettingsAppScreenState extends ConsumerState<SettingsAppScreen> {
  bool _showingStorage = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(phoneStateProvider.notifier).ensureLoaded();
      ref.read(phoneStateProvider.notifier).clearAppBadge(PebbleAppId.settings);
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(pebbleSettingsProvider);
    final settingsNotifier = ref.read(pebbleSettingsProvider.notifier);
    final phone = ref.watch(phoneStateProvider);
    final textTheme = Theme.of(context).textTheme;

    if (_showingStorage) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _showingStorage = false);
        },
        child: _StoragePage(
          phone: phone,
          onBack: () => setState(() => _showingStorage = false),
        ),
      );
    }

    return PebbleAppScaffold(
      appId: PebbleAppId.settings,
      subtitle: 'Device & game',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          _SectionCard(
            children: [
              _ToggleRow(
                title: 'Timer off',
                value: settings.timerOff,
                onChanged: settingsNotifier.setTimerOff,
              ),
              const Divider(),
              _ToggleRow(
                title: 'Reduced motion',
                value: settings.reducedMotion,
                onChanged: settingsNotifier.setReducedMotion,
              ),
              const Divider(),
              _ToggleRow(
                title: 'Vibration off',
                value: settings.vibrationOff,
                onChanged: settingsNotifier.setVibrationOff,
              ),
              const Divider(),
              _ToggleRow(
                title: 'Faster messages',
                value: settings.fasterMessages,
                onChanged: settingsNotifier.setFasterMessages,
              ),
              const Divider(),
              _TextSizeRow(
                currentScale: settings.textScale,
                onChanged: settingsNotifier.setTextScale,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            children: [
              _NavRow(
                label: 'Storage',
                onTap: () => setState(() => _showingStorage = true),
              ),
              const Divider(),
              _NavRow(
                label: 'Chapters',
                onTap: widget.onOpenChapters,
              ),
            ],
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 18),
            Text(
              'DEBUG · K1 RIPPLES',
              style: textTheme.labelMedium?.copyWith(
                color: PebbleColors.rain,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            _SectionCard(
              children: [
                _DebugActionRow(
                  label: 'Trigger K1 truth ripple',
                  onTap: () =>
                      ref.read(phoneStateProvider.notifier).triggerDebugK1Truth(),
                ),
                const Divider(),
                _DebugActionRow(
                  label: 'Trigger K1 lie ripple',
                  onTap: () =>
                      ref.read(phoneStateProvider.notifier).triggerDebugK1Lie(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PebbleColors.slate.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PebbleColors.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: title,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: value,
                  onChanged: onChanged,
                  activeThumbColor: PebbleColors.lampText,
                  activeTrackColor: PebbleColors.lamp,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TextSizeRow extends StatelessWidget {
  const _TextSizeRow({
    required this.currentScale,
    required this.onChanged,
  });

  final double currentScale;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final labels = <double, String>{
      0.9: 'S',
      1.0: 'M',
      1.2: 'L',
      1.4: 'XL',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Text size', style: textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PebbleSettingsState.textScaleOptions.map((scale) {
              final selected = (currentScale - scale).abs() < 0.01;
              final shortLabel = labels[scale] ?? '${scale}x';
              return Semantics(
                button: true,
                selected: selected,
                label: 'Text size $shortLabel',
                child: ChoiceChip(
                  label: Text(shortLabel),
                  selected: selected,
                  onSelected: (_) => onChanged(scale),
                  selectedColor: PebbleColors.lamp,
                  backgroundColor: PebbleColors.nightDeep,
                  labelStyle: textTheme.labelLarge?.copyWith(
                    color: selected ? PebbleColors.lampText : PebbleColors.mist,
                  ),
                  side: BorderSide(
                    color: selected
                        ? PebbleColors.lamp
                        : PebbleColors.hairline,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open $label',
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: PebbleColors.rain,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DebugActionRow extends StatelessWidget {
  const _DebugActionRow({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: PebbleColors.lamp,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                const Icon(
                  Icons.auto_fix_high_rounded,
                  color: PebbleColors.lamp,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoragePage extends StatelessWidget {
  const _StoragePage({
    required this.phone,
    required this.onBack,
  });

  final PhoneViewState phone;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final storage = phone.catalog.storage;
    final blockedCount = phone.blockedStorageCount;

    return Scaffold(
      backgroundColor: PebbleColors.night,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 10),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Back to Settings',
                    child: IconButton(
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: PebbleColors.mist,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Storage',
                      style: textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  if (storage.usedLabel.isNotEmpty) ...[
                    Text(
                      storage.usedLabel,
                      style: textTheme.titleMedium?.copyWith(
                        color: PebbleColors.mist,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  _SectionCard(
                    children: [
                      for (var i = 0; i < storage.rows.length; i++) ...[
                        if (i > 0) const Divider(),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  storage.rows[i].label,
                                  style: textTheme.bodyLarge,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                storage.rows[i].size,
                                style: textTheme.labelMedium?.copyWith(
                                  color: PebbleColors.rain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (blockedCount != null) ...[
                        const Divider(),
                        Semantics(
                          button: true,
                          label:
                              '${storage.blockedLabel}: $blockedCount items, ${storage.blockedStatus}',
                          child: InkWell(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(storage.blockedStatus),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 54),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 18,
                                      color: PebbleColors.rain,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '${storage.blockedLabel}: $blockedCount items',
                                        style: textTheme.bodyLarge?.copyWith(
                                          color: PebbleColors.rain,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
