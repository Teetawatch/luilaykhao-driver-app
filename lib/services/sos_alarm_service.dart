import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:vibration/vibration.dart';

import 'push_notification_service.dart';

/// ไซเรน SOS สำหรับแอปคนขับ
///
/// คนขับมักวางมือถือไว้บนแท่นและกำลังขับอยู่ การแจ้งเตือนธรรมดาจึงไม่พอ ต้องเป็น
/// เสียงบนสตรีม alarm ที่ดังแม้ปิดเสียงเครื่อง เหมือนฝั่งแอปลูกค้า
class SosAlarmService {
  SosAlarmService._();
  static final instance = SosAlarmService._();

  static const _channelId = 'driver_sos_emergency';
  static const _channelName = 'SOS ฉุกเฉิน';

  static const _vibrationPattern = [0, 500, 200, 500, 200, 500, 200, 500];

  /// ต้องสร้างช่องนี้ไว้ตั้งแต่แอปเริ่ม เพราะแจ้งเตือนตอนแอปถูกปิดจะเลือกช่อง
  /// เงียบถ้าช่องยังไม่มีอยู่
  static const sosChannel = AndroidNotificationChannel(
    _channelId,
    _channelName,
    description: 'สัญญาณ SOS ฉุกเฉินจากผู้โดยสารในรอบที่ขับ',
    importance: Importance.max,
    sound: RawResourceAndroidNotificationSound('sos_siren'),
    audioAttributesUsage: AudioAttributesUsage.alarm,
    enableVibration: true,
    playSound: true,
  );

  /// เล่นผ่านสตรีม alarm เพื่อให้ดังแม้เครื่องปิดเสียง และใช้ gain (ไม่ใช่
  /// gainTransient) เพื่อไม่ให้ Android ยึด audio focus คืนกลางไซเรน
  static final _alarmAudioContext = AudioContext(
    android: const AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: true,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.alarm,
      audioFocus: AndroidAudioFocus.gain,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.playback),
  );

  /// นานที่สุดที่ไซเรนจะดังเองโดยไม่มีใครแตะ — แบตของคนขับคือแบตที่ทั้งรอบใช้
  static const _maxDuration = Duration(minutes: 3);

  static const notificationId = 8811;

  final _localNotifications = FlutterLocalNotificationsPlugin();
  final _player = AudioPlayer(playerId: 'driver_sos_siren');
  bool _initialized = false;
  bool _playing = false;
  Timer? _repeatTimer;
  Timer? _autoStopTimer;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;

    // ไม่เรียก initialize() ของปลั๊กอินเอง — ปลั๊กอินเป็น singleton และ
    // initialize() เขียนทับ callback ตอนแตะแจ้งเตือนทิ้ง ปล่อยให้
    // PushNotificationService เป็นเจ้าของคนเดียว
    await PushNotificationService.instance.ensureLocalNotificationsReady();

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(sosChannel);

    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.setAudioContext(_alarmAudioContext);

    _initialized = true;
  }

  Future<void> start({
    required String senderName,
    Map<String, dynamic>? data,
  }) async {
    await _ensureInitialized();

    HapticFeedback.heavyImpact();

    if (!_playing) {
      _playing = true;
      try {
        await _player.stop();
        await _player.setAudioContext(_alarmAudioContext);
        await _player.play(AssetSource('audio/sos_siren.wav'), volume: 1.0);
      } catch (e) {
        debugPrint('[SosAlarm] audio play failed: $e');
        _playing = false;
      }
    }

    // เสียง/สั่นถูกปิดในแจ้งเตือนนี้ (silent: true) เพราะไซเรนที่วนอยู่และ timer
    // สั่นด้านล่างทำหน้าที่นั้นแล้ว ตัวแจ้งเตือนมีไว้ปลุกจอและให้แตะเข้าหน้าเคส
    await _localNotifications.show(
      id: notificationId,
      title: '🆘 SOS — $senderName ขอความช่วยเหลือ',
      body: 'แตะเพื่อดูตำแหน่งและติดต่อ',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.alarm,
          ongoing: true,
          silent: true,
        ),
        iOS: DarwinNotificationDetails(
          presentSound: false,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      ),
      payload: jsonEncode({...?data, 'type': 'sos_alert'}),
    );

    _triggerVibration();

    _repeatTimer?.cancel();
    _repeatTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _triggerVibration();
      HapticFeedback.heavyImpact();
    });

    _autoStopTimer?.cancel();
    _autoStopTimer = Timer(_maxDuration, stop);
  }

  Future<void> stop() async {
    _repeatTimer?.cancel();
    _repeatTimer = null;
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    Vibration.cancel();
    _playing = false;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _localNotifications.cancel(id: notificationId);
    } catch (_) {}
  }

  void _triggerVibration() {
    Vibration.vibrate(
      pattern: _vibrationPattern,
      intensities: [0, 255, 0, 255, 0, 255, 0, 255],
    );
  }
}
