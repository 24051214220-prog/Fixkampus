import 'package:fixkampus/config/api_config.dart';
import 'package:fixkampus/core/app_theme.dart';
import 'package:fixkampus/models/report.dart';
import 'package:fixkampus/providers/settings_provider.dart';
import 'package:fixkampus/widgets/priority_badge.dart';
import 'package:fixkampus/widgets/sla_countdown_banner.dart';
import 'package:fixkampus/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('ApiConfig resolves origin and storageUrl correctly', () {
    expect(ApiConfig.origin, 'http://129.226.82.190');
    expect(
      ApiConfig.storageUrl('reports/test.jpg'),
      'http://129.226.82.190/storage/reports/test.jpg',
    );
    expect(ApiConfig.storageUrl(null), isNull);
  });

  testWidgets('StatusBadge, PriorityBadge, and SlaCountdownBanner render cleanly',
      (tester) async {
    const report = Report(
      id: 1,
      userId: 1,
      facilityId: 1,
      description: 'Layar TV berkedip',
      priority: 'high',
      status: 'done',
      slaBreached: false,
      slaRemainingSeconds: 0,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              StatusBadge(status: 'in_progress'),
              PriorityBadge(priority: 'high'),
              SlaCountdownBanner(report: report),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Dikerjakan'), findsOneWidget);
    expect(find.text('High • SLA 24j'), findsOneWidget);
    expect(find.text('SLA Terpenuhi (Selesai tepat waktu)'), findsOneWidget);
  });

  test('ODC Cloud VPS preset and SettingsProvider defaults work cleanly', () async {
    SharedPreferences.setMockInitialValues({});
    final odc = ApiConfig.builtInPresets.where((p) => p.id == 'odc_vps').toList();
    expect(odc, hasLength(1));
    expect(odc.first.label, 'ODC Cloud VPS');
    expect(odc.first.defaultUrl, 'http://192.168.1.111:8090/api');

    final settings = SettingsProvider();
    expect(settings.themeMode, ThemeMode.light);
    expect(settings.fontScale, 1.0);
    expect(settings.resolveDark(Brightness.dark), isFalse);
    await settings.setThemeMode(ThemeMode.system);
    expect(settings.resolveDark(Brightness.dark), isTrue);

    AppColors.setDark(false);
    expect(AppColors.primarySoftBg, const Color(0xFFEFF6FF));
    AppColors.setDark(true);
    expect(AppColors.primarySoftBg, const Color(0xFF1E293B));
    AppColors.setDark(false);

    final tencent = ApiConfig.builtInPresets.firstWhere((p) => p.id == 'tencent_vps');
    expect(tencent.tag, 'Default');
    expect(tencent.subtitle, 'SINGAPORE - 2');
    expect(tencent.isEditable, isFalse);

    final odcPreset = ApiConfig.builtInPresets.firstWhere((p) => p.id == 'odc_vps');
    expect(odcPreset.tag, 'Backup');
    expect(odcPreset.subtitle, 'JAKARTA - 1');
    expect(odcPreset.isEditable, isFalse);

    await ApiConfig.saveBuiltInPreset(
      'wifi_lan',
      label: 'Wi-Fi Lab',
      subtitle: 'Jaringan Lab SI',
      rawUrl: 'http://192.168.1.50:8000/api',
    );
    expect(ApiConfig.labelForUrl('http://192.168.1.50:8000/api'), 'Wi-Fi Lab');
    expect(
      ApiConfig.presetSubtitle(
        ApiConfig.builtInPresets.firstWhere((p) => p.id == 'wifi_lan'),
      ),
      'Jaringan Lab SI',
    );
  });
}
