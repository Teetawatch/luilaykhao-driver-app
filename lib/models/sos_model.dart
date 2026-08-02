/// สัญญาณ SOS ที่ผู้โดยสารในรอบกดขอความช่วยเหลือ
///
/// คนขับคือคนที่อยู่ใกล้ที่สุดและมีรถ แต่เดิมไม่เคยได้รับสัญญาณนี้เลย เพราะฝั่ง
/// เซิร์ฟเวอร์เลือกผู้รับจากตารางสตาฟ ส่วนคนขับผูกกับรอบผ่านรถ (driver_user_id)
class SosAlert {
  final int id;
  final int scheduleId;
  final String userName;
  final String? message;
  final String? photoUrl;
  final String? contactPhone;
  final double? latitude;
  final double? longitude;

  const SosAlert({
    required this.id,
    required this.scheduleId,
    required this.userName,
    this.message,
    this.photoUrl,
    this.contactPhone,
    this.latitude,
    this.longitude,
  });

  bool get hasLocation => latitude != null && longitude != null;

  /// สร้างจาก data payload ของ FCM ซึ่งทุกค่าเป็น string
  factory SosAlert.fromNotificationData(Map<String, dynamic> data) {
    return SosAlert(
      id: int.tryParse(data['sos_id']?.toString() ?? '') ?? 0,
      scheduleId: int.tryParse(data['schedule_id']?.toString() ?? '') ?? 0,
      userName: data['sos_user_name']?.toString() ?? '',
      message: _nullableString(data['sos_message']),
      photoUrl: _nullableString(data['photo_url']),
      contactPhone: _nullableString(data['contact_phone']),
      latitude: double.tryParse(data['latitude']?.toString() ?? ''),
      longitude: double.tryParse(data['longitude']?.toString() ?? ''),
    );
  }

  static String? _nullableString(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
