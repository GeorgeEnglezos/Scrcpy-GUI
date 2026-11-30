/// Audio settings panel for scrcpy command configuration.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../services/device_manager_service.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_searchbar.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class AudioCommandsPanel extends StatefulWidget {
  const AudioCommandsPanel({super.key});

  @override
  State<AudioCommandsPanel> createState() => _AudioCommandsPanelState();
}

class _AudioCommandsPanelState extends State<AudioCommandsPanel> {
  final List<String> audioBitRateOptions = [
    '64K',
    '128K',
    '192K',
    '256K',
    '320K',
  ];
  final List<String> audioBufferOptions = ['256', '512', '1024', '2048'];
  final List<String> audioCodecOptionsList = ['flac-compression-level=8'];
  final List<String> audioSources = [
    'output',
    'playback',
    'mic',
    'mic-unprocessed',
    'mic-camcorder',
    'mic-voice-recognition',
    'mic-voice-communication',
    'voice-call',
    'voice-call-uplink',
    'voice-call-downlink',
    'voice-performance',
  ];

  List<String> audioCodecEncoders = [];
  DeviceManagerService? _deviceManager;

  @override
  void initState() {
    super.initState();
    _loadAudioCodecs();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _deviceManager = context.read<DeviceManagerService>();
      _deviceManager?.selectedDeviceNotifier.addListener(_onDeviceChanged);
    });
  }

  void _onDeviceChanged() => _loadAudioCodecs();

  void _loadAudioCodecs() {
    final deviceManager = context.read<DeviceManagerService>();
    final selectedDevice = deviceManager.selectedDevice;

    if (selectedDevice == null) {
      setState(() => audioCodecEncoders = []);
      return;
    }

    final info = DeviceManagerService.devicesInfo[selectedDevice];
    if (info != null) {
      setState(() => audioCodecEncoders = info.audioCodecs);
    }

    // If the current codec is no longer valid for this device, clear it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = context.read<CommandNotifier>();
      if (notifier.current.audioCodecEncoderPair.isNotEmpty &&
          !audioCodecEncoders.contains(
            notifier.current.audioCodecEncoderPair,
          )) {
        notifier.update(notifier.current.copyWith(audioCodecEncoderPair: ''));
      }
    });
  }

  @override
  void dispose() {
    _deviceManager?.selectedDeviceNotifier.removeListener(_onDeviceChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;
    final blocked = cmd.audioOptionsBlocked;
    final noDevice =
        context.watch<DeviceManagerService>().selectedDevice == null;

    final options = [
      PanelOption(
        flag: '--audio-bit-rate',
        label: 'Audio Bit Rate',
        description:
            "Encode the audio at the given bit rate, expressed in bits/s. Unit suffixes are supported: 'K' (x1000) and 'M' (x1000000). Default is 128K (128000).",
        inUse: cmd.audioBitRate.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(audioBitRate: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          inputFormatters: CustomTextField.bitRate,
          value: cmd.audioBitRate.isEmpty ? null : cmd.audioBitRate,
          suggestions: audioBitRateOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(audioBitRate: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--audio-buffer',
        label: 'Audio Buffer (ms)',
        description:
            'Configure the audio buffering delay (in milliseconds). Lower values decrease the latency, but increase the likelihood of buffer underrun (causing audio glitches). Default is 50.',
        inUse: cmd.audioBuffer.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(audioBuffer: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.audioBuffer.isEmpty ? null : cmd.audioBuffer,
          suggestions: audioBufferOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(audioBuffer: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--audio-codec-options',
        label: 'Audio Codec Options',
        description:
            'Pass key=value options to the device audio encoder (Android MediaFormat keys). Example from the docs, with the flac codec: flac-compression-level=8.',
        inUse: cmd.audioCodecOptions.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(audioCodecOptions: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          value: cmd.audioCodecOptions.isEmpty ? null : cmd.audioCodecOptions,
          suggestions: audioCodecOptionsList,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(audioCodecOptions: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--audio-source',
        label: 'Audio Source',
        description:
            'Select the audio source: output (whole audio output, default), playback (audio playback, Android 13+, apps can opt out), mic (microphone), mic-unprocessed (raw microphone), mic-camcorder (tuned for video), mic-voice-recognition (tuned for voice recognition), mic-voice-communication (echo cancellation), voice-call, voice-call-uplink, voice-call-downlink, voice-performance (microphone and playback, for karaoke).',
        inUse: cmd.audioSource.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(audioSource: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.audioSource.isEmpty ? null : cmd.audioSource,
          suggestions: audioSources,
          onChanged: (val) => notifier.update(cmd.copyWith(audioSource: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-audio',
        label: 'No Audio',
        description: 'Disable audio forwarding.',
        inUse: cmd.noAudio,
        onClear: () => notifier.update(notifier.current.copyWith(noAudio: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noAudio,
          onChanged: (val) => notifier.update(cmd.copyWith(noAudio: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--audio-dup',
        label: 'Audio Duplication',
        description:
            'Duplicate audio (capture and keep playing on the device). This feature is only available with --audio-source=playback.',
        inUse: cmd.audioDup,
        onClear: () => notifier.update(notifier.current.copyWith(audioDup: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.audioDupBlocked,
          label: o.label,
          value: cmd.audioDup,
          onChanged: (val) => notifier.update(cmd.copyWith(audioDup: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--audio-codec / --audio-encoder',
        label: 'Audio Codec and Encoder',
        description:
            'Select an audio codec (opus, aac, flac or raw). Default is opus. Use a specific MediaCodec audio encoder (depending on the codec).',
        span: 3,
        inUse: cmd.audioCodecEncoderPair.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(audioCodecEncoderPair: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked ?? (audioCodecEncoders.isNotEmpty
              ? null
              : noDevice
              ? 'Needs a connected device.'
              : 'This device lists no audio encoders (audio needs Android 11+).'),
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.audioCodecEncoderPair.isEmpty
              ? null
              : cmd.audioCodecEncoderPair,
          suggestions: audioCodecEncoders,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(audioCodecEncoderPair: val)),
          onClear: o.onClear,
          onReload: _loadAudioCodecs,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--audio-output-buffer',
        label: 'Audio Output Buffer (ms)',
        description:
            'Size of the SDL audio output buffer on the computer, in milliseconds. Default is 10. Do not change this setting unless you have a good reason (robotic and glitchy sound).',
        inUse: cmd.audioOutputBuffer.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(audioOutputBuffer: '')),
        build: (o) => CustomTextField(
          disabledReason: blocked,
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.audioOutputBuffer,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(audioOutputBuffer: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-audio-playback',
        label: 'No Audio Playback',
        description:
            'Capture the audio but do not play it on the computer, for example to record it only.',
        inUse: cmd.noAudioPlayback,
        onClear: () => notifier.update(notifier.current.copyWith(noAudioPlayback: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.noAudioPlaybackBlocked,
          label: o.label,
          value: cmd.noAudioPlayback,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noAudioPlayback: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--require-audio',
        label: 'Require Audio',
        description:
            'Make scrcpy fail if audio is enabled but does not work. By default, scrcpy mirrors only the video when audio capture fails.',
        inUse: cmd.requireAudio,
        onClear: () => notifier.update(notifier.current.copyWith(requireAudio: false)),
        build: (o) => CustomCheckbox(
          disabledReason: blocked,
          label: o.label,
          value: cmd.requireAudio,
          onChanged: (val) => notifier.update(cmd.copyWith(requireAudio: val)),
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.headphones,
      title: 'Audio',
      panelType: 'Audio',
      panelId: 'audio',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'audio',
        title: 'Audio',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        audioBitRate: '',
        audioBuffer: '',
        audioCodecOptions: '',
        audioSource: '',
        audioCodecEncoderPair: '',
        audioDup: false,
        noAudio: false,
        audioOutputBuffer: '',
        noAudioPlayback: false,
        requireAudio: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'audio', options: options),
        ],
      ),
    );
  }
}
