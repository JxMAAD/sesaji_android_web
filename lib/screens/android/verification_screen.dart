import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../core/image_compressor.dart';
import '../../providers/auth_provider.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  Uint8List? _document;
  bool _loading = false;
  String _documentType = 'LEGALITY_DOCUMENT';

  Future<void> _pickDocument() async {
    try {
      final photo = await ImageCompressor.pickPhoto();
      if (mounted && photo != null) setState(() => _document = photo);
    } catch (error) {
      if (mounted) _message(error.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _submit() async {
    if (_document == null) {
      _message('Pilih foto dokumen terlebih dahulu.');
      return;
    }
    setState(() => _loading = true);
    try {
      final user = context.read<AuthProvider>().user!;
      await context.read<ApiClient>().dio.post<void>(
        ApiRoutes.verifications,
        data: FormData.fromMap({
          'verification_type': user.role == 'RECEIVER' ? 'INSTITUTION' : 'BUSINESS',
          'document_type': _documentType,
          'file': MultipartFile.fromBytes(
            _document!,
            filename: 'dokumen-sesaji.jpg',
          ),
        }),
      );
      if (mounted) {
        _message('Dokumen terkirim. Akun Anda akan ditinjau oleh admin.');
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) _message(context.read<ApiClient>().messageFor(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String value) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Verifikasi akun')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Kirim dokumen lembaga atau usaha',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Akun bisnis dan penerima hanya dapat bertransaksi setelah dokumen disetujui.',
          style: TextStyle(color: Color(0xFF65736C), height: 1.45),
        ),
        const SizedBox(height: 18),
        DropdownButtonFormField<String>(
          initialValue: _documentType,
          decoration: const InputDecoration(labelText: 'Jenis dokumen'),
          items: const [
            DropdownMenuItem(value: 'LEGALITY_DOCUMENT', child: Text('Dokumen legalitas')),
            DropdownMenuItem(value: 'BUSINESS_LICENSE', child: Text('Izin usaha')),
            DropdownMenuItem(value: 'INSTITUTION_LETTER', child: Text('Surat keterangan lembaga')),
          ],
          onChanged: (value) => setState(() => _documentType = value ?? _documentType),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _pickDocument,
          icon: Icon(_document == null ? Icons.upload_file : Icons.check_circle_outline),
          label: Text(_document == null ? 'Ambil foto dokumen' : 'Dokumen siap dikirim'),
        ),
        if (_document != null) ...[
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(_document!, height: 220, fit: BoxFit.contain)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Kirim untuk ditinjau'),
        ),
      ],
    ),
  );
}
