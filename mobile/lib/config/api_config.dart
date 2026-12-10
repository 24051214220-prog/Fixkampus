import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ServerPreset {
  final String id;
  final String label;
  final String subtitle;
  final String defaultUrl;
  final String? tag;
  final bool isEditable;
  final bool isCustom;

  const ServerPreset({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.defaultUrl,
    this.tag,
    this.isEditable = true,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'subtitle': subtitle,
        'defaultUrl': defaultUrl,
      };

  factory ServerPreset.fromJson(Map<String, dynamic> json) => ServerPreset(
        id: (json['id'] ?? '').toString(),
        label: (json['label'] ?? 'Custom Server').toString(),
        subtitle: (json['subtitle'] ?? 'Server tambahan').toString(),
        defaultUrl: (json['defaultUrl'] ?? '').toString(),
        isCustom: true,
      );
}

class _PresetOverride {
  final String? label;
  final String? subtitle;
  final String? url;

  const _PresetOverride({this.label, this.subtitle, this.url});

  Map<String, dynamic> toJson() => {
        if (label != null) 'label': label,
        if (subtitle != null) 'subtitle': subtitle,
        if (url != null) 'url': url,
      };

  factory _PresetOverride.fromJson(Map<String, dynamic> json) => _PresetOverride(
        label: json['label']?.toString(),
        subtitle: json['subtitle']?.toString(),
        url: json['url']?.toString(),
      );
}

class ApiConfig {
  static const String _prefKey = 'fixkampus_api_base_url';
  static const String _presetPrefix = 'fixkampus_preset_url_';
  static const String _presetMetaPrefix = 'fixkampus_preset_meta_';
  static const String _customListKey = 'fixkampus_custom_servers';

  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://129.226.82.190/api',
  );

  static String _baseUrl = defaultBaseUrl;
  static final Map<String, _PresetOverride> _presetOverrides = {};
  static List<ServerPreset> _customServers = [];

  static String get baseUrl => _baseUrl;

  static const List<ServerPreset> builtInPresets = [
    ServerPreset(
      id: 'tencent_vps',
      label: 'Tencent Cloud VPS',
      subtitle: 'SINGAPORE - 2',
      defaultUrl: 'http://129.226.82.190/api',
      tag: 'Default',
      isEditable: false,
    ),
    ServerPreset(
      id: 'odc_vps',
      label: 'ODC Cloud VPS',
      subtitle: 'JAKARTA - 1',
      defaultUrl: 'http://192.168.1.111:8090/api',
      tag: 'Backup',
      isEditable: false,
    ),
    ServerPreset(
      id: 'usb_debug',
      label: 'USB Debugging',
      subtitle: 'Kabel USB + adb reverse tcp:8000 tcp:8000',
      defaultUrl: 'http://127.0.0.1:8000/api',
    ),
    ServerPreset(
      id: 'wifi_lan',
      label: 'Wi-Fi',
      subtitle: 'Satu jaringan Wi-Fi dengan PC backend',
      defaultUrl: 'http://192.168.1.10:8000/api',
    ),
  ];

  static List<ServerPreset> get allServers => [...builtInPresets, ..._customServers];

  static String get activeLabel => labelForUrl(_baseUrl);

  static String labelForUrl(String rawUrl) {
    final current = normalizeUrl(rawUrl);
    for (final p in allServers) {
      if (presetUrl(p) == current) return presetLabel(p);
    }
    return 'Server API';
  }

  static String presetLabel(ServerPreset preset) {
    if (preset.isCustom || !preset.isEditable) return preset.label;
    final override = _presetOverrides[preset.id]?.label;
    return (override != null && override.isNotEmpty) ? override : preset.label;
  }

  static String presetSubtitle(ServerPreset preset) {
    if (preset.isCustom || !preset.isEditable) return preset.subtitle;
    final override = _presetOverrides[preset.id]?.subtitle;
    return (override != null && override.isNotEmpty) ? override : preset.subtitle;
  }

  static String presetUrl(ServerPreset preset) {
    if (preset.isCustom || !preset.isEditable) return preset.defaultUrl;
    final override = _presetOverrides[preset.id]?.url;
    return (override != null && override.isNotEmpty) ? override : preset.defaultUrl;
  }

  static Future<void> saveBuiltInPreset(
    String id, {
    required String label,
    required String subtitle,
    required String rawUrl,
  }) async {
    final normalized = normalizeUrl(rawUrl);
    final override = _PresetOverride(
      label: label.trim(),
      subtitle: subtitle.trim(),
      url: normalized,
    );
    _presetOverrides[id] = override;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_presetMetaPrefix$id', jsonEncode(override.toJson()));
  }

  static Future<void> addCustomServer(
    String label,
    String subtitle,
    String rawUrl,
  ) async {
    final normalized = normalizeUrl(rawUrl);
    final sub = subtitle.trim().isEmpty ? 'Server tambahan' : subtitle.trim();
    final item = ServerPreset(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      label: label.trim(),
      subtitle: sub,
      defaultUrl: normalized,
      isCustom: true,
    );
    _customServers = [..._customServers, item];
    await _persistCustomServers();
  }

  static Future<void> updateCustomServer(
    String id,
    String label,
    String subtitle,
    String rawUrl,
  ) async {
    final normalized = normalizeUrl(rawUrl);
    final sub = subtitle.trim().isEmpty ? 'Server tambahan' : subtitle.trim();
    _customServers = _customServers.map((s) {
      if (s.id != id) return s;
      return ServerPreset(
        id: s.id,
        label: label.trim(),
        subtitle: sub,
        defaultUrl: normalized,
        isCustom: true,
      );
    }).toList();
    await _persistCustomServers();
  }

  static Future<void> deleteCustomServer(String id) async {
    _customServers = _customServers.where((s) => s.id != id).toList();
    await _persistCustomServers();
  }

  static Future<void> _persistCustomServers() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customListKey,
      jsonEncode(_customServers.map((e) => e.toJson()).toList()),
    );
  }

  static String normalizeUrl(String raw) {
    var trimmed = raw.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (!trimmed.endsWith('/api')) {
      trimmed = '$trimmed/api';
    }
    return trimmed;
  }

  static Future<void> loadSavedBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    for (final p in builtInPresets) {
      if (!p.isEditable) continue;
      final metaRaw = prefs.getString('$_presetMetaPrefix${p.id}');
      if (metaRaw != null && metaRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(metaRaw);
          if (decoded is Map<String, dynamic>) {
            final ov = _PresetOverride.fromJson(decoded);
            _presetOverrides[p.id] = _PresetOverride(
              label: ov.label,
              subtitle: ov.subtitle,
              url: ov.url != null && ov.url!.isNotEmpty ? normalizeUrl(ov.url!) : null,
            );
            continue;
          }
        } catch (_) {}
      }

      final legacyUrl = prefs.getString('$_presetPrefix${p.id}');
      if (legacyUrl != null && legacyUrl.trim().isNotEmpty) {
        _presetOverrides[p.id] = _PresetOverride(url: normalizeUrl(legacyUrl));
      }
    }

    final customRaw = prefs.getString(_customListKey);
    if (customRaw != null && customRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(customRaw) as List;
        _customServers = decoded
            .whereType<Map<String, dynamic>>()
            .map(ServerPreset.fromJson)
            .toList();
      } catch (_) {
        _customServers = [];
      }
    }

    final saved = prefs.getString(_prefKey);
    if (saved != null && saved.trim().isNotEmpty) {
      _baseUrl = normalizeUrl(saved);
    }
  }

  static Future<void> setBaseUrl(String rawUrl) async {
    final normalized = normalizeUrl(rawUrl);
    _baseUrl = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, normalized);
  }

  static Future<void> resetToDefault() async {
    _baseUrl = defaultBaseUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }

  static String get origin {
    return _baseUrl.endsWith('/api')
        ? _baseUrl.substring(0, _baseUrl.length - 4)
        : _baseUrl;
  }

  static String? storageUrl(String? photoPath) {
    if (photoPath == null || photoPath.isEmpty) return null;
    if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) {
      return photoPath;
    }
    return '$origin/storage/$photoPath';
  }
}
