import 'package:flutter/material.dart';
import '../models/package_commands.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/command_panel.dart';
import '../widgets/page_header.dart';
import '../widgets/surrounding_panel.dart';
import '../services/log_service.dart';
import '../services/settings_service.dart';
import '../utils/command_executor.dart';
import '../theme/app_theme_colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../services/update_service.dart';
import '../widgets/confirm_destructive.dart';

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key});

  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  String _version = '';
  UpdateService? _updateResult;
  bool _hideUpdateBanner = false;
  bool _checkingUpdates = false;

  bool get _startupCheckOn =>
      SettingsService.currentSettings?.checkForUpdatesOnStartup ?? true;

  @override
  void initState() {
    super.initState();
    _loadVersion();
    if (_startupCheckOn) _checkForUpdates();
  }

  Future<void> _loadVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _version = packageInfo.version;
    });
  }

  /// [manual] is the Check for updates button, which reports every outcome.
  Future<void> _checkForUpdates({bool manual = false}) async {
    setState(() => _checkingUpdates = true);
    final result = await UpdateService.checkForUpdate();
    if (!mounted) return;
    setState(() {
      _checkingUpdates = false;
      _updateResult = result;
      _hideUpdateBanner = false;
    });
    if (!manual) return;
    if (result.stableInfo == null) {
      showAppSnackBar(
        context,
        'Could not check for updates',
        type: AppSnackBarType.error,
      );
    } else if (result.channelUpdate == null) {
      showAppSnackBar(
        context,
        'You have the latest version',
        type: AppSnackBarType.success,
      );
    }
  }

  ReleaseInfo? get _bannerRelease => _hideUpdateBanner
      ? null
      : _updateResult?.resourcesBannerRelease(startupCheckOn: _startupCheckOn);

  @override
  Widget build(BuildContext context) {
    // Categories of external URLs
    final officialScrcpy = [
      {
        'title': 'Scrcpy',
        'description': 'Official GitHub repository for the scrcpy project.',
        'url': 'https://github.com/Genymobile/scrcpy',
      },
      {
        'title': 'Documentation',
        'description': 'Read the full README and setup instructions.',
        'url': 'https://github.com/Genymobile/scrcpy#readme',
      },
      {
        'title': 'Issues',
        'description': 'Track issues and contribute to development.',
        'url': 'https://github.com/Genymobile/scrcpy/issues',
      },
    ];

    final similarProjects = [
      {
        'title': 'QtScrcpy (by barry-ran)',
        'description':
            'A Qt-based GUI project for displaying and controlling Android devices with scrcpy.',
        'url': 'https://github.com/barry-ran/QtScrcpy',
      },
      {
        'title': 'flutter-scrcpygui (by pizi-0)',
        'description':
            'A Flutter-based scrcpy GUI project with desktop-focused controls and features.',
        'url': 'https://github.com/pizi-0/flutter-scrcpygui',
      },
    ];

    final myScrcpyGui = [
      {
        'title': 'Scrcpy GUI',
        'description':
            'The application you are currently staring at. Thank you for using it!',
        'url': 'https://github.com/GeorgeEnglezos/Scrcpy-GUI',
      },
      {
        'title': 'Documentation',
        'description':
            'I promise I will update the docs someday. Use your instinct for the time being!',
        'url': 'https://github.com/GeorgeEnglezos/Scrcpy-GUI#readme',
      },
      {
        'title': 'Issues',
        'description':
            'Any feedback is appreciated, good or bad. There are no bad ideas, only things I am bored of implementing.',
        'url': 'https://github.com/GeorgeEnglezos/Scrcpy-GUI/issues/new',
      },
      {
        'title': 'Web Scrcpy',
        'description':
            'A very light web version of the app built with Angular.',
        'url': 'https://scrcpy-ui.web.app/',
      },
      {
        'title': 'Helper APK',
        'description':
            'The Android helper app used by ScrcpyGUI to extract app icons and labels directly from your device.',
        'url':
            'https://github.com/GeorgeEnglezos/android-icon-label-exporter-apk',
      },
      {
        'title': 'Support',
        'description':
            'Here is my Paypal if you want to support me. Thank you very much!',
        'url': 'https://paypal.me/GeorgeEnglezos',
      },
    ];

    // FAQ Questions & Answers
    final faqs = [
      {
        'question': "Why doesn't the app work?",
        'answer':
            "This app doesn't ship with scrcpy; you need to download it separately. "
            "If you have scrcpy and 'scrcpy --version' works, make sure USB debugging is enabled on your Android device.",
      },
      {
        'question': 'How do I install Scrcpy?',
        'answer':
            'You can install Scrcpy using WinGet, Chocolatey or Scoop on Windows, Homebrew or MacPorts '
            'on macOS, or pacman (Arch), dnf (Fedora) or emerge (Gentoo) on Linux. The apt and snap '
            'packages are outdated. See the Install / Uninstall section below.',
      },
      {
        'question': "Why can't I see my device?",
        'answer':
            'Make sure USB debugging is enabled on your Android device and that your computer can detect it with "adb devices".',
      },
      {
        'question': 'Can I use this GUI for Scrcpy on any OS?',
        'answer':
            'Yes, the GUI is built using Flutter and runs on Windows, macOS, and Linux. '
            'If you find a bug, please specify the platform.',
      },
      {
        'question': 'Is the app in active development?',
        'answer':
            "I don't have a specific schedule for updates; they are random whenever I think of something cool or a bug is found.",
      },
      {
        'question': 'I found a bug! Where do I report it?',
        'answer':
            'Please open an issue on the GitHub repository at https://github.com/GeorgeEnglezos/Scrcpy-GUI/issues/new with details about the bug and your platform.',
      },
    ];

    // Helpful troubleshooting commands
    final helpfulCommands = [
      'adb devices',
      'adb shell pm list packages',
      'scrcpy --list-encoders',
      'scrcpy --version',
      'scrcpy --help',
    ];

    // Small badge shown before a command, naming the OS / Linux distro it
    // applies to (e.g. "Arch", "Fedora") so users can find the right one.
    Widget labelChip(String text) {
      return Container(
        width: 104,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: context.appPrimary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.appPrimary,
          ),
        ),
      );
    }

    Widget buildCategory(String title, List<Map<String, String>> links) {
      return SurroundingPanel(
        icon: Icons.link,
        title: title,
        contentPadding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const gap = 16.0;
            final columns = (constraints.maxWidth / 320).floor().clamp(1, 4);
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final link in links)
                  SizedBox(
                    width: width,
                    height: 132,
                    child: _LinkCard(
                      title: link['title']!,
                      description: link['description']!,
                      onTap: () => _openLink(context, link['url']!),
                    ),
                  ),
              ],
            );
          },
        ),
      );
    }

    Widget buildFaqs() {
      final titleColor = context.appTextPrimary;
      final answerColor = context.appTextSecondary;
      return SurroundingPanel(
        icon: Icons.question_answer,
        title: 'FAQs',
        contentPadding: const EdgeInsets.all(12),
        child: Column(
          children: faqs.map((faq) {
            return ExpansionTile(
              title: Text(
                faq['question']!,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: titleColor,
                ),
              ),
              iconColor: context.appPrimary,
              collapsedIconColor: answerColor,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    faq['answer']!,
                    style: TextStyle(color: answerColor),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.appBackground,
      body: Column(
        children: [
          // Fixed header at the top
          Column(
            children: [
              if (_bannerRelease case final release?)
                _buildUpdateBanner(release),
              PageHeader(
                icon: Icons.info_outline,
                title: 'Resources',
                subtitle: 'Scrcpy GUI v$_version, by George Englezos',
                actions: [
                  if (!_startupCheckOn)
                    OutlinedButton.icon(
                      onPressed: _checkingUpdates
                          ? null
                          : () => _checkForUpdates(manual: true),
                      icon: const Icon(Icons.update, size: 18),
                      label: const Text('Check for updates'),
                    ),
                ],
              ),
            ],
          ),
          // Scrollable content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildCategory('Official Scrcpy', officialScrcpy),
                  const SizedBox(height: 24),
                  buildCategory('My Scrcpy GUI', myScrcpyGui),
                  const SizedBox(height: 24),
                  buildCategory(
                    'Similar Projects Worth Checking Out',
                    similarProjects,
                  ),
                  const SizedBox(height: 24),
                  buildFaqs(),
                  const SizedBox(height: 32),

                  // Responsive 3-column layout for command panels
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // Calculate number of columns based on available width
                      // 3 columns at full screen (>1000px), 2 columns at medium (>650px), 1 column at small
                      final double availableWidth = constraints.maxWidth;
                      final int columns = availableWidth > 1000
                          ? 3
                          : (availableWidth > 650 ? 2 : 1);
                      final double itemWidth =
                          (availableWidth - (24 * (columns - 1))) / columns;

                      return Wrap(
                        spacing: 24,
                        runSpacing: 24,
                        children: [
                          for (final tool in InstallTool.values)
                            SizedBox(
                              width: itemWidth,
                              child: _buildInstallPanel(tool, labelChip),
                            ),
                          // Helpful Commands Panel
                          SizedBox(
                            width: itemWidth,
                            child: SurroundingPanel(
                              icon: Icons.build_circle,
                              title: 'Helpful Commands',
                              contentPadding: const EdgeInsets.all(12),
                              child: Column(
                                children: helpfulCommands.map((cmd) {
                                  return CommandPanel(
                                    command: cmd,
                                    showDelete: false,
                                    onTap: () async {
                                      await CommandExecutor.executeCommand(
                                        context,
                                        cmd,
                                        source: 'Resources/HelpfulCommand',
                                        showOutputOnSuccess: true,
                                      );
                                    },
                                    onDownload: null,
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Install and uninstall rows for [tool] on this OS. Rows run only from
  /// their Run button, and uninstalls ask first.
  Widget _buildInstallPanel(
    InstallTool tool,
    Widget Function(String) labelChip,
  ) {
    final name = tool == InstallTool.scrcpy ? 'Scrcpy' : 'ADB';
    return SurroundingPanel(
      icon: Icons.download,
      title: 'Install / Uninstall $name',
      contentPadding: const EdgeInsets.all(12),
      child: Column(
        children: [
          for (final entry in packageCommandsFor(currentHostOs, tool)) ...[
            CommandPanel(
              command: entry.install,
              leading: labelChip(entry.label),
              showDelete: false,
              runOnRowTap: false,
              onRun: () => _runInstallCommand(entry.install, name),
            ),
            CommandPanel(
              command: entry.uninstall,
              leading: labelChip(entry.label),
              showDelete: false,
              runOnRowTap: false,
              onRun: () => _confirmUninstall(entry.uninstall, name),
            ),
          ],
        ],
      ),
    );
  }

  /// Installers need an interactive terminal (e.g. a sudo prompt).
  Future<void> _runInstallCommand(String command, String tool) =>
      CommandExecutor.executeCommand(
        context,
        command,
        source: 'Resources/Install$tool',
        forceNewTerminal: true,
      );

  Future<void> _confirmUninstall(String command, String tool) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Uninstall $tool?',
      message: 'This runs: $command',
      action: 'Uninstall',
    );
    if (confirmed && mounted) {
      await _runInstallCommand(command, tool);
    }
  }

  Future<void> _openLink(BuildContext context, String link) async {
    final url = Uri.parse(link);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      return;
    }
    LogService.warning('ResourcesPage/openLink', 'Cannot open $link');
    if (context.mounted) {
      showAppSnackBar(
        context,
        'Cannot open $link',
        type: AppSnackBarType.error,
      );
    }
  }

  Widget _buildUpdateBanner(ReleaseInfo release) {
    final isNightly = release.version.contains('nightly');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.08),
        border: Border(
          bottom: BorderSide(
            color: Colors.orange.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isNightly ? Icons.science_outlined : Icons.update,
              color: Colors.orange,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Text(
                  isNightly ? 'Nightly Build Available' : 'Update Available',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'v${release.version}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: () =>
                UpdateService.launchReleasePage(release.downloadUrl),
            child: Text(isNightly ? 'Download Nightly' : 'Download Update'),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: () => setState(() => _hideUpdateBanner = true),
            icon: Icon(Icons.close, color: context.appTextSecondary, size: 20),
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }
}

/// A link card: the whole card opens the link, "Open" sits on the bottom line
/// of every card so they line up.
class _LinkCard extends StatelessWidget {
  final String title;
  final String description;
  final VoidCallback onTap;

  const _LinkCard({
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.appCommandSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.appDivider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: context.appTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Text(
                description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: context.appTextSecondary),
              ),
            ),
            Text(
              'Open',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: context.appPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
