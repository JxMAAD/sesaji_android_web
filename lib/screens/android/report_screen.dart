import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../core/image_compressor.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({required this.target, super.key});
  final Map<String, dynamic> target;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _description = TextEditingController();
  Uint8List? _photo;
  String _type = 'UNSAFE_FOOD';
  bool _loading = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickEvidence() async {
    try {
      final bytes = await ImageCompressor.pickPhoto();
      if (mounted && bytes != null) setState(() => _photo = bytes);
    } catch (error) {
      if (mounted) _message(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _submit() async {
    if (_description.text.trim().isEmpty || _photo == null) {
      _message('Isi keterangan dan lampirkan foto bukti.');
      return;
    }
    setState(() => _loading = true);
    try {
      await context.read<ApiClient>().dio.post<void>(
        ApiRoutes.foodReports,
        data: FormData.fromMap({
          'report_type': _type,
          'description': _description.text.trim(),
          if (widget.target['listing_id'] != null)
            'reported_listing_id': widget.target['listing_id'],
          if (widget.target['user_id'] != null)
            'reported_user_id': widget.target['user_id'],
          'evidence_image': MultipartFile.fromBytes(
            _photo!,
            filename: 'bukti-laporan.jpg',
          ),
        }),
      );
      if (mounted) {
        _message('Laporan berhasil dikirim kepada admin.');
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) _message(context.read<ApiClient>().messageFor(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Laporkan masalah')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        DropdownButtonFormField<String>(
          initialValue: _type,
          decoration: const InputDecoration(labelText: 'Jenis laporan'),
          items: const [
            DropdownMenuItem(value: 'UNSAFE_FOOD', child: Text('Makanan tidak layak')),
            DropdownMenuItem(value: 'HANDOVER_ISSUE', child: Text('Masalah serah-terima')),
            DropdownMenuItem(value: 'ABUSE', child: Text('Penyalahgunaan akun')),
          ],
          onChanged: (value) => setState(() => _type = value ?? _type),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _description,
          minLines: 4,
          maxLines: 6,
          decoration: const InputDecoration(labelText: 'Ceritakan masalahnya'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickEvidence,
          icon: Icon(_photo == null ? Icons.add_a_photo_outlined : Icons.check_circle_outline),
          label: Text(_photo == null ? 'Lampirkan foto bukti' : 'Foto bukti siap'),
        ),
        if (_photo != null) ...[
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(_photo!, height: 220, fit: BoxFit.contain)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Kirim laporan'),
        ),
      ],
    ),
  );
}
