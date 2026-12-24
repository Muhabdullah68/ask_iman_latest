import 'package:flutter/material.dart';
import '../../core/theme/figma_tokens.dart';
import '../../core/services/azan_playback_controller.dart';
import '../../core/services/prayer_service.dart';

class NotifSettingsSheet extends StatefulWidget {
  final PrayerService service;
  const NotifSettingsSheet({super.key, required this.service});

  @override
  State<NotifSettingsSheet> createState() => _NotifSettingsSheetState();
}

class _NotifSettingsSheetState extends State<NotifSettingsSheet> {
  static const _prayerNames = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  late bool _enabled;
  late int _minutes;
  late final Map<String, bool> _prayerEnabled;

  @override
  void initState() {
    super.initState();
    _enabled = widget.service.notifEnabled;
    _minutes = widget.service.reminderMinutes;
    _prayerEnabled = {
      for (final name in _prayerNames)
        name: widget.service.isPrayerEnabled(name),
    };
  }

  @override
  Widget build(BuildContext context) {
    final next = widget.service.nextAzanAt;
    final nextName = widget.service.nextAzanPrayer;
    final playback = AzanPlaybackController.instance;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Azan Notifications',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: FigmaTokens.textHeading,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Enable notifications',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14,
                      color: FigmaTokens.textBody,
                    ),
                  ),
                ),
                Switch(
                  value: _enabled,
                  onChanged: (v) => setState(() => _enabled = v),
                  activeThumbColor: FigmaTokens.accentGoldAmber,
                  activeTrackColor: FigmaTokens.accentGoldLight,
                ),
              ],
            ),
            if (_enabled) ...[
              const SizedBox(height: 16),
              Text(
                _minutes == 0
                    ? 'Azan plays at prayer time'
                    : 'Azan plays $_minutes minutes before',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  color: FigmaTokens.textBody,
                ),
              ),
              Slider(
                value: _minutes.toDouble(),
                min: 0,
                max: 30,
                divisions: 6,
                activeColor: FigmaTokens.brandDeepGreen,
                inactiveColor: FigmaTokens.borderHairline,
                label: _minutes == 0 ? 'On time' : '$_minutes min',
                onChanged: (v) => setState(() => _minutes = v.round()),
              ),
              const SizedBox(height: 8),
              const Text(
                'Prayers',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: FigmaTokens.textHeading,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final name in _prayerNames)
                    FilterChip(
                      label: Text(name),
                      selected: _prayerEnabled[name] ?? true,
                      selectedColor: FigmaTokens.accentGoldLight,
                      onSelected: (selected) {
                        setState(() => _prayerEnabled[name] = selected);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Rebuilds with the playback state so Stop is only offered
              // while something is actually sounding.
              ListenableBuilder(
                listenable: playback,
                builder: (context, _) {
                  final playing = playback.isPlaying;
                  return Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: playing
                              ? null
                              : () => widget.service.testAzanPreview(),
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: Text(playing ? 'Playing…' : 'Test Azan'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              playing ? () => widget.service.stopAzan() : null,
                          icon: const Icon(Icons.stop, size: 18),
                          label: const Text('Stop Azan'),
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (next != null && nextName != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Next Azan: $nextName at '
                    '${next.hour.toString().padLeft(2, '0')}:'
                    '${next.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: FigmaTokens.textBody,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                widget.service.setNotificationsEnabled(_enabled);
                if (_enabled) {
                  widget.service.setReminderMinutes(_minutes);
                  for (final name in _prayerNames) {
                    widget.service
                        .setPrayerEnabled(name, _prayerEnabled[name] ?? true);
                  }
                }
                Navigator.pop(context);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: FigmaTokens.primaryButtonGradient,
                  borderRadius: BorderRadius.circular(FigmaTokens.radiusButton),
                ),
                child: const Center(
                  child: Text(
                    'Save',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: FigmaTokens.accentGoldLight,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
