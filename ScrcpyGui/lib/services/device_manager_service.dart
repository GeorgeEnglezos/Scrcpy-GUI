/// Device Manager Service
///
/// Manages Android device detection, connection monitoring, and device information caching.
/// Provides automatic polling for device changes and maintains a global device registry.
///
/// Key Responsibilities:
/// - Auto-detect connected devices via ADB (polls every 2 seconds)
/// - Load and cache device-specific data (packages, codecs)
/// - Track selected device for UI binding
/// - Broadcast device connection/disconnection events
/// - Manage both USB and wireless device connections
library;

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/phone_info_model.dart';
import '../services/app_icon_cache.dart';
import '../services/log_service.dart';
import '../services/settings_service.dart';
import 'adb_service.dart';

/// Manages Android device connections and information. Starts automatic
/// polling in [initialize] and keeps a registry of device info in
/// [devicesInfo]; notifies the UI on connect/disconnect/select.
class DeviceManagerService extends ChangeNotifier {
  /// Global device information registry
  ///
  /// Maps device ID to cached device information including:
  /// - Installed packages (user apps)
  /// - Available video codecs/encoders
  /// - Available audio codecs/encoders
  ///
  /// Static to allow access without service instance reference.
  static final Map<String, PhoneInfoModel> devicesInfo = {};

  /// Lists devices and fetches one device's packages and codecs. Injectable
  /// so tests run without adb.
  DeviceManagerService({
    Future<List<AdbDevice>> Function()? listDevices,
    Future<PhoneInfoModel> Function(String deviceId)? fetchDeviceInfo,
  })  : _listDevices = listDevices ?? AdbService.adbDevices,
        _fetchDeviceInfo = fetchDeviceInfo ?? _fetchFromAdb;

  final Future<List<AdbDevice>> Function() _listDevices;
  final Future<PhoneInfoModel> Function(String deviceId) _fetchDeviceInfo;

  /// Polling timer for device detection (runs every 2 seconds)
  Timer? _pollingTimer;

  /// Guards against overlapping polls: loading a device takes longer than
  /// the 2 second interval.
  bool _checking = false;

  /// Every device adb lists, unusable (unauthorized, offline) ones included.
  List<AdbDevice> _devices = [];
  List<AdbDevice> get devices => List.unmodifiable(_devices);

  /// False until the first `adb devices` call has answered.
  bool _devicesLoaded = false;
  bool get devicesLoaded => _devicesLoaded;

  /// Internal selected device ID (null if none selected)
  String? _selectedDevice;

  /// Fires when the selected device changes, and again when the selected
  /// device's packages and codecs have been (re)loaded, so panels re-read
  /// [devicesInfo] after an unauthorized phone is accepted.
  ValueNotifier<String?> get selectedDeviceNotifier => _selectedNotifier;
  final _selectedNotifier = _SelectedDeviceNotifier();

  /// Increments whenever a device's package list is refetched. Listeners
  /// (e.g. the App Drawer) can subscribe to know when the cached
  /// [devicesInfo] entry for the selected device has new packages.
  final ValueNotifier<int> packagesReloadedTick = ValueNotifier(0);

  /// Gets the currently selected device ID
  String? get selectedDevice => _selectedDevice;

  /// Sets the currently selected device and broadcasts the change
  ///
  /// Updates both the internal state and the [selectedDeviceNotifier].
  /// Triggers [notifyListeners] to update Provider consumers.
  set selectedDevice(String? value) {
    if (_selectedDevice != value) {
      _selectedDevice = value;
      selectedDeviceNotifier.value = value; // Broadcast the change
      LogService.info('DeviceManagerService/selectedDevice', 'Selected: ${LogService.sanitizeDevice(value)}');
      notifyListeners();
    }
  }

  /// Why the device [serial] cannot be used yet (unauthorized, offline), or
  /// null when it is ready or unknown.
  String? blockedReason(String? serial) {
    for (final device in _devices) {
      if (device.serial == serial) return device.blockedReason;
    }
    return null;
  }

  /// Why [command] cannot run on [serial] now, or null when it can. With no
  /// device listed scrcpy prints "Could not find any ADB device" and never
  /// exits, unless the command picks its own device. Says nothing while the
  /// first device check is still running.
  String? runBlockedReason(String? serial, String command) {
    if (_devicesLoaded &&
        _devices.isEmpty &&
        !AdbService.hasDeviceSelector(command)) {
      return 'No device connected';
    }
    return blockedReason(serial);
  }

  /// Starts device detection: checks once right away, then every 2 seconds.
  ///
  /// Call once during app startup without awaiting it; the window must not
  /// wait for adb. Listeners are notified as devices and their data arrive.
  Future<void> initialize() async {
    await refreshDevices();

    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      await refreshDevices();
    });
  }

  /// Picks up connected, removed and changed (e.g. unauthorized to ready)
  /// devices. Data is loaded only for ready devices; an unusable device stays
  /// listed but has no [devicesInfo] entry.
  @visibleForTesting
  Future<void> refreshDevices() async {
    if (_checking) return;
    _checking = true;
    try {
      final devices = await _listDevices();
      final previous = {for (final d in _devices) d.serial: d};
      final unchanged = _devicesLoaded &&
          devices.length == previous.length &&
          devices.every((d) =>
              previous[d.serial]?.state == d.state &&
              previous[d.serial]?.model == d.model);
      if (unchanged) return;

      final serials = devices.map((d) => d.serial).toSet();
      for (final serial in previous.keys.where((s) => !serials.contains(s))) {
        LogService.info('DeviceManagerService/refresh', 'Device disconnected: ${LogService.sanitizeDevice(serial)}');
        devicesInfo.remove(serial);
      }

      _devices = devices;
      _devicesLoaded = true;
      notifyListeners();

      for (final device in devices) {
        final wasReady = previous[device.serial]?.isReady ?? false;
        if (!device.isReady) {
          devicesInfo.remove(device.serial);
        } else if (!wasReady) {
          LogService.info('DeviceManagerService/refresh', 'Device connected: ${LogService.sanitizeDevice(device.serial)}');
          await _loadDeviceData(device.serial);
        }
      }

      // Selected after the data loads, so panels find it on the first event.
      if (!serials.contains(selectedDevice)) {
        final ready = devices.where((d) => d.isReady);
        selectedDevice = ready.isNotEmpty
            ? ready.first.serial
            : (devices.isNotEmpty ? devices.first.serial : null);
      }
    } finally {
      _checking = false;
    }
  }

  /// Fetches packages and codecs for [deviceId] and caches them. A phone
  /// that does not answer within 30 seconds is logged and keeps whatever it
  /// had (nothing on a first load), so one hanging `adb shell` cannot stop
  /// device detection.
  Future<void> _loadDeviceData(String deviceId) async {
    try {
      devicesInfo[deviceId] = await _fetchDeviceInfo(deviceId)
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      LogService.error(
        'DeviceManagerService/loadDeviceData',
        'Could not load data for ${LogService.sanitizeDevice(deviceId)}: $e',
      );
      return;
    }
    packagesReloadedTick.value++;
    if (deviceId == selectedDevice) _selectedNotifier.refresh();
    notifyListeners();
  }

  /// Queries the phone again for [deviceId]'s packages and codecs, bypassing
  /// the cache. Does nothing for a device that is not ready.
  Future<void> reloadDevice(String deviceId) async {
    if (blockedReason(deviceId) != null) return;
    await _loadDeviceData(deviceId);
  }

  /// Retrieves user-installed packages, their known labels and the video and
  /// audio encoders of [deviceId].
  static Future<PhoneInfoModel> _fetchFromAdb(String deviceId) async {
    final includeSystemApps =
        SettingsService.currentAppDrawerSettings?.includeSystemApps ?? false;
    final packages = await AdbService.listPackages(
      deviceId: deviceId,
      includeSystemApps: includeSystemApps,
    );

    // Fetch the cache so we can immediately hydrate labels that are already known.
    final cachedLabels = await AppIconCache.loadCachedLabels();

    // We construct the labels Map but we do NOT fetch anything via the network
    // or cache files here. It just initializes with known labels or empty mappings
    // to allow the UI to quickly display package paths while it asks AppIconService to resolve the real labels.
    final Map<String, String> packageLabels = {
      for (var pkg in packages)
        pkg: (cachedLabels[pkg]?.isNotEmpty == true) ? cachedLabels[pkg]! : pkg,
    };

    final rawEncoders = await AdbService.loadScrcpyEncoders(deviceId: deviceId);

    return PhoneInfoModel(
      deviceId: deviceId,
      packages: packages,
      packageLabels: packageLabels,
      audioCodecs: AdbService.parseAudioEncoders(rawEncoders),
      videoCodecs: AdbService.parseVideoEncoders(rawEncoders),
    );
  }

  /// Refetch package + codec data for every currently connected device.
  ///
  /// Use after changing a setting that affects which packages are returned
  /// (e.g. `includeSystemApps`). Reloading every device, not just the
  /// selected one, keeps the per-device cache in [devicesInfo] consistent
  /// so switching to another device doesn't surface a stale package list.
  Future<void> reloadAllDevices() async {
    for (final device in _devices.where((d) => d.isReady)) {
      await _loadDeviceData(device.serial);
    }
  }

  /// Get cached device information
  ///
  /// [deviceId] The device ID to retrieve info for
  ///
  /// Returns the cached [PhoneInfoModel] or null if device not found or not loaded
  ///
  /// Example:
  /// ```dart
  /// final info = deviceManager.getDeviceInfo('abc123');
  /// if (info != null) {
  ///   print('Packages: ${info.packages.length}');
  /// }
  /// ```
  PhoneInfoModel? getDeviceInfo(String deviceId) => devicesInfo[deviceId];

  /// Dispose resources when service is destroyed
  ///
  /// Cancels the polling timer and disposes the value notifier.
  /// Called automatically by Provider when the app is closed.
  @override
  void dispose() {
    _pollingTimer?.cancel();
    selectedDeviceNotifier.dispose();
    packagesReloadedTick.dispose();
    super.dispose();
  }
}

/// A [ValueNotifier] that can also re-notify without a value change.
class _SelectedDeviceNotifier extends ValueNotifier<String?> {
  _SelectedDeviceNotifier() : super(null);

  void refresh() => notifyListeners();
}
