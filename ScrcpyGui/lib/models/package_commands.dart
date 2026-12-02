/// Package-manager commands that install and remove scrcpy and adb, shared by
/// the setup wizard and the Resources page.
library;

import 'dart:io';

/// The host platform, as far as install commands are concerned.
enum HostOs { windows, macos, linux }

HostOs get currentHostOs => Platform.isWindows
    ? HostOs.windows
    : Platform.isMacOS
    ? HostOs.macos
    : HostOs.linux;

enum InstallTool { scrcpy, adb }

class PackageCommand {
  final HostOs os;
  final InstallTool tool;

  /// Package manager or distribution, shown as the row label.
  final String label;
  final String install;
  final String uninstall;

  const PackageCommand(
    this.os,
    this.tool,
    this.label,
    this.install,
    this.uninstall,
  );
}

/// Install lines from `Official-docs/{windows,macos,linux}.md`, each paired
/// with the same package manager's remove command. The first entry per OS and
/// tool is the one the wizard recommends.
///
/// Upstream marks the Debian/Ubuntu apt scrcpy package and the snap as
/// obsolete, so neither is listed. WinGet takes `--exact`, not `--id`. The
/// Linux lines gain `sudo` because they are run from a user terminal.
const packageCommands = <PackageCommand>[
  PackageCommand(
    HostOs.windows,
    InstallTool.scrcpy,
    'WinGet',
    'winget install --exact Genymobile.scrcpy',
    'winget uninstall --exact Genymobile.scrcpy',
  ),
  PackageCommand(
    HostOs.windows,
    InstallTool.scrcpy,
    'Chocolatey',
    'choco install scrcpy',
    'choco uninstall scrcpy',
  ),
  PackageCommand(
    HostOs.windows,
    InstallTool.scrcpy,
    'Scoop',
    'scoop install scrcpy',
    'scoop uninstall scrcpy',
  ),
  PackageCommand(
    HostOs.windows,
    InstallTool.adb,
    'Chocolatey',
    'choco install adb',
    'choco uninstall adb',
  ),
  PackageCommand(
    HostOs.windows,
    InstallTool.adb,
    'Scoop',
    'scoop install adb',
    'scoop uninstall adb',
  ),
  PackageCommand(
    HostOs.macos,
    InstallTool.scrcpy,
    'Homebrew',
    'brew install scrcpy',
    'brew uninstall scrcpy',
  ),
  PackageCommand(
    HostOs.macos,
    InstallTool.scrcpy,
    'MacPorts',
    'sudo port install scrcpy',
    'sudo port uninstall scrcpy',
  ),
  PackageCommand(
    HostOs.macos,
    InstallTool.adb,
    'Homebrew',
    'brew install --cask android-platform-tools',
    'brew uninstall --cask android-platform-tools',
  ),
  PackageCommand(
    HostOs.linux,
    InstallTool.scrcpy,
    'Arch',
    'sudo pacman -S scrcpy',
    'sudo pacman -R scrcpy',
  ),
  PackageCommand(
    HostOs.linux,
    InstallTool.scrcpy,
    'Fedora',
    'sudo dnf copr enable zeno/scrcpy && sudo dnf install scrcpy',
    'sudo dnf remove scrcpy',
  ),
  PackageCommand(
    HostOs.linux,
    InstallTool.scrcpy,
    'Gentoo',
    'sudo emerge scrcpy',
    'sudo emerge --unmerge scrcpy',
  ),
  PackageCommand(
    HostOs.linux,
    InstallTool.adb,
    'Debian/Ubuntu',
    'sudo apt install adb',
    'sudo apt remove adb',
  ),
];

List<PackageCommand> packageCommandsFor(HostOs os, InstallTool tool) => [
  for (final c in packageCommands)
    if (c.os == os && c.tool == tool) c,
];
