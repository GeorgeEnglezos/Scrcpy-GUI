import 'package:path/path.dart' as p;

/// Every `--record-format` value (recording.md).
const recordFormats = [
  'mp4',
  'mkv',
  'm4a',
  'mka',
  'opus',
  'aac',
  'flac',
  'wav',
];

class ScrcpyCommand {
  // --- GeneralCastOptions ---
  final bool fullscreen;
  final bool turnScreenOff;
  final String windowTitle;
  final String crop;
  final String extraParameters;
  final String videoOrientation;
  final String videoCodecEncoderPair;
  final bool stayAwake;
  final bool windowBorderless;
  final bool windowAlwaysOnTop;
  final bool disableScreensaver;
  final String videoBitRate;
  final String maxFps;
  final String maxSize;
  final String selectedPackage;
  final bool printFps;
  final String timeLimit;
  final bool powerOffOnClose;
  final String hwdec;
  final String minSizeAlignment;
  final bool showTouches;
  final bool noPowerOn;
  final String screenOffTimeout;
  final String angle;
  final bool noVideo;
  final String videoCodecOptions;
  final bool ignoreVideoEncoderConstraints;

  // --- AudioOptions ---
  final String audioBitRate;
  final String audioBuffer;
  final bool audioDup;
  final bool noAudio;
  final String audioCodecOptions;
  final String audioCodecEncoderPair;
  final String audioSource;
  final String audioOutputBuffer;
  final bool noAudioPlayback;
  final bool requireAudio;

  // --- ScreenRecordingOptions ---
  final String outputFormat;
  final bool recordEnabled;

  /// A bare name (saved in the recordings folder) or a path used as typed.
  final String outputFile;
  final String recordOrientation;

  // --- VirtualDisplayOptions ---
  final bool newDisplay;
  final String resolution;
  final bool noVdDestroyContent;
  final bool noVdSystemDecorations;
  final bool flexDisplay;
  final String dpi;
  final String displayImePolicy;

  // --- CameraOptions ---
  final bool useCamera;
  final String cameraId;
  final String cameraSize;
  final String cameraFacing;
  final String cameraFps;
  final String cameraAr;
  final bool cameraHighSpeed;
  final bool cameraTorch;
  final String cameraZoom;

  // --- InputControlOptions ---
  final bool noControl;
  final bool noMouseHover;
  final bool legacyPaste;
  final bool noKeyRepeat;
  final bool rawKeyEvents;
  final bool preferText;
  final String mouseBind;
  final String keyboardMode;
  final String mouseMode;
  final String gamepadMode;
  final String pushTarget;
  final bool noClipboardAutosync;

  // --- DisplayWindowOptions ---
  final String windowX;
  final String windowY;
  final String windowWidth;
  final String windowHeight;
  final String rotation;
  final String displayId;
  final String displayBuffer;
  final String renderDriver;
  final bool forceAdbForward;
  final String renderFit;
  final bool noWindowAspectRatioLock;
  final bool keepActive;

  /// `--orientation`: display and record orientation at once.
  final String orientation;
  final String backgroundColor;
  final bool noTerminalTitle;
  final bool noWindow;
  final bool noPlayback;
  final bool noVideoPlayback;
  final bool noMipmaps;

  // --- NetworkConnectionOptions ---
  final bool tcpip;
  final String tcpipAddress;
  final bool selectTcpip;
  final String tunnelHost;
  final String tunnelPort;
  final bool selectUsb;

  /// `--port`: client listening port or range (port[:port]).
  final String port;
  final bool killAdbOnClose;

  // --- AdvancedOptions ---
  final String verbosity;
  final bool noCleanup;
  final bool noDownsizeOnError;
  final String v4l2Sink;
  final String v4l2Buffer;

  // --- OtgModeOptions ---
  final bool otg;

  const ScrcpyCommand({
    this.fullscreen = false,
    this.turnScreenOff = false,
    this.windowTitle = '',
    this.crop = '',
    this.extraParameters = '',
    this.videoOrientation = '',
    this.videoCodecEncoderPair = '',
    this.stayAwake = false,
    this.windowBorderless = false,
    this.windowAlwaysOnTop = false,
    this.disableScreensaver = false,
    this.videoBitRate = '',
    this.maxFps = '',
    this.maxSize = '',
    this.selectedPackage = '',
    this.printFps = false,
    this.timeLimit = '',
    this.powerOffOnClose = false,
    this.hwdec = '',
    this.minSizeAlignment = '',
    this.audioBitRate = '',
    this.audioBuffer = '',
    this.audioDup = false,
    this.noAudio = false,
    this.audioCodecOptions = '',
    this.audioCodecEncoderPair = '',
    this.audioSource = '',
    this.outputFormat = '',
    this.recordEnabled = false,
    this.outputFile = '',
    this.recordOrientation = '',
    this.newDisplay = false,
    this.resolution = '',
    this.noVdDestroyContent = false,
    this.noVdSystemDecorations = false,
    this.flexDisplay = false,
    this.dpi = '',
    this.useCamera = false,
    this.cameraId = '',
    this.cameraSize = '',
    this.cameraFacing = '',
    this.cameraFps = '',
    this.cameraAr = '',
    this.cameraHighSpeed = false,
    this.noControl = false,
    this.noMouseHover = false,
    this.legacyPaste = false,
    this.noKeyRepeat = false,
    this.rawKeyEvents = false,
    this.preferText = false,
    this.mouseBind = '',
    this.keyboardMode = '',
    this.mouseMode = '',
    this.windowX = '',
    this.windowY = '',
    this.windowWidth = '',
    this.windowHeight = '',
    this.rotation = '',
    this.displayId = '',
    this.displayBuffer = '',
    this.renderDriver = '',
    this.forceAdbForward = false,
    this.renderFit = '',
    this.noWindowAspectRatioLock = false,
    this.keepActive = false,
    this.tcpip = false,
    this.tcpipAddress = '',
    this.selectTcpip = false,
    this.tunnelHost = '',
    this.tunnelPort = '',
    this.verbosity = '',
    this.noCleanup = false,
    this.noDownsizeOnError = false,
    this.v4l2Sink = '',
    this.v4l2Buffer = '',
    this.otg = false,
    this.showTouches = false,
    this.noPowerOn = false,
    this.screenOffTimeout = '',
    this.angle = '',
    this.noVideo = false,
    this.videoCodecOptions = '',
    this.audioOutputBuffer = '',
    this.noAudioPlayback = false,
    this.requireAudio = false,
    this.displayImePolicy = '',
    this.cameraTorch = false,
    this.cameraZoom = '',
    this.gamepadMode = '',
    this.pushTarget = '',
    this.noClipboardAutosync = false,
    this.orientation = '',
    this.backgroundColor = '',
    this.noTerminalTitle = false,
    this.noWindow = false,
    this.noPlayback = false,
    this.noVideoPlayback = false,
    this.selectUsb = false,
    this.port = '',
    this.killAdbOnClose = false,
    this.noMipmaps = false,
    this.ignoreVideoEncoderConstraints = false,
  });

  factory ScrcpyCommand.empty() => const ScrcpyCommand();

  ScrcpyCommand copyWith({
    bool? fullscreen,
    bool? turnScreenOff,
    String? windowTitle,
    String? crop,
    String? extraParameters,
    String? videoOrientation,
    String? videoCodecEncoderPair,
    bool? stayAwake,
    bool? windowBorderless,
    bool? windowAlwaysOnTop,
    bool? disableScreensaver,
    String? videoBitRate,
    String? maxFps,
    String? maxSize,
    String? selectedPackage,
    bool? printFps,
    String? timeLimit,
    bool? powerOffOnClose,
    String? hwdec,
    String? minSizeAlignment,
    String? audioBitRate,
    String? audioBuffer,
    bool? audioDup,
    bool? noAudio,
    String? audioCodecOptions,
    String? audioCodecEncoderPair,
    String? audioSource,
    String? outputFormat,
    bool? recordEnabled,
    String? outputFile,
    String? recordOrientation,
    bool? newDisplay,
    String? resolution,
    bool? noVdDestroyContent,
    bool? noVdSystemDecorations,
    bool? flexDisplay,
    String? dpi,
    bool? useCamera,
    String? cameraId,
    String? cameraSize,
    String? cameraFacing,
    String? cameraFps,
    String? cameraAr,
    bool? cameraHighSpeed,
    bool? noControl,
    bool? noMouseHover,
    bool? legacyPaste,
    bool? noKeyRepeat,
    bool? rawKeyEvents,
    bool? preferText,
    String? mouseBind,
    String? keyboardMode,
    String? mouseMode,
    String? windowX,
    String? windowY,
    String? windowWidth,
    String? windowHeight,
    String? rotation,
    String? displayId,
    String? displayBuffer,
    String? renderDriver,
    bool? forceAdbForward,
    String? renderFit,
    bool? noWindowAspectRatioLock,
    bool? keepActive,
    bool? tcpip,
    String? tcpipAddress,
    bool? selectTcpip,
    String? tunnelHost,
    String? tunnelPort,
    String? verbosity,
    bool? noCleanup,
    bool? noDownsizeOnError,
    String? v4l2Sink,
    String? v4l2Buffer,
    bool? otg,
    bool? showTouches,
    bool? noPowerOn,
    String? screenOffTimeout,
    String? angle,
    bool? noVideo,
    String? videoCodecOptions,
    String? audioOutputBuffer,
    bool? noAudioPlayback,
    bool? requireAudio,
    String? displayImePolicy,
    bool? cameraTorch,
    String? cameraZoom,
    String? gamepadMode,
    String? pushTarget,
    bool? noClipboardAutosync,
    String? orientation,
    String? backgroundColor,
    bool? noTerminalTitle,
    bool? noWindow,
    bool? noPlayback,
    bool? noVideoPlayback,
    bool? selectUsb,
    String? port,
    bool? killAdbOnClose,
    bool? noMipmaps,
    bool? ignoreVideoEncoderConstraints,
  }) {
    return ScrcpyCommand(
      fullscreen: fullscreen ?? this.fullscreen,
      turnScreenOff: turnScreenOff ?? this.turnScreenOff,
      windowTitle: windowTitle ?? this.windowTitle,
      crop: crop ?? this.crop,
      extraParameters: extraParameters ?? this.extraParameters,
      videoOrientation: videoOrientation ?? this.videoOrientation,
      videoCodecEncoderPair:
          videoCodecEncoderPair ?? this.videoCodecEncoderPair,
      stayAwake: stayAwake ?? this.stayAwake,
      windowBorderless: windowBorderless ?? this.windowBorderless,
      windowAlwaysOnTop: windowAlwaysOnTop ?? this.windowAlwaysOnTop,
      disableScreensaver: disableScreensaver ?? this.disableScreensaver,
      videoBitRate: videoBitRate ?? this.videoBitRate,
      maxFps: maxFps ?? this.maxFps,
      maxSize: maxSize ?? this.maxSize,
      selectedPackage: selectedPackage ?? this.selectedPackage,
      printFps: printFps ?? this.printFps,
      timeLimit: timeLimit ?? this.timeLimit,
      powerOffOnClose: powerOffOnClose ?? this.powerOffOnClose,
      hwdec: hwdec ?? this.hwdec,
      minSizeAlignment: minSizeAlignment ?? this.minSizeAlignment,
      audioBitRate: audioBitRate ?? this.audioBitRate,
      audioBuffer: audioBuffer ?? this.audioBuffer,
      audioDup: audioDup ?? this.audioDup,
      noAudio: noAudio ?? this.noAudio,
      audioCodecOptions: audioCodecOptions ?? this.audioCodecOptions,
      audioCodecEncoderPair:
          audioCodecEncoderPair ?? this.audioCodecEncoderPair,
      audioSource: audioSource ?? this.audioSource,
      outputFormat: outputFormat ?? this.outputFormat,
      recordEnabled: recordEnabled ?? this.recordEnabled,
      outputFile: outputFile ?? this.outputFile,
      recordOrientation: recordOrientation ?? this.recordOrientation,
      newDisplay: newDisplay ?? this.newDisplay,
      resolution: resolution ?? this.resolution,
      noVdDestroyContent: noVdDestroyContent ?? this.noVdDestroyContent,
      noVdSystemDecorations:
          noVdSystemDecorations ?? this.noVdSystemDecorations,
      flexDisplay: flexDisplay ?? this.flexDisplay,
      dpi: dpi ?? this.dpi,
      useCamera: useCamera ?? this.useCamera,
      cameraId: cameraId ?? this.cameraId,
      cameraSize: cameraSize ?? this.cameraSize,
      cameraFacing: cameraFacing ?? this.cameraFacing,
      cameraFps: cameraFps ?? this.cameraFps,
      cameraAr: cameraAr ?? this.cameraAr,
      cameraHighSpeed: cameraHighSpeed ?? this.cameraHighSpeed,
      noControl: noControl ?? this.noControl,
      noMouseHover: noMouseHover ?? this.noMouseHover,
      legacyPaste: legacyPaste ?? this.legacyPaste,
      noKeyRepeat: noKeyRepeat ?? this.noKeyRepeat,
      rawKeyEvents: rawKeyEvents ?? this.rawKeyEvents,
      preferText: preferText ?? this.preferText,
      mouseBind: mouseBind ?? this.mouseBind,
      keyboardMode: keyboardMode ?? this.keyboardMode,
      mouseMode: mouseMode ?? this.mouseMode,
      windowX: windowX ?? this.windowX,
      windowY: windowY ?? this.windowY,
      windowWidth: windowWidth ?? this.windowWidth,
      windowHeight: windowHeight ?? this.windowHeight,
      rotation: rotation ?? this.rotation,
      displayId: displayId ?? this.displayId,
      displayBuffer: displayBuffer ?? this.displayBuffer,
      renderDriver: renderDriver ?? this.renderDriver,
      forceAdbForward: forceAdbForward ?? this.forceAdbForward,
      renderFit: renderFit ?? this.renderFit,
      noWindowAspectRatioLock:
          noWindowAspectRatioLock ?? this.noWindowAspectRatioLock,
      keepActive: keepActive ?? this.keepActive,
      tcpip: tcpip ?? this.tcpip,
      tcpipAddress: tcpipAddress ?? this.tcpipAddress,
      selectTcpip: selectTcpip ?? this.selectTcpip,
      tunnelHost: tunnelHost ?? this.tunnelHost,
      tunnelPort: tunnelPort ?? this.tunnelPort,
      verbosity: verbosity ?? this.verbosity,
      noCleanup: noCleanup ?? this.noCleanup,
      noDownsizeOnError: noDownsizeOnError ?? this.noDownsizeOnError,
      v4l2Sink: v4l2Sink ?? this.v4l2Sink,
      v4l2Buffer: v4l2Buffer ?? this.v4l2Buffer,
      otg: otg ?? this.otg,
      showTouches: showTouches ?? this.showTouches,
      noPowerOn: noPowerOn ?? this.noPowerOn,
      screenOffTimeout: screenOffTimeout ?? this.screenOffTimeout,
      angle: angle ?? this.angle,
      noVideo: noVideo ?? this.noVideo,
      videoCodecOptions: videoCodecOptions ?? this.videoCodecOptions,
      audioOutputBuffer: audioOutputBuffer ?? this.audioOutputBuffer,
      noAudioPlayback: noAudioPlayback ?? this.noAudioPlayback,
      requireAudio: requireAudio ?? this.requireAudio,
      displayImePolicy: displayImePolicy ?? this.displayImePolicy,
      cameraTorch: cameraTorch ?? this.cameraTorch,
      cameraZoom: cameraZoom ?? this.cameraZoom,
      gamepadMode: gamepadMode ?? this.gamepadMode,
      pushTarget: pushTarget ?? this.pushTarget,
      noClipboardAutosync: noClipboardAutosync ?? this.noClipboardAutosync,
      orientation: orientation ?? this.orientation,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      noTerminalTitle: noTerminalTitle ?? this.noTerminalTitle,
      noWindow: noWindow ?? this.noWindow,
      noPlayback: noPlayback ?? this.noPlayback,
      noVideoPlayback: noVideoPlayback ?? this.noVideoPlayback,
      selectUsb: selectUsb ?? this.selectUsb,
      port: port ?? this.port,
      killAdbOnClose: killAdbOnClose ?? this.killAdbOnClose,
      noMipmaps: noMipmaps ?? this.noMipmaps,
      ignoreVideoEncoderConstraints:
          ignoreVideoEncoderConstraints ?? this.ignoreVideoEncoderConstraints,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fullscreen': fullscreen,
      'turnScreenOff': turnScreenOff,
      'windowTitle': windowTitle,
      'crop': crop,
      'extraParameters': extraParameters,
      'videoOrientation': videoOrientation,
      'videoCodecEncoderPair': videoCodecEncoderPair,
      'stayAwake': stayAwake,
      'windowBorderless': windowBorderless,
      'windowAlwaysOnTop': windowAlwaysOnTop,
      'disableScreensaver': disableScreensaver,
      'videoBitRate': videoBitRate,
      'maxFps': maxFps,
      'maxSize': maxSize,
      'selectedPackage': selectedPackage,
      'printFps': printFps,
      'timeLimit': timeLimit,
      'powerOffOnClose': powerOffOnClose,
      'hwdec': hwdec,
      'minSizeAlignment': minSizeAlignment,
      'audioBitRate': audioBitRate,
      'audioBuffer': audioBuffer,
      'audioDup': audioDup,
      'noAudio': noAudio,
      'audioCodecOptions': audioCodecOptions,
      'audioCodecEncoderPair': audioCodecEncoderPair,
      'audioSource': audioSource,
      'outputFormat': outputFormat,
      'recordEnabled': recordEnabled,
      'outputFile': outputFile,
      'recordOrientation': recordOrientation,
      'newDisplay': newDisplay,
      'resolution': resolution,
      'noVdDestroyContent': noVdDestroyContent,
      'noVdSystemDecorations': noVdSystemDecorations,
      'flexDisplay': flexDisplay,
      'dpi': dpi,
      'useCamera': useCamera,
      'cameraId': cameraId,
      'cameraSize': cameraSize,
      'cameraFacing': cameraFacing,
      'cameraFps': cameraFps,
      'cameraAr': cameraAr,
      'cameraHighSpeed': cameraHighSpeed,
      'noControl': noControl,
      'noMouseHover': noMouseHover,
      'legacyPaste': legacyPaste,
      'noKeyRepeat': noKeyRepeat,
      'rawKeyEvents': rawKeyEvents,
      'preferText': preferText,
      'mouseBind': mouseBind,
      'keyboardMode': keyboardMode,
      'mouseMode': mouseMode,
      'windowX': windowX,
      'windowY': windowY,
      'windowWidth': windowWidth,
      'windowHeight': windowHeight,
      'rotation': rotation,
      'displayId': displayId,
      'displayBuffer': displayBuffer,
      'renderDriver': renderDriver,
      'forceAdbForward': forceAdbForward,
      'renderFit': renderFit,
      'noWindowAspectRatioLock': noWindowAspectRatioLock,
      'keepActive': keepActive,
      'tcpip': tcpip,
      // Key kept from when the field was mislabelled as a port.
      'tcpipPort': tcpipAddress,
      'selectTcpip': selectTcpip,
      'tunnelHost': tunnelHost,
      'tunnelPort': tunnelPort,
      'verbosity': verbosity,
      'noCleanup': noCleanup,
      'noDownsizeOnError': noDownsizeOnError,
      'v4l2Sink': v4l2Sink,
      'v4l2Buffer': v4l2Buffer,
      'otg': otg,
      'showTouches': showTouches,
      'noPowerOn': noPowerOn,
      'screenOffTimeout': screenOffTimeout,
      'angle': angle,
      'noVideo': noVideo,
      'videoCodecOptions': videoCodecOptions,
      'audioOutputBuffer': audioOutputBuffer,
      'noAudioPlayback': noAudioPlayback,
      'requireAudio': requireAudio,
      'displayImePolicy': displayImePolicy,
      'cameraTorch': cameraTorch,
      'cameraZoom': cameraZoom,
      'gamepadMode': gamepadMode,
      'pushTarget': pushTarget,
      'noClipboardAutosync': noClipboardAutosync,
      'orientation': orientation,
      'backgroundColor': backgroundColor,
      'noTerminalTitle': noTerminalTitle,
      'noWindow': noWindow,
      'noPlayback': noPlayback,
      'noVideoPlayback': noVideoPlayback,
      'selectUsb': selectUsb,
      'port': port,
      'killAdbOnClose': killAdbOnClose,
      'noMipmaps': noMipmaps,
      'ignoreVideoEncoderConstraints': ignoreVideoEncoderConstraints,
    };
  }

  factory ScrcpyCommand.fromJson(Map<String, dynamic> json) {
    // Older files have no switch keys; the switch was implied by these values.
    String text(String key) => json[key] as String? ?? '';
    final outputFile = text('outputFile');
    final tcpipAddress = text('tcpipPort');
    final anyCameraField = [
      'cameraId',
      'cameraSize',
      'cameraFacing',
      'cameraFps',
      'cameraAr',
    ].any((key) => text(key).isNotEmpty);
    return ScrcpyCommand(
      fullscreen: json['fullscreen'] as bool? ?? false,
      turnScreenOff: json['turnScreenOff'] as bool? ?? false,
      windowTitle: json['windowTitle'] as String? ?? '',
      crop: json['crop'] as String? ?? '',
      extraParameters: json['extraParameters'] as String? ?? '',
      videoOrientation: json['videoOrientation'] as String? ?? '',
      videoCodecEncoderPair: json['videoCodecEncoderPair'] as String? ?? '',
      stayAwake: json['stayAwake'] as bool? ?? false,
      windowBorderless: json['windowBorderless'] as bool? ?? false,
      windowAlwaysOnTop: json['windowAlwaysOnTop'] as bool? ?? false,
      disableScreensaver: json['disableScreensaver'] as bool? ?? false,
      videoBitRate: json['videoBitRate'] as String? ?? '',
      maxFps: json['maxFps'] as String? ?? '',
      maxSize: json['maxSize'] as String? ?? '',
      selectedPackage: json['selectedPackage'] as String? ?? '',
      printFps: json['printFps'] as bool? ?? false,
      timeLimit: json['timeLimit'] as String? ?? '',
      powerOffOnClose: json['powerOffOnClose'] as bool? ?? false,
      hwdec: json['hwdec'] as String? ?? '',
      minSizeAlignment: json['minSizeAlignment'] as String? ?? '',
      audioBitRate: json['audioBitRate'] as String? ?? '',
      audioBuffer: json['audioBuffer'] as String? ?? '',
      audioDup: json['audioDup'] as bool? ?? false,
      noAudio: json['noAudio'] as bool? ?? false,
      audioCodecOptions: json['audioCodecOptions'] as String? ?? '',
      audioCodecEncoderPair: json['audioCodecEncoderPair'] as String? ?? '',
      audioSource: json['audioSource'] as String? ?? '',
      outputFormat: json['outputFormat'] as String? ?? '',
      recordEnabled: json['recordEnabled'] as bool? ?? outputFile.isNotEmpty,
      outputFile: outputFile,
      recordOrientation: json['recordOrientation'] as String? ?? '',
      newDisplay: json['newDisplay'] as bool? ?? false,
      resolution: json['resolution'] as String? ?? '',
      noVdDestroyContent: json['noVdDestroyContent'] as bool? ?? false,
      noVdSystemDecorations: json['noVdSystemDecorations'] as bool? ?? false,
      flexDisplay: json['flexDisplay'] as bool? ?? false,
      dpi: json['dpi'] as String? ?? '',
      useCamera: json['useCamera'] as bool? ?? anyCameraField,
      cameraId: json['cameraId'] as String? ?? '',
      cameraSize: json['cameraSize'] as String? ?? '',
      cameraFacing: json['cameraFacing'] as String? ?? '',
      cameraFps: json['cameraFps'] as String? ?? '',
      cameraAr: json['cameraAr'] as String? ?? '',
      cameraHighSpeed: json['cameraHighSpeed'] as bool? ?? false,
      noControl: json['noControl'] as bool? ?? false,
      noMouseHover: json['noMouseHover'] as bool? ?? false,
      legacyPaste: json['legacyPaste'] as bool? ?? false,
      noKeyRepeat: json['noKeyRepeat'] as bool? ?? false,
      rawKeyEvents: json['rawKeyEvents'] as bool? ?? false,
      preferText: json['preferText'] as bool? ?? false,
      mouseBind: json['mouseBind'] as String? ?? '',
      keyboardMode: json['keyboardMode'] as String? ?? '',
      mouseMode: json['mouseMode'] as String? ?? '',
      windowX: json['windowX'] as String? ?? '',
      windowY: json['windowY'] as String? ?? '',
      windowWidth: json['windowWidth'] as String? ?? '',
      windowHeight: json['windowHeight'] as String? ?? '',
      rotation: json['rotation'] as String? ?? '',
      displayId: json['displayId'] as String? ?? '',
      displayBuffer: json['displayBuffer'] as String? ?? '',
      renderDriver: json['renderDriver'] as String? ?? '',
      forceAdbForward: json['forceAdbForward'] as bool? ?? false,
      renderFit: json['renderFit'] as String? ?? '',
      noWindowAspectRatioLock:
          json['noWindowAspectRatioLock'] as bool? ?? false,
      keepActive: json['keepActive'] as bool? ?? false,
      tcpip: json['tcpip'] as bool? ?? tcpipAddress.isNotEmpty,
      tcpipAddress: tcpipAddress,
      selectTcpip: json['selectTcpip'] as bool? ?? false,
      tunnelHost: json['tunnelHost'] as String? ?? '',
      tunnelPort: json['tunnelPort'] as String? ?? '',
      verbosity: json['verbosity'] as String? ?? '',
      noCleanup: json['noCleanup'] as bool? ?? false,
      noDownsizeOnError: json['noDownsizeOnError'] as bool? ?? false,
      v4l2Sink: json['v4l2Sink'] as String? ?? '',
      v4l2Buffer: json['v4l2Buffer'] as String? ?? '',
      otg: json['otg'] as bool? ?? false,
      showTouches: json['showTouches'] as bool? ?? false,
      noPowerOn: json['noPowerOn'] as bool? ?? false,
      screenOffTimeout: text('screenOffTimeout'),
      angle: text('angle'),
      noVideo: json['noVideo'] as bool? ?? false,
      videoCodecOptions: text('videoCodecOptions'),
      audioOutputBuffer: text('audioOutputBuffer'),
      noAudioPlayback: json['noAudioPlayback'] as bool? ?? false,
      requireAudio: json['requireAudio'] as bool? ?? false,
      displayImePolicy: text('displayImePolicy'),
      cameraTorch: json['cameraTorch'] as bool? ?? false,
      cameraZoom: text('cameraZoom'),
      gamepadMode: text('gamepadMode'),
      pushTarget: text('pushTarget'),
      noClipboardAutosync: json['noClipboardAutosync'] as bool? ?? false,
      orientation: text('orientation'),
      backgroundColor: text('backgroundColor'),
      noTerminalTitle: json['noTerminalTitle'] as bool? ?? false,
      noWindow: json['noWindow'] as bool? ?? false,
      noPlayback: json['noPlayback'] as bool? ?? false,
      noVideoPlayback: json['noVideoPlayback'] as bool? ?? false,
      selectUsb: json['selectUsb'] as bool? ?? false,
      port: text('port'),
      killAdbOnClose: json['killAdbOnClose'] as bool? ?? false,
      noMipmaps: json['noMipmaps'] as bool? ?? false,
      ignoreVideoEncoderConstraints:
          json['ignoreVideoEncoderConstraints'] as bool? ?? false,
    );
  }

  // Same-panel requirements scrcpy enforces (app/src/cli.c, v5.0.1). Each
  // `...Blocked` getter is null while its options apply, or the reason they
  // don't, which the panel shows first in the option's tooltip. A blocked
  // option is greyed out and left out of toCliString, so its value survives
  // until it applies again.

  /// Resolution, DPI, Flex Display and the VD flags need `--new-display`.
  String? get virtualDisplayOptionsBlocked =>
      newDisplay ? null : 'Needs New Display to be enabled.';

  /// File name, format and orientation need `--record`.
  String? get recordingOptionsBlocked =>
      recordEnabled ? null : 'Needs Enable Recording to be enabled.';

  /// Every other audio option is moot with `--no-audio`.
  String? get audioOptionsBlocked => noAudio ? 'No Audio is on.' : null;

  /// Keyboard and mouse input need control (control.md).
  String? get controlOptionsBlocked => noControl ? 'No Control is on.' : null;

  /// The camera fields need `--video-source=camera`.
  String? get cameraOptionsBlocked => useCamera ? null : 'Needs Use Camera.';

  /// An address only applies to `--tcpip`.
  String? get tcpipAddressBlocked =>
      tcpip ? null : 'Needs Connect over TCP/IP to be enabled.';

  /// Prefer Text, Raw Key Events and No Key Repeat need the sdk keyboard; an
  /// empty mode resolves to sdk only while control is on.
  String? get keyboardSdkOptionsBlocked =>
      controlOptionsBlocked ??
      (keyboardMode.isEmpty || keyboardMode == 'sdk'
          ? null
          : 'Needs Keyboard Mode sdk (or no mode set).');

  /// No Mouse Hover needs the sdk mouse, resolved like the keyboard.
  String? get mouseSdkOptionsBlocked =>
      controlOptionsBlocked ??
      (mouseMode.isEmpty || mouseMode == 'sdk'
          ? null
          : 'Needs Mouse Mode sdk (or no mode set).');

  String? get cameraHighSpeedBlocked =>
      cameraOptionsBlocked ??
      (cameraFps.isNotEmpty ? null : 'Needs Camera FPS to be set.');

  /// An empty audio source switches to playback when Audio Dup is set.
  String? get audioDupBlocked =>
      audioOptionsBlocked ??
      (audioSource.isEmpty || audioSource == 'playback'
          ? null
          : 'Needs Audio Source playback (or no source set).');

  /// `--orientation` sets the display and the record orientation in one go
  /// and would override the separate values (video.md).
  String? get separateOrientationBlocked =>
      orientation.isNotEmpty ? 'Orientation is set.' : null;

  String? get recordOrientationBlocked =>
      recordingOptionsBlocked ?? separateOrientationBlocked;

  String? get v4l2BufferBlocked =>
      v4l2Sink.isNotEmpty ? null : 'Needs V4L2 Sink to be set.';

  /// `--no-playback` covers both, and `--no-window` implies no video playback.
  String? get noVideoPlaybackBlocked => noPlayback
      ? 'No Playback is on.'
      : (noWindow ? 'No Window is on.' : null);

  String? get noAudioPlaybackBlocked =>
      audioOptionsBlocked ?? (noPlayback ? 'No Playback is on.' : null);

  /// The IME policy applies to a secondary display only (virtual-display.md);
  /// scrcpy treats display 0 as "not set".
  String? get displayImePolicyBlocked =>
      newDisplay || (displayId.isNotEmpty && displayId != '0')
      ? null
      : 'Needs New Display or a Display ID other than 0.';

  bool get recordingOptionsAvailable => recordingOptionsBlocked == null;
  bool get audioOptionsAvailable => audioOptionsBlocked == null;
  bool get controlOptionsAvailable => controlOptionsBlocked == null;
  bool get keyboardSdkOptionsAvailable => keyboardSdkOptionsBlocked == null;
  bool get mouseSdkOptionsAvailable => mouseSdkOptionsBlocked == null;
  bool get cameraHighSpeedAvailable => cameraHighSpeedBlocked == null;
  bool get audioDupAvailable => audioDupBlocked == null;
  bool get v4l2BufferAvailable => v4l2BufferBlocked == null;

  /// Recording file name used while File Name is empty.
  static String defaultRecordingName(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Scrcpy_${t.year}_${two(t.month)}_${two(t.day)}_'
        '${two(t.hour)}_${two(t.minute)}_${two(t.second)}';
  }

  /// Where `--record` writes. A bare name lands in [recordingsDirectory], a
  /// name with a folder is used as typed. A chosen format replaces a known
  /// recording extension (clip.mkv + mp4 = clip.mp4) instead of stacking.
  String recordingPath(String recordingsDirectory, {DateTime? now}) {
    // Windows "Copy as path" wraps the path in double quotes.
    final typed =
        outputFile.length > 1 &&
            outputFile.startsWith('"') &&
            outputFile.endsWith('"')
        ? outputFile.substring(1, outputFile.length - 1)
        : outputFile;
    var name = typed.isEmpty
        ? defaultRecordingName(now ?? DateTime.now())
        : typed;
    if (outputFormat.isNotEmpty) {
      final ext = p.extension(name);
      if (recordFormats.contains(ext.replaceFirst('.', '').toLowerCase())) {
        name = name.substring(0, name.length - ext.length);
      }
      name = '$name.$outputFormat';
    }
    return p.split(name).length > 1 ? name : p.join(recordingsDirectory, name);
  }

  // A half-typed value such as "-" or "M" is left out, not sent.
  static final _signedInt = RegExp(r'^-?\d+$');
  static final _bitRate = RegExp(r'^\d+[KkMm]?$');
  static final _signedDecimal = RegExp(r'^-?\d+(\.\d+)?$');

  /// Generates the flag portion of the scrcpy command.
  ///
  /// Window title and serial are NOT included; CommandNotifier.fullCommand
  /// handles those, and passes the folder bare recording names go to.
  String toCliString({String recordingsDirectory = '', DateTime? now}) {
    final parts = <String>[];

    // GeneralCastOptions
    if (selectedPackage.isNotEmpty) parts.add('--start-app=$selectedPackage');
    if (fullscreen) parts.add('--fullscreen');
    if (turnScreenOff) parts.add('--turn-screen-off');
    if (crop.isNotEmpty) parts.add('--crop=$crop');
    if (videoOrientation.isNotEmpty) {
      parts.add('--capture-orientation=$videoOrientation');
    }
    if (stayAwake) parts.add('--stay-awake');
    if (_bitRate.hasMatch(videoBitRate)) {
      parts.add('--video-bit-rate=$videoBitRate');
    }
    if (maxFps.isNotEmpty) parts.add('--max-fps=$maxFps');
    if (maxSize.isNotEmpty) parts.add('--max-size=$maxSize');
    if (windowBorderless) parts.add('--window-borderless');
    if (windowAlwaysOnTop) parts.add('--always-on-top');
    if (videoCodecEncoderPair.isNotEmpty) parts.add(videoCodecEncoderPair);
    if (printFps) parts.add('--print-fps');
    if (timeLimit.isNotEmpty) parts.add('--time-limit=$timeLimit');
    if (powerOffOnClose) parts.add('--power-off-on-close');
    if (hwdec.isNotEmpty) parts.add('--hwdec=$hwdec');
    if (minSizeAlignment.isNotEmpty) {
      parts.add('--min-size-alignment=$minSizeAlignment');
    }
    if (extraParameters.isNotEmpty) parts.add(extraParameters);
    if (disableScreensaver) parts.add('--disable-screensaver');
    if (showTouches) parts.add('--show-touches');
    if (noPowerOn) parts.add('--no-power-on');
    if (screenOffTimeout.isNotEmpty) {
      parts.add('--screen-off-timeout=$screenOffTimeout');
    }
    if (_signedDecimal.hasMatch(angle)) parts.add('--angle=$angle');
    if (noVideo) parts.add('--no-video');
    if (videoCodecOptions.isNotEmpty) {
      parts.add('--video-codec-options=$videoCodecOptions');
    }
    if (ignoreVideoEncoderConstraints) {
      parts.add('--ignore-video-encoder-constraints');
    }

    // AudioOptions
    if (audioOptionsAvailable) {
      if (_bitRate.hasMatch(audioBitRate)) {
        parts.add('--audio-bit-rate=$audioBitRate');
      }
      if (audioBuffer.isNotEmpty) parts.add('--audio-buffer=$audioBuffer');
      if (audioSource.isNotEmpty) parts.add('--audio-source=$audioSource');
      if (audioCodecEncoderPair.isNotEmpty) parts.add(audioCodecEncoderPair);
      if (audioCodecOptions.isNotEmpty) {
        parts.add('--audio-codec-options=$audioCodecOptions');
      }
      if (audioOutputBuffer.isNotEmpty) {
        parts.add('--audio-output-buffer=$audioOutputBuffer');
      }
      if (requireAudio) parts.add('--require-audio');
    }
    if (audioDup && audioDupAvailable) parts.add('--audio-dup');
    if (noAudio) parts.add('--no-audio');
    if (noAudioPlayback && noAudioPlaybackBlocked == null) {
      parts.add('--no-audio-playback');
    }

    // ScreenRecordingOptions
    if (recordingOptionsAvailable) {
      if (recordOrientation.isNotEmpty && recordOrientationBlocked == null) {
        parts.add('--record-orientation=$recordOrientation');
      }
      if (outputFormat.isNotEmpty) parts.add('--record-format=$outputFormat');
      // The command runs through a shell, so a space must not split the path.
      final path = recordingPath(recordingsDirectory, now: now);
      parts.add(path.contains(' ') ? '--record="$path"' : '--record=$path');
    }

    // VirtualDisplayOptions
    if (newDisplay) {
      final buf = StringBuffer('--new-display');
      if (resolution.isNotEmpty) {
        buf.write('=$resolution');
        if (dpi.isNotEmpty) buf.write('/$dpi');
      } else if (dpi.isNotEmpty) {
        buf.write('=/$dpi');
      }
      parts.add(buf.toString());
      if (flexDisplay) parts.add('--flex-display');
      if (noVdDestroyContent) parts.add('--no-vd-destroy-content');
      if (noVdSystemDecorations) parts.add('--no-vd-system-decorations');
    }

    // CameraOptions
    if (useCamera) {
      parts.add('--video-source=camera');
      if (cameraId.isNotEmpty) parts.add('--camera-id=$cameraId');
      if (cameraSize.isNotEmpty) parts.add('--camera-size=$cameraSize');
      if (cameraFacing.isNotEmpty) parts.add('--camera-facing=$cameraFacing');
      if (cameraFps.isNotEmpty) parts.add('--camera-fps=$cameraFps');
      if (cameraAr.isNotEmpty) parts.add('--camera-ar=$cameraAr');
      if (cameraHighSpeed && cameraHighSpeedAvailable) {
        parts.add('--camera-high-speed');
      }
      if (cameraTorch) parts.add('--camera-torch');
      if (cameraZoom.isNotEmpty) parts.add('--camera-zoom=$cameraZoom');
    }

    // InputControlOptions
    final control = controlOptionsAvailable;
    if (control && keyboardMode.isNotEmpty) {
      parts.add('--keyboard=$keyboardMode');
    }
    if (control && mouseMode.isNotEmpty) parts.add('--mouse=$mouseMode');
    if (noControl) parts.add('--no-control');
    if (noMouseHover && mouseSdkOptionsAvailable) parts.add('--no-mouse-hover');
    if (control && legacyPaste) parts.add('--legacy-paste');
    if (keyboardSdkOptionsAvailable) {
      if (noKeyRepeat) parts.add('--no-key-repeat');
      if (rawKeyEvents) parts.add('--raw-key-events');
      if (preferText) parts.add('--prefer-text');
    }
    if (control && mouseBind.isNotEmpty) parts.add('--mouse-bind=$mouseBind');
    if (control && gamepadMode.isNotEmpty) {
      parts.add('--gamepad=$gamepadMode');
    }
    if (control && pushTarget.isNotEmpty) {
      parts.add(
        pushTarget.contains(' ')
            ? '--push-target="$pushTarget"'
            : '--push-target=$pushTarget',
      );
    }
    if (control && noClipboardAutosync) parts.add('--no-clipboard-autosync');

    // DisplayWindowOptions
    if (_signedInt.hasMatch(windowX)) parts.add('--window-x=$windowX');
    if (_signedInt.hasMatch(windowY)) parts.add('--window-y=$windowY');
    if (windowWidth.isNotEmpty) parts.add('--window-width=$windowWidth');
    if (windowHeight.isNotEmpty) parts.add('--window-height=$windowHeight');
    if (rotation.isNotEmpty && separateOrientationBlocked == null) {
      parts.add('--display-orientation=$rotation');
    }
    if (displayId.isNotEmpty) parts.add('--display-id=$displayId');
    // Set in Virtual Display, but also applies to a Display ID.
    if (displayImePolicy.isNotEmpty && displayImePolicyBlocked == null) {
      parts.add('--display-ime-policy=$displayImePolicy');
    }
    if (displayBuffer.isNotEmpty) parts.add('--video-buffer=$displayBuffer');
    if (renderDriver.isNotEmpty) parts.add('--render-driver=$renderDriver');
    if (forceAdbForward) parts.add('--force-adb-forward');
    if (renderFit.isNotEmpty) parts.add('--render-fit=$renderFit');
    if (noWindowAspectRatioLock) parts.add('--no-window-aspect-ratio-lock');
    if (keepActive) parts.add('--keep-active');
    if (orientation.isNotEmpty) parts.add('--orientation=$orientation');
    if (backgroundColor.isNotEmpty) {
      parts.add('--background-color=$backgroundColor');
    }
    if (noTerminalTitle) parts.add('--no-terminal-title');
    if (noWindow) parts.add('--no-window');
    if (noPlayback) parts.add('--no-playback');
    if (noVideoPlayback && noVideoPlaybackBlocked == null) {
      parts.add('--no-video-playback');
    }
    if (noMipmaps) parts.add('--no-mipmaps');

    // NetworkConnectionOptions
    if (tcpip) {
      parts.add(tcpipAddress.isEmpty ? '--tcpip' : '--tcpip=$tcpipAddress');
    }
    if (selectTcpip) parts.add('--select-tcpip');
    if (tunnelHost.isNotEmpty) parts.add('--tunnel-host=$tunnelHost');
    if (tunnelPort.isNotEmpty) parts.add('--tunnel-port=$tunnelPort');
    if (selectUsb) parts.add('--select-usb');
    if (port.isNotEmpty) parts.add('--port=$port');
    if (killAdbOnClose) parts.add('--kill-adb-on-close');

    // AdvancedOptions
    if (verbosity.isNotEmpty) parts.add('--verbosity=$verbosity');
    if (noCleanup) parts.add('--no-cleanup');
    if (noDownsizeOnError) parts.add('--no-downsize-on-error');
    if (v4l2Sink.isNotEmpty) parts.add('--v4l2-sink=$v4l2Sink');
    if (v4l2Buffer.isNotEmpty && v4l2BufferAvailable) {
      parts.add('--v4l2-buffer=$v4l2Buffer');
    }

    // OtgModeOptions
    if (otg) parts.add('--otg');

    return parts.join(' ');
  }
}
