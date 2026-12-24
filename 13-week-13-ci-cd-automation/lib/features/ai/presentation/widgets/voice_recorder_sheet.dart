import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ai_dependencies.dart';
import '../../domain/entities/recorded_audio.dart';
import '../../domain/repositories/voice_recorder.dart';

/// Bottom sheet perekam suara (maksimal 30 detik) untuk Speech-to-Text.
class VoiceRecorderSheet extends ConsumerStatefulWidget {
  const VoiceRecorderSheet({super.key});

  static Future<RecordedAudio?> show(BuildContext context) {
    return showModalBottomSheet<RecordedAudio>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const VoiceRecorderSheet(),
    );
  }

  @override
  ConsumerState<VoiceRecorderSheet> createState() => _VoiceRecorderSheetState();
}

class _VoiceRecorderSheetState extends ConsumerState<VoiceRecorderSheet> {
  static const int _maxSeconds = 30;

  late final VoiceRecorder _recorder;
  Timer? _timer;
  bool _recording = false;
  bool _busy = false;
  int _seconds = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _recorder = ref.read(voiceRecorderProvider);
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_recording) {
      _recording = false;
      unawaited(_recorder.cancel());
    }
    super.dispose();
  }

  String _format(int seconds) => '00:${seconds.toString().padLeft(2, '0')}';

  Future<void> _start() async {
    if (_busy || _recording) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _recorder.start();
      if (!mounted) return;
      setState(() {
        _recording = true;
        _busy = false;
        _seconds = 0;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_seconds + 1 >= _maxSeconds) {
          setState(() => _seconds = _maxSeconds);
          unawaited(_stop());
        } else {
          setState(() => _seconds += 1);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _recording = false;
        _error =
            'Tidak dapat memulai rekaman. Periksa izin mikrofon perangkat.';
      });
    }
  }

  Future<void> _stop() async {
    if (!_recording) return;
    _timer?.cancel();
    _timer = null;
    setState(() {
      _recording = false;
      _busy = true;
      _error = null;
    });
    try {
      final audio = await _recorder.stop();
      if (!mounted) return;
      if (audio == null) {
        setState(() {
          _busy = false;
          _error = 'Rekaman kosong. Coba rekam lagi.';
        });
        return;
      }
      Navigator.of(context).pop(audio);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Rekaman gagal diproses. Coba lagi.';
      });
    }
  }

  Future<void> _cancel() async {
    _timer?.cancel();
    _timer = null;
    if (_recording) {
      _recording = false;
      await _recorder.cancel();
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = _recording
        ? 'Merekam ${_format(_seconds)} / ${_format(_maxSeconds)}'
        : _busy
        ? 'Memproses rekaman...'
        : _error ?? 'Siap merekam';

    return PopScope(
      canPop: !_recording,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Rekam suara',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ucapan diubah menjadi draf teks. Maksimal 30 detik; periksa '
                  'hasilnya sebelum mengirim.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  color: _recording
                      ? theme.colorScheme.errorContainer
                      : theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  key: const Key('voice-record-button'),
                  tooltip: _recording ? 'Sedang merekam' : 'Mulai merekam',
                  onPressed: _busy || _recording ? null : _start,
                  icon: Icon(
                    _recording ? Icons.mic_rounded : Icons.mic_none_rounded,
                    size: 38,
                    color: _recording
                        ? theme.colorScheme.onErrorContainer
                        : theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                status,
                key: const Key('voice-status'),
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: _error != null && !_recording
                      ? theme.colorScheme.error
                      : _recording
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              if (!_recording && _error == null)
                Text(
                  'Tekan ikon mikrofon untuk mulai',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 6,
                children: [
                  TextButton(
                    key: const Key('voice-cancel-button'),
                    onPressed: _busy ? null : _cancel,
                    child: const Text('Batal'),
                  ),
                  if (_recording)
                    FilledButton.icon(
                      key: const Key('voice-stop-button'),
                      onPressed: _stop,
                      icon: const Icon(Icons.stop_circle_outlined, size: 19),
                      label: const Text('Hentikan & gunakan'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
