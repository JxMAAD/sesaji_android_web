import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_config.dart';

class WebDownloadScreen extends StatelessWidget {
  const WebDownloadScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.phone_android,
                size: 64,
                color: Color(0xFF124B3D),
              ),
              const SizedBox(height: 20),
              Text(
                'Gunakan aplikasi SESAJI di Android',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF173D32),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Akun donatur, penerima, dan relawan menggunakan aplikasi Android SESAJI. Panel web ini khusus untuk admin.',
                textAlign: TextAlign.center,
                style: TextStyle(height: 1.5, color: Color(0xFF65736C)),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: ApiConfig.androidApkUrl.isEmpty
                    ? null
                    : () => launchUrl(
                        Uri.parse(ApiConfig.androidApkUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                icon: const Icon(Icons.download),
                label: Text(
                  ApiConfig.androidApkUrl.isEmpty
                      ? 'Unduhan aplikasi segera tersedia'
                      : 'Unduh aplikasi Android',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
