import 'package:flutter/material.dart';
import '../../models/attendance_session_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/reusable_app_bar.dart';

/// Halaman Form Tambah dan Edit Sesi Presensi untuk Admin (terhubung ke Firestore).
class SessionFormScreen extends StatefulWidget {
  final String adminUid;
  final AttendanceSessionModel? session;

  const SessionFormScreen({
    super.key,
    required this.adminUid,
    this.session,
  });

  bool get isEdit => session != null;

  @override
  State<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends State<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestoreService = FirestoreService();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;

  late DateTime _startAt;
  late DateTime _endAt;
  late DateTime _checkInOpensAt;
  late DateTime _checkInOnTimeUntil;
  late DateTime _checkInClosesAt;
  late DateTime _checkOutOpensAt;
  late DateTime _checkOutDueAt;
  late DateTime _checkOutClosesAt;
  late String _status;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day, 8, 0);

    _titleController = TextEditingController(text: s?.title ?? '');
    _descriptionController = TextEditingController(text: s?.description ?? '');
    _locationController = TextEditingController(text: s?.location ?? '');

    _startAt = s?.startAt ?? base;
    _endAt = s?.endAt ?? base.add(const Duration(hours: 4));
    _checkInOpensAt =
        s?.checkInOpensAt ?? base.subtract(const Duration(hours: 1));
    _checkInOnTimeUntil = s?.checkInOnTimeUntil ?? base;
    _checkInClosesAt = s?.checkInClosesAt ?? base.add(const Duration(hours: 1));
    _checkOutOpensAt =
        s?.checkOutOpensAt ?? base.add(const Duration(hours: 3, minutes: 30));
    _checkOutDueAt = s?.checkOutDueAt ?? base.add(const Duration(hours: 4));
    _checkOutClosesAt =
        s?.checkOutClosesAt ?? base.add(const Duration(hours: 5));
    _status = s?.status ?? 'draft';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(
    DateTime current,
    ValueChanged<DateTime> onSelected,
  ) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (pickedTime == null || !mounted) return;

    onSelected(
      DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      ),
    );
  }

  /// Validasi urutan jadwal agar masuk akal sebelum disimpan ke Firestore.
  String? _validateSchedule() {
    if (!_endAt.isAfter(_startAt)) {
      return 'Waktu selesai harus setelah waktu mulai.';
    }
    if (_checkInOnTimeUntil.isBefore(_checkInOpensAt) ||
        _checkInClosesAt.isBefore(_checkInOnTimeUntil)) {
      return 'Urutan jadwal check-in tidak valid (Dibuka <= Tepat Waktu <= Ditutup).';
    }
    if (_checkOutDueAt.isBefore(_checkOutOpensAt) ||
        _checkOutClosesAt.isBefore(_checkOutDueAt)) {
      return 'Urutan jadwal check-out tidak valid (Dibuka <= Batas <= Ditutup).';
    }
    if (_checkOutOpensAt.isBefore(_checkInOpensAt)) {
      return 'Check-out tidak boleh dibuka sebelum check-in dibuka.';
    }
    return null;
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final scheduleError = _validateSchedule();
    if (scheduleError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(scheduleError),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final model = AttendanceSessionModel(
        id: widget.session?.id ?? '',
        title: _titleController.text,
        description: _descriptionController.text,
        location: _locationController.text,
        startAt: _startAt,
        endAt: _endAt,
        checkInOpensAt: _checkInOpensAt,
        checkInOnTimeUntil: _checkInOnTimeUntil,
        checkInClosesAt: _checkInClosesAt,
        checkOutOpensAt: _checkOutOpensAt,
        checkOutDueAt: _checkOutDueAt,
        checkOutClosesAt: _checkOutClosesAt,
        status: _status,
        createdBy: widget.session?.createdBy ?? widget.adminUid,
      );

      if (widget.isEdit) {
        await _firestoreService.updateSession(model);
      } else {
        await _firestoreService.createSession(model);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEdit
                ? 'Perubahan sesi berhasil disimpan!'
                : 'Sesi baru berhasil dibuat!',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan sesi: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: ReusableAppBar(
        title: widget.isEdit ? 'Edit Sesi' : 'Tambah Sesi',
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CustomTextField(
              controller: _titleController,
              label: 'Nama Sesi',
              hint: 'Contoh: Workshop Flutter',
              prefixIcon: Icons.title,
              validator: (v) => Validators.requiredField(v, 'Nama sesi'),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _descriptionController,
              label: 'Deskripsi',
              hint: 'Penjelasan singkat kegiatan',
              prefixIcon: Icons.description_outlined,
              maxLines: 3,
              validator: (v) => Validators.requiredField(v, 'Deskripsi'),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _locationController,
              label: 'Lokasi',
              hint: 'Contoh: Lab Komputer 1',
              prefixIcon: Icons.location_on_outlined,
              validator: (v) => Validators.requiredField(v, 'Lokasi'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: InputDecoration(
                labelText: 'Status Sesi',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'draft', child: Text('Draft')),
                DropdownMenuItem(
                    value: 'published', child: Text('Published (Aktif)')),
                DropdownMenuItem(
                    value: 'completed', child: Text('Completed (Selesai)')),
                DropdownMenuItem(
                    value: 'cancelled', child: Text('Cancelled (Dibatalkan)')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _status = value);
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Pengaturan Jadwal',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _dateTimeTile(
                'Waktu Mulai', _startAt, (d) => setState(() => _startAt = d)),
            _dateTimeTile(
                'Waktu Selesai', _endAt, (d) => setState(() => _endAt = d)),
            _dateTimeTile('Check-in Dibuka', _checkInOpensAt,
                (d) => setState(() => _checkInOpensAt = d)),
            _dateTimeTile('Batas Tepat Waktu', _checkInOnTimeUntil,
                (d) => setState(() => _checkInOnTimeUntil = d)),
            _dateTimeTile('Check-in Ditutup', _checkInClosesAt,
                (d) => setState(() => _checkInClosesAt = d)),
            _dateTimeTile('Check-out Dibuka', _checkOutOpensAt,
                (d) => setState(() => _checkOutOpensAt = d)),
            _dateTimeTile('Batas Check-out', _checkOutDueAt,
                (d) => setState(() => _checkOutDueAt = d)),
            _dateTimeTile('Check-out Ditutup', _checkOutClosesAt,
                (d) => setState(() => _checkOutClosesAt = d)),
            const SizedBox(height: 24),
            CustomButton(
              text: widget.isEdit ? 'Simpan Perubahan' : 'Simpan Sesi',
              isLoading: _isSaving,
              onPressed: _handleSave,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateTimeTile(
    String label,
    DateTime value,
    ValueChanged<DateTime> onPicked,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        title: Text(label, style: const TextStyle(fontSize: 14)),
        subtitle: Text(
          DateHelper.formatDateTime(value),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        trailing: const Icon(Icons.edit_calendar_outlined),
        onTap: () => _pickDateTime(value, onPicked),
      ),
    );
  }
}
