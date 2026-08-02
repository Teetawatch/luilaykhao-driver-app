import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/sos_model.dart';
import '../services/sos_alarm_service.dart';
import '../theme/app_theme.dart';

/// หน้าเต็มจอเมื่อมีผู้โดยสารในรอบกด SOS
///
/// คนขับมักกำลังขับอยู่ ทุกอย่างในหน้านี้จึงเป็นปุ่มใหญ่ที่กดครั้งเดียวจบ:
/// โทรหาคนที่กด และเปิดเส้นทางไปหาเขา
class SosAlertScreen extends StatefulWidget {
  final SosAlert alert;

  const SosAlertScreen({super.key, required this.alert});

  @override
  State<SosAlertScreen> createState() => _SosAlertScreenState();
}

class _SosAlertScreenState extends State<SosAlertScreen> {
  static const _sosRed = Color(0xFFE11D48);

  @override
  void dispose() {
    // ปิดหน้านี้ = รับทราบแล้ว ไซเรนจึงหยุดตรงนี้
    SosAlarmService.instance.stop();
    super.dispose();
  }

  Future<void> _call() async {
    final phone = widget.alert.contactPhone;
    if (phone == null || phone.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      _snack('ไม่สามารถโทรออกได้');
    }
  }

  /// เปิดแบบนำทาง (ไม่ใช่แค่ปักหมุด) เพราะคนขับต้องขับไปหา ไม่ใช่แค่ดูว่าอยู่ไหน
  Future<void> _navigate() async {
    final alert = widget.alert;
    if (!alert.hasLocation) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&destination=${alert.latitude},${alert.longitude}&travelmode=driving',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      _snack('ไม่สามารถเปิดแผนที่ได้');
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final hasPhone = (alert.contactPhone ?? '').isNotEmpty;
    final name = alert.userName.isEmpty ? 'ผู้โดยสาร' : alert.userName;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        backgroundColor: _sosRed,
        foregroundColor: Colors.white,
        title: Text(
          'สัญญาณ SOS',
          style: GoogleFonts.anuphan(
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: _sosRed.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.sos_rounded, color: _sosRed, size: 44),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '$name ขอความช่วยเหลือ',
            textAlign: TextAlign.center,
            style: GoogleFonts.anuphan(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppTheme.textMain,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'ผู้โดยสารในรอบที่คุณขับกดขอความช่วยเหลือ',
            textAlign: TextAlign.center,
            style: GoogleFonts.anuphan(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          if (alert.message != null)
            _InfoCard(
              icon: Icons.chat_bubble_outline_rounded,
              label: 'ข้อความ',
              child: Text(
                alert.message!,
                style: GoogleFonts.anuphan(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMain,
                ),
              ),
            ),

          if (hasPhone)
            _InfoCard(
              icon: Icons.phone_rounded,
              label: 'เบอร์ติดต่อ',
              child: Text(
                alert.contactPhone!,
                style: GoogleFonts.anuphan(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textMain,
                ),
              ),
            ),

          if (alert.hasLocation)
            _InfoCard(
              icon: Icons.location_on_outlined,
              label: 'ตำแหน่งที่กด',
              child: Text(
                '${alert.latitude!.toStringAsFixed(5)}, '
                '${alert.longitude!.toStringAsFixed(5)}',
                style: GoogleFonts.anuphan(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMain,
                ),
              ),
            ),

          if ((alert.photoUrl ?? '').isNotEmpty)
            _InfoCard(
              icon: Icons.photo_outlined,
              label: 'รูปสถานที่',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                child: Image.network(
                  alert.photoUrl!,
                  width: double.infinity,
                  height: 190,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => SizedBox(
                    height: 190,
                    child: Center(
                      child: Text(
                        'โหลดรูปไม่สำเร็จ',
                        style: GoogleFonts.anuphan(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 12),

          if (hasPhone)
            _ActionButton(
              icon: Icons.call_rounded,
              label: 'โทรหา $name',
              color: _sosRed,
              onPressed: _call,
            ),
          if (hasPhone && alert.hasLocation) const SizedBox(height: 12),
          if (alert.hasLocation)
            _ActionButton(
              icon: Icons.navigation_rounded,
              label: 'นำทางไปหา',
              color: AppTheme.accentColor,
              filled: false,
              onPressed: _navigate,
            ),

          const SizedBox(height: 20),
          Text(
            'ปิดหน้านี้เมื่อรับทราบแล้ว เสียงเตือนจะหยุด\n'
            'การปิดเคสให้ทีมงานหรือผู้โดยสารเป็นผู้กดในแอปลูกค้า',
            textAlign: TextAlign.center,
            style: GoogleFonts.anuphan(
              fontSize: 12,
              height: 1.6,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget child;

  const _InfoCard({
    required this.icon,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppTheme.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.anuphan(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool filled;
  final VoidCallback? onPressed;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.filled = true,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = GoogleFonts.anuphan(
      fontSize: 16,
      fontWeight: FontWeight.w800,
    );

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: filled
          ? FilledButton.icon(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                ),
              ),
              icon: Icon(icon),
              label: Text(label, style: textStyle),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                ),
              ),
              icon: Icon(icon),
              label: Text(label, style: textStyle),
            ),
    );
  }
}
