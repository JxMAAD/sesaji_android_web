import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _section = 0;
  Timer? _refreshTimer;
  static const _labels = [
    'Ringkasan',
    'Verifikasi',
    'Listing makanan',
    'Laporan',
  ];
  static const _icons = [
    Icons.space_dashboard_outlined,
    Icons.verified_user_outlined,
    Icons.ramen_dining_outlined,
    Icons.flag_outlined,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<AdminProvider>().refresh(),
    );
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) context.read<AdminProvider>().refresh();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 800;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (!compact) _sideBar(context),
            Expanded(
              child: Column(
                children: [
                  _topBar(context, compact),
                  Expanded(
                    child: Consumer<AdminProvider>(
                      builder: (context, admin, _) {
                        if (admin.isLoading &&
                            admin.statistics.isEmpty &&
                            admin.verifications.isEmpty) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (admin.errorMessage != null &&
                            admin.statistics.isEmpty) {
                          return _ErrorState(
                            message: admin.errorMessage!,
                            onRetry: admin.refresh,
                          );
                        }
                        return RefreshIndicator(
                          onRefresh: admin.refresh,
                          child: ListView(
                            padding: EdgeInsets.fromLTRB(
                              compact ? 18 : 32,
                              22,
                              compact ? 18 : 32,
                              40,
                            ),
                            children: [
                              if (compact) _mobileTabs(),
                              Text(
                                _labels[_section],
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF173D32),
                                    ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _subtitle(),
                                style: const TextStyle(
                                  color: Color(0xFF65736C),
                                ),
                              ),
                              const SizedBox(height: 24),
                              if (_section == 0)
                                _overview(admin)
                              else if (_section == 1)
                                _verifications(admin)
                              else if (_section == 2)
                                _listings(admin)
                              else
                                _reports(admin),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideBar(BuildContext context) => Container(
    width: 244,
    color: const Color(0xFF124B3D),
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(10, 0, 0, 28),
          child: Row(
            children: [
              Icon(Icons.volunteer_activism, color: Color(0xFFD9ED91)),
              SizedBox(width: 10),
              Text(
                'SESAJI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 12, bottom: 10),
          child: Text(
            'ADMINISTRASI',
            style: TextStyle(
              color: Color(0xFFB8D1C4),
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ...List.generate(
          _labels.length,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _navItem(index),
          ),
        ),
        const Spacer(),
        Consumer<AuthProvider>(
          builder: (context, auth, _) => ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF286252),
              child: Icon(Icons.person_outline, color: Colors.white),
            ),
            title: Text(
              auth.user?.fullName ?? 'Admin',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: const Text(
              'Administrator',
              style: TextStyle(color: Color(0xFFB8D1C4)),
            ),
            trailing: IconButton(
              tooltip: 'Keluar',
              onPressed: auth.signOut,
              icon: const Icon(Icons.logout, color: Colors.white70),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _navItem(int index) => Material(
    color: _section == index ? const Color(0xFF286252) : Colors.transparent,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _section = index),
      child: SizedBox(
        height: 50,
        child: Row(
          children: [
            const SizedBox(width: 13),
            Icon(
              _icons[index],
              color: _section == index
                  ? const Color(0xFFD9ED91)
                  : Colors.white70,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              _labels[index],
              style: TextStyle(
                color: _section == index
                    ? Colors.white
                    : const Color(0xFFD2E1D8),
                fontWeight: _section == index
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _topBar(BuildContext context, bool compact) => Container(
    height: 76,
    padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 32),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: Color(0xFFE8ECE5))),
    ),
    child: Row(
      children: [
        if (compact)
          const Icon(Icons.volunteer_activism, color: Color(0xFF124B3D)),
        if (compact) const SizedBox(width: 10),
        Text(
          compact ? 'SESAJI Admin' : 'Panel pengelola',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF173D32),
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Muat ulang data',
          onPressed: context.read<AdminProvider>().refresh,
          icon: const Icon(Icons.refresh),
        ),
        if (compact)
          IconButton(
            tooltip: 'Keluar',
            onPressed: context.read<AuthProvider>().signOut,
            icon: const Icon(Icons.logout),
          ),
        const SizedBox(width: 8),
        const Chip(
          avatar: Icon(Icons.admin_panel_settings_outlined, size: 18),
          label: Text('Panel Admin'),
        ),
      ],
    ),
  );

  Widget _mobileTabs() => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(
          _labels.length,
          (index) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(_labels[index]),
              selected: _section == index,
              onSelected: (_) => setState(() => _section = index),
            ),
          ),
        ),
      ),
    ),
  );

  String _subtitle() => switch (_section) {
    0 => 'Pantau penyaluran pangan dan aktivitas platform.',
    1 => 'Tinjau dokumen sebelum akun dapat berdonasi atau menerima bantuan.',
    2 => 'Pantau listing aktif dan tindak listing yang melanggar.',
    _ => 'Tinjau laporan komunitas dan tindak lanjuti masalah.',
  };

  Widget _overview(AdminProvider admin) {
    final s = admin.statistics;
    final stats = [
      _StatData(
        'Porsi tersalurkan',
        _value(s, 'fulfilled_portions'),
        'porsi',
        Icons.volunteer_activism,
        const Color(0xFFE6F4E9),
      ),
      _StatData(
        'Donasi selesai',
        _value(s, 'completed_donations'),
        'donasi',
        Icons.check_circle_outline,
        const Color(0xFFE9F0FF),
      ),
      _StatData(
        'Permintaan terpenuhi',
        '${_value(s, 'fulfillment_rate')}%',
        'rasio platform',
        Icons.trending_up,
        const Color(0xFFFFF2DF),
      ),
      _StatData(
        'Waktu penyaluran',
        '${_value(s, 'average_fulfillment_hours')} jam',
        'rata-rata',
        Icons.schedule,
        const Color(0xFFF1EAFE),
      ),
      _StatData(
        'Donatur aktif',
        _value(s, 'active_donors'),
        'akun',
        Icons.storefront_outlined,
        const Color(0xFFE6F4E9),
      ),
      _StatData(
        'Penerima aktif',
        _value(s, 'active_receivers'),
        'akun',
        Icons.groups_outlined,
        const Color(0xFFE9F0FF),
      ),
      _StatData(
        'Relawan aktif',
        _value(s, 'active_volunteers'),
        'akun',
        Icons.delivery_dining,
        const Color(0xFFFFF2DF),
      ),
      _StatData(
        'Makanan terselamatkan',
        '${_value(s, 'rescued_weight_kg')} kg',
        'estimasi',
        Icons.eco_outlined,
        const Color(0xFFEAF3DE),
      ),
      _StatData(
        'Emisi dihindari',
        '${_value(s, 'avoided_co2e_kg')} kg CO₂e',
        'estimasi',
        Icons.cloud_done_outlined,
        const Color(0xFFE8F2F6),
      ),
    ];
    final columns = MediaQuery.sizeOf(context).width > 1250 ? 3 : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: constraints.maxWidth > 850 ? columns : 1,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 124,
            ),
            itemCount: stats.length,
            itemBuilder: (context, index) => _statCard(stats[index]),
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(
                'Perlu ditinjau',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _section = 1),
              child: const Text('Lihat antrean'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _queueTile(
          Icons.verified_user_outlined,
          'Verifikasi menunggu',
          '${admin.verifications.length} pengajuan',
          () => setState(() => _section = 1),
        ),
        const SizedBox(height: 8),
        _queueTile(
          Icons.flag_outlined,
          'Laporan masuk',
          '${admin.reports.length} laporan',
          () => setState(() => _section = 3),
        ),
      ],
    );
  }

  String _value(Map<String, dynamic> data, String key) =>
      (data[key] ?? 0).toString();

  Widget _statCard(_StatData item) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: item.color,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(item.icon, color: const Color(0xFF124B3D)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.label,
                  style: const TextStyle(
                    color: Color(0xFF65736C),
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Text(
                  item.value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 21,
                    color: Color(0xFF173D32),
                  ),
                ),
                Text(
                  item.caption,
                  style: const TextStyle(
                    color: Color(0xFF89938D),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _queueTile(
    IconData icon,
    String title,
    String value,
    VoidCallback onTap,
  ) => Card(
    child: ListTile(
      minTileHeight: 64,
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFEAF1E8),
        child: Icon(icon, color: const Color(0xFF124B3D)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(value),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );

  Widget _verifications(AdminProvider admin) => _tableSection(
    rows: admin.verifications,
    emptyText: 'Tidak ada pengajuan verifikasi yang menunggu.',
    fields: const [
      ('Pengguna', 'full_name'),
      ('Jenis', 'verification_type'),
      ('Status', 'status'),
      ('Dikirim', 'submitted_at'),
    ],
    action: (row) => _verificationActions(admin, row),
  );

  Widget _listings(AdminProvider admin) => _tableSection(
    rows: admin.listings,
    emptyText: 'Tidak ada listing aktif saat ini.',
    fields: const [
      ('Makanan', 'name'),
      ('Porsi tersedia', 'available_portions'),
      ('Donatur', 'donor_name'),
      ('Status', 'status'),
    ],
    action: (row) => IconButton(
      tooltip: 'Takedown listing',
      icon: const Icon(Icons.delete_outline, color: Color(0xFFAD4733)),
      onPressed: () => _confirmRemove(admin, row),
    ),
  );

  Widget _reports(AdminProvider admin) => _tableSection(
    rows: admin.reports,
    emptyText: 'Tidak ada laporan yang menunggu.',
    fields: const [
      ('Jenis laporan', 'report_type'),
      ('Deskripsi', 'description'),
      ('Status', 'status'),
      ('Dikirim', 'created_at'),
    ],
    action: (row) => IconButton(
      tooltip: 'Tinjau laporan',
      icon: const Icon(Icons.visibility_outlined),
      onPressed: () => _reportDetails(admin, row),
    ),
  );

  Widget _tableSection({
    required List<Map<String, dynamic>> rows,
    required String emptyText,
    required List<(String, String)> fields,
    required Widget Function(Map<String, dynamic>) action,
  }) {
    if (rows.isEmpty) return _EmptyState(message: emptyText);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(const Color(0xFFF4F6F1)),
          columns: [
            ...fields.map((field) => DataColumn(label: Text(field.$1))),
            const DataColumn(label: Text('Tindakan')),
          ],
          rows: rows
              .map(
                (row) => DataRow(
                  cells: [
                    ...fields.map(
                      (field) => DataCell(
                        field.$2 == 'status'
                            ? _statusBadge(_display(row[field.$2]))
                            : Text(_display(row[field.$2])),
                      ),
                    ),
                    DataCell(action(row)),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  String _display(dynamic value) {
    if (value == null || value.toString().isEmpty) return '—';
    if (value is String && value.contains('T')) return value.split('T').first;
    return value.toString();
  }

  Widget _statusBadge(String status) {
    final label = switch (status.toUpperCase()) {
      'PENDING' => 'Menunggu',
      'VERIFIED' => 'Terverifikasi',
      'REJECTED' => 'Ditolak',
      'ACTIVE' => 'Aktif',
      'RESOLVED' => 'Selesai',
      _ => status,
    };
    final icon = switch (status.toUpperCase()) {
      'PENDING' => Icons.schedule,
      'VERIFIED' || 'ACTIVE' || 'RESOLVED' => Icons.check_circle_outline,
      'REJECTED' || 'REMOVED' => Icons.cancel_outlined,
      _ => Icons.info_outline,
    };
    return Semantics(
      label: 'Status: $label',
      child: Chip(avatar: Icon(icon, size: 16), label: Text(label)),
    );
  }

  Widget _verificationActions(AdminProvider admin, Map<String, dynamic> row) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (row['file_url'] != null ||
              (row['verification_documents'] is List &&
                  (row['verification_documents'] as List).isNotEmpty))
            IconButton(
              tooltip: 'Pratinjau dokumen',
              onPressed: () => _previewDocument(row),
              icon: const Icon(Icons.description_outlined),
            ),
          IconButton(
            tooltip: 'Setujui',
            onPressed: () =>
                admin.reviewVerification(row['id'].toString(), approve: true),
            icon: const Icon(
              Icons.check_circle_outline,
              color: Color(0xFF27834D),
            ),
          ),
          IconButton(
            tooltip: 'Tolak',
            onPressed: () => _rejectVerification(admin, row),
            icon: const Icon(Icons.cancel_outlined, color: Color(0xFFAD4733)),
          ),
        ],
      );

  Future<void> _previewDocument(Map<String, dynamic> row) async {
    final documents = row['verification_documents'];
    final document = documents is List && documents.isNotEmpty
        ? documents.first
        : row;
    final data = document is Map<String, dynamic> ? document : row;
    final url = data['file_url']?.toString();
    if (url == null || url.isEmpty) return;
    final isImage = RegExp(
      r'\.(png|jpe?g|webp)(\?.*)?$',
      caseSensitive: false,
    ).hasMatch(url);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          data['original_filename']?.toString() ?? 'Dokumen verifikasi',
        ),
        content: SizedBox(
          width: 620,
          child: isImage
              ? Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) =>
                      const Text('Pratinjau dokumen tidak dapat dimuat.'),
                )
              : const Text('Dokumen ini dapat dibuka di tab baru.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          if (!isImage)
            FilledButton(
              onPressed: () => launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('Buka dokumen'),
            ),
        ],
      ),
    );
  }

  Future<void> _rejectVerification(
    AdminProvider admin,
    Map<String, dynamic> row,
  ) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tolak verifikasi'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Alasan penolakan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    if (reason != null && reason.isNotEmpty && mounted) {
      await admin.reviewVerification(
        row['id'].toString(),
        approve: false,
        reason: reason,
      );
    }
  }

  Future<void> _confirmRemove(
    AdminProvider admin,
    Map<String, dynamic> row,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Takedown listing?'),
        content: Text(
          'Listing “${row['name'] ?? 'Makanan'}” akan dihapus dari daftar aktif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Takedown'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await admin.removeListing(row['id'].toString());
  }

  Future<void> _reportDetails(
    AdminProvider admin,
    Map<String, dynamic> row,
  ) async {
    final controller = TextEditingController();
    var suspend = false;
    final notes = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tindak lanjuti laporan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(row['description']?.toString() ?? 'Tidak ada deskripsi'),
              if (row['evidence_image_url'] != null) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    row['evidence_image_url'].toString(),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) =>
                        const Text('Foto bukti tidak dapat dimuat.'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Catatan penyelesaian',
                ),
              ),
              if (row['reported_user_id'] != null)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tangguhkan akun terlapor'),
                  value: suspend,
                  onChanged: (value) =>
                      setDialogState(() => suspend = value ?? false),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (notes != null && notes.isNotEmpty && mounted) {
      await admin.resolveReport(row['id'].toString(), notes);
      if (suspend && row['reported_user_id'] != null) {
        await admin.suspendUser(row['reported_user_id'].toString(), notes);
      }
    }
  }
}

class _StatData {
  const _StatData(this.label, this.value, this.caption, this.icon, this.color);
  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(40),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, size: 42, color: Color(0xFF829087)),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF65736C)),
        ),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 44,
            color: Color(0xFFAD4733),
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    ),
  );
}
