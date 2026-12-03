import 'package:flutter/material.dart';

/// Badge berwarna untuk menampilkan status sesi atau status kehadiran secara jelas.
class AttendanceStatusBadge extends StatelessWidget {
  final String status;

  const AttendanceStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final config = _getStatusConfig(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: config.textColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        config.label,
        style: TextStyle(
          color: config.textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  _StatusConfig _getStatusConfig(String value) {
    switch (value.toLowerCase()) {
      case 'published':
        return _StatusConfig(
          label: 'Aktif',
          textColor: Colors.blue.shade800,
          backgroundColor: Colors.blue.shade50,
        );
      case 'draft':
        return _StatusConfig(
          label: 'Draft',
          textColor: Colors.grey.shade700,
          backgroundColor: Colors.grey.shade100,
        );
      case 'completed':
        return _StatusConfig(
          label: 'Selesai',
          textColor: Colors.green.shade800,
          backgroundColor: Colors.green.shade50,
        );
      case 'cancelled':
        return _StatusConfig(
          label: 'Dibatalkan',
          textColor: Colors.red.shade800,
          backgroundColor: Colors.red.shade50,
        );
      case 'on_time':
        return _StatusConfig(
          label: 'Tepat Waktu',
          textColor: Colors.green.shade800,
          backgroundColor: Colors.green.shade50,
        );
      case 'late':
        return _StatusConfig(
          label: 'Terlambat',
          textColor: Colors.orange.shade900,
          backgroundColor: Colors.orange.shade50,
        );
      case 'not_yet':
        return _StatusConfig(
          label: 'Belum Check-out',
          textColor: Colors.red.shade800,
          backgroundColor: Colors.red.shade50,
        );
      default:
        return _StatusConfig(
          label: value,
          textColor: Colors.blueGrey.shade700,
          backgroundColor: Colors.blueGrey.shade50,
        );
    }
  }
}

class _StatusConfig {
  final String label;
  final Color textColor;
  final Color backgroundColor;

  _StatusConfig({
    required this.label,
    required this.textColor,
    required this.backgroundColor,
  });
}
