import 'package:flutter/material.dart';

import '../models/sos_model.dart';
import '../screens/sos_alert_screen.dart';
import 'sos_alarm_service.dart';

/// Root navigator, so a tapped notification can open a screen from anywhere.
final driverNavigatorKey = GlobalKey<NavigatorState>();

/// พาแจ้งเตือนที่ถูกแตะไปยังหน้าที่ถูกต้อง
///
/// ก่อนหน้านี้แอปคนขับเก็บ tap ไว้ใน _pendingTap แต่ไม่มีใครลงทะเบียนตัวรับ
/// แจ้งเตือนที่แตะจึงไม่เคยพาไปไหนเลย
class NotificationRouter {
  NotificationRouter._();

  /// เคสที่กำลังเปิดอยู่ — สัญญาณเดียวกันมาได้สองทาง (push กับตอนแตะ) กันไม่ให้
  /// ซ้อนหน้าเดิมสองใบ
  static int? _openSosId;

  static void handle(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';

    switch (type) {
      case 'sos_alert':
        _openSos(data);
      case 'sos_resolved':
        SosAlarmService.instance.stop();
      default:
        // ประเภทอื่น (เช่น มอบหมายรถ) แค่เปิดแอปมาที่หน้าแรกก็พอ
        break;
    }
  }

  static void _openSos(Map<String, dynamic> data) {
    final alert = SosAlert.fromNotificationData(data);
    if (_openSosId != null && _openSosId == alert.id && alert.id != 0) return;

    _withNav((nav) {
      _openSosId = alert.id;
      nav
          .push(
            MaterialPageRoute<void>(
              builder: (_) => SosAlertScreen(alert: alert),
            ),
          )
          .then((_) => _openSosId = null);
    });
  }

  /// รอจนกว่า navigator จะพร้อม — ตอนเปิดแอปจากสถานะถูกปิด tap จะถูกเล่นซ้ำ
  /// ก่อน widget tree แรกจะขึ้น
  static void _withNav(void Function(NavigatorState nav) action,
      {int attempt = 0}) {
    final nav = driverNavigatorKey.currentState;
    if (nav != null) {
      action(nav);
      return;
    }
    if (attempt >= 20) return; // เลิกพยายามหลัง ~5 วินาที
    Future.delayed(
      const Duration(milliseconds: 250),
      () => _withNav(action, attempt: attempt + 1),
    );
  }
}
