/// Syntax highlighting utility for scrcpy command strings.
library;

import 'package:flutter/material.dart';
import '../models/color_preset.dart';
import '../theme/app_colors.dart';
import '../theme/app_constants.dart';

/// Every flag the app can emit, mapped to the `panelType` of the panel that
/// sets it, so a flag shares its panel's color.
const commandFlagPanels = <String, String>{
  // Added by CommandNotifier.fullCommand and the device picker.
  '--pause-on-exit': 'Default',
  '--serial': 'Default',
  '--shortcut-mod': 'Default',
  '--start-app': 'Package Selector',
  '--window-title': 'General',
  '--fullscreen': 'General',
  '--turn-screen-off': 'General',
  '--crop': 'General',
  '--capture-orientation': 'General',
  '--stay-awake': 'General',
  '--video-bit-rate': 'General',
  '--max-fps': 'General',
  '--max-size': 'General',
  '--window-borderless': 'General',
  '--always-on-top': 'General',
  '--video-codec': 'General',
  '--video-encoder': 'General',
  '--print-fps': 'General',
  '--time-limit': 'General',
  '--power-off-on-close': 'General',
  '--hwdec': 'General',
  '--min-size-alignment': 'General',
  '--disable-screensaver': 'General',
  '--show-touches': 'General',
  '--no-power-on': 'General',
  '--screen-off-timeout': 'General',
  '--angle': 'General',
  '--no-video': 'General',
  '--video-codec-options': 'General',
  '--ignore-video-encoder-constraints': 'General',
  '--audio-bit-rate': 'Audio',
  '--audio-buffer': 'Audio',
  '--audio-source': 'Audio',
  '--audio-codec': 'Audio',
  '--audio-encoder': 'Audio',
  '--audio-codec-options': 'Audio',
  '--audio-output-buffer': 'Audio',
  '--require-audio': 'Audio',
  '--audio-dup': 'Audio',
  '--no-audio': 'Audio',
  '--no-audio-playback': 'Audio',
  '--record-orientation': 'Recording',
  '--record-format': 'Recording',
  '--record': 'Recording',
  '--new-display': 'Virtual Display',
  '--flex-display': 'Virtual Display',
  '--no-vd-destroy-content': 'Virtual Display',
  '--no-vd-system-decorations': 'Virtual Display',
  '--display-ime-policy': 'Virtual Display',
  '--video-source': 'Camera',
  '--camera-id': 'Camera',
  '--camera-size': 'Camera',
  '--camera-facing': 'Camera',
  '--camera-fps': 'Camera',
  '--camera-ar': 'Camera',
  '--camera-high-speed': 'Camera',
  '--camera-torch': 'Camera',
  '--camera-zoom': 'Camera',
  '--keyboard': 'Input Control',
  '--mouse': 'Input Control',
  '--no-control': 'Input Control',
  '--no-mouse-hover': 'Input Control',
  '--legacy-paste': 'Input Control',
  '--no-key-repeat': 'Input Control',
  '--raw-key-events': 'Input Control',
  '--prefer-text': 'Input Control',
  '--mouse-bind': 'Input Control',
  '--gamepad': 'Input Control',
  '--push-target': 'Input Control',
  '--no-clipboard-autosync': 'Input Control',
  '--window-x': 'Display/Window',
  '--window-y': 'Display/Window',
  '--window-width': 'Display/Window',
  '--window-height': 'Display/Window',
  '--display-orientation': 'Display/Window',
  '--display-id': 'Display/Window',
  '--video-buffer': 'Display/Window',
  '--render-driver': 'Display/Window',
  '--force-adb-forward': 'Display/Window',
  '--render-fit': 'Display/Window',
  '--no-window-aspect-ratio-lock': 'Display/Window',
  '--keep-active': 'Display/Window',
  '--orientation': 'Display/Window',
  '--background-color': 'Display/Window',
  '--no-terminal-title': 'Display/Window',
  '--no-window': 'Display/Window',
  '--no-playback': 'Display/Window',
  '--no-video-playback': 'Display/Window',
  '--no-mipmaps': 'Display/Window',
  '--tcpip': 'Network/Connection',
  '--select-tcpip': 'Network/Connection',
  '--tunnel-host': 'Network/Connection',
  '--tunnel-port': 'Network/Connection',
  '--select-usb': 'Network/Connection',
  '--port': 'Network/Connection',
  '--kill-adb-on-close': 'Network/Connection',
  '--verbosity': 'Advanced',
  '--no-cleanup': 'Advanced',
  '--no-downsize-on-error': 'Advanced',
  '--v4l2-sink': 'Advanced',
  '--v4l2-buffer': 'Advanced',
  '--otg': 'OTG Mode',
};

/// WCAG contrast ratio of two colors, from 1 to 21.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// [hue] darkened until it reaches 4.5:1 (WCAG AA text) on a light
/// [surface]; dark surfaces (white text per `onColor`) keep it as is.
Color readableOn(Color hue, Color surface) {
  if (onColor(surface) == Colors.white) return hue;
  var hsl = HSLColor.fromColor(hue);
  while (contrastRatio(hsl.toColor(), surface) < 4.5 && hsl.lightness > 0) {
    hsl = hsl.withLightness((hsl.lightness - 0.02).clamp(0.0, 1.0));
  }
  return hsl.toColor();
}

class CommandSyntaxHighlighter {
  /// Converts a command string into color-coded text spans. A flag takes the
  /// color of the panel that sets it ([commandFlagPanels]); [primaryColor]
  /// stands in for panels without a hue of their own, and [surfaceColor]
  /// darkens the hues so they stay readable on a light surface.
  static List<InlineSpan> getColorizedSpans(
    String command, {
    required Color commandColor,
    required Color valueColor,
    Color? unknownFlagColor,
    required Color primaryColor,
    required Color surfaceColor,
  }) {
    final parts = _splitPreservingQuotes(command);
    return parts.map((part) {
      return TextSpan(
        text: "$part ",
        style: kMonoStyle.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: _mapColor(
            part,
            commandColor: commandColor,
            valueColor: valueColor,
            unknownFlagColor: unknownFlagColor,
            primaryColor: primaryColor,
            surfaceColor: surfaceColor,
          ),
        ),
      );
    }).toList();
  }

  /// Splits a command into parts on spaces that are outside double quotes.
  ///
  /// Keeps quoted values (e.g. `--window-title="A14 Last"`) as a single part
  /// so the whole flag and its value share one color, instead of the text
  /// after the space falling through to the default value color. Quote
  /// characters are preserved in the returned parts so the preview still
  /// shows the command exactly as it will run.
  static List<String> _splitPreservingQuotes(String command) {
    final parts = <String>[];
    final sb = StringBuffer();
    bool inQuotes = false;
    bool hasPart = false;
    for (int i = 0; i < command.length; i++) {
      final c = command[i];
      if (c == '"') {
        inQuotes = !inQuotes;
        sb.write(c);
        hasPart = true;
      } else if (c == ' ' && !inQuotes) {
        if (hasPart) {
          parts.add(sb.toString());
          sb.clear();
          hasPart = false;
        }
      } else {
        sb.write(c);
        hasPart = true;
      }
    }
    if (hasPart) parts.add(sb.toString());
    return parts;
  }

  /// Looks a flag up by its name (the text before `=`).
  static Color _mapColor(
    String part, {
    required Color commandColor,
    required Color valueColor,
    Color? unknownFlagColor,
    required Color primaryColor,
    required Color surfaceColor,
  }) {
    if (part.startsWith("scrcpy")) return commandColor;
    if (!part.startsWith("--")) return valueColor;

    final panel = commandFlagPanels[part.split('=').first];
    final unknown = unknownFlagColor ?? commandColor;
    if (panel == null) return unknown;
    return readableOn(panelColors[panel] ?? primaryColor, surfaceColor);
  }
}
