import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/manifest_model.dart' show ManifestException;
import '../models/trip_model.dart';
import '../providers/trip_provider.dart';
import '../theme/app_theme.dart';

/// การ์ดขบวน (ฉบับคนขับ) — ทริปเดียวกันวันเดียวกันที่ออกหลายคัน
///
/// คนขับดูได้อย่างเดียว: ลำดับคัน ทะเบียน สตาฟกับคนขับของทุกคันพร้อมปุ่มโทร
/// และจุดรวมขบวน การจัดลำดับ/แก้จุดรวมทำที่หัวหน้าทริปหรือแอดมิน
class ConvoyScreen extends StatefulWidget {
  final Trip schedule;

  const ConvoyScreen({super.key, required this.schedule});

  @override
  State<ConvoyScreen> createState() => _ConvoyScreenState();
}

class _ConvoyScreenState extends State<ConvoyScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<TripProvider>().fetchConvoy(
        widget.schedule.id,
      );
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } on ManifestException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('การ์ดขบวน'),
        actions: [
          IconButton(
            tooltip: 'โหลดใหม่',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(onRefresh: _load, child: _body()),
    );
  }

  Widget _body() {
    if (_loading && _data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(_error!, textAlign: TextAlign.center, style: _text(15)),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton(onPressed: _load, child: const Text('ลองใหม่')),
          ),
        ],
      );
    }

    final data = _data ?? const <String, dynamic>{};
    final vans = _list(data['vans']);
    final stops = _list(data['stops']);
    final lead = _map(data['lead']);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _str(data['trip_title'], 'ทริป'),
                style: _text(13, color: AppTheme.textSecondary, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${_str(data['van_count'], '0')} คัน · ${_str(data['passenger_count'], '0')} คน',
                style: _text(22, weight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              _PersonLine(
                label: lead.isEmpty
                    ? 'ยังไม่ได้ตั้งหัวหน้าทริป'
                    : '★ หัวหน้าทริป ${_name(lead)}'
                          '${lead['position'] != null ? ' (คัน ${lead['position']})' : ''}',
                phone: _str(lead['phone']),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('รถในขบวน', style: _text(18, weight: FontWeight.w800)),
        const SizedBox(height: 10),
        for (final van in vans) ...[
          _VanTile(van: van),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 10),
        Text('จุดรวมขบวน', style: _text(18, weight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (stops.isEmpty)
          Text(
            'ยังไม่มีจุดรวมขบวน หัวหน้าทริปหรือแอดมินเป็นคนตั้ง',
            style: _text(14, color: AppTheme.textSecondary),
          )
        else
          Container(
            decoration: AppTheme.cardDecoration(),
            child: Column(
              children: [
                for (var i = 0; i < stops.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppTheme.border),
                  _StopTile(stop: stops[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _VanTile extends StatelessWidget {
  final Map<String, dynamic> van;

  const _VanTile({required this.van});

  @override
  Widget build(BuildContext context) {
    final mine = van['is_mine'] == true;
    final vehicle = _map(van['vehicle']);
    final driver = _map(van['driver']);
    final staff = _list(van['staff']);
    final role = _str(van['role']);
    final departsAt = _str(van['departs_at']);
    final plate = vehicle.isEmpty
        ? 'ยังไม่ได้ใส่รถ'
        : [
            _str(vehicle['license_plate'], _str(vehicle['name'], 'รถ')),
            _str(vehicle['color']),
          ].where((t) => t.isNotEmpty).join(' · ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(selected: mine),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: mine ? AppTheme.accentColor : AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _str(van['position'], '-'),
                  style: _text(16, color: Colors.white, weight: FontWeight.w800),
                ),
              ),
              if (role.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    role == 'lead' ? 'คันนำ' : 'ปิดท้าย',
                    style: _text(11, color: AppTheme.textSecondary, weight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mine ? '$plate · คันของคุณ' : plate,
                  style: _text(16, weight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                for (final person in staff)
                  _PersonLine(
                    label: 'สตาฟ ${_name(person)}${person['is_lead'] == true ? ' ★' : ''}',
                    phone: _str(person['phone']),
                  ),
                if (driver.isNotEmpty)
                  _PersonLine(
                    label: 'คนขับ ${_str(driver['name'], '-')}',
                    phone: _str(driver['phone']),
                  ),
                const SizedBox(height: 4),
                Text(
                  [
                    '${_str(van['passengers'], '0')} คน',
                    if (departsAt.isNotEmpty) 'ออก $departsAt น.',
                  ].join(' · '),
                  style: _text(13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StopTile extends StatelessWidget {
  final Map<String, dynamic> stop;

  const _StopTile({required this.stop});

  @override
  Widget build(BuildContext context) {
    final mapUrl = _str(stop['map_url']);
    final note = _str(stop['note']);

    return ListTile(
      leading: Text(
        _str(stop['time'], '--:--'),
        style: _text(16, weight: FontWeight.w800),
      ),
      title: Text(_str(stop['title']), style: _text(15, weight: FontWeight.w700)),
      subtitle: note.isEmpty ? null : Text(note, style: _text(13, color: AppTheme.textSecondary)),
      trailing: mapUrl.isEmpty
          ? null
          : IconButton(
              tooltip: 'เปิดแผนที่',
              icon: const Icon(Icons.map_outlined, color: AppTheme.accentColor),
              onPressed: () => launchUrl(
                Uri.parse(mapUrl),
                mode: LaunchMode.externalApplication,
              ),
            ),
    );
  }
}

class _PersonLine extends StatelessWidget {
  final String label;
  final String phone;

  const _PersonLine({required this.label, required this.phone});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: _text(15, weight: FontWeight.w600))),
        if (phone.isNotEmpty)
          IconButton(
            tooltip: 'โทร $phone',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.call_rounded, color: AppTheme.successColor),
            onPressed: () => launchUrl(
              Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^0-9+]'), '')),
            ),
          ),
      ],
    );
  }
}

TextStyle _text(double size, {Color? color, FontWeight? weight}) =>
    GoogleFonts.anuphan(
      fontSize: size,
      fontWeight: weight ?? FontWeight.w500,
      color: color ?? AppTheme.textMain,
    );

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _list(dynamic value) =>
    value is List ? value.map(_map).toList() : const [];

String _str(dynamic value, [String fallback = '']) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

String _name(Map<String, dynamic> person) =>
    _str(person['nickname'], _str(person['name'], '-'));
