import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_hbb/models/platform_model.dart';

Future<void> showKurumsalSupportDialog(BuildContext context) async {
  final myId = await bind.mainGetMyId();
  final myPass = await bind.mainGetTemporaryPassword();

  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  bool sending = false;
  String? statusMsg;
  bool isError = false;

  if (!context.mounted) return;

  await showDialog(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          Future<void> submit() async {
            setState(() {
              sending = true;
              statusMsg = null;
              isError = false;
            });

            try {
              final client = HttpClient();
              client.connectionTimeout = const Duration(seconds: 12);
              final req = await client.postUrl(
                Uri.parse('https://mpanel.kurumsalmail.com.tr/api/v1/desk/request'),
              );
              req.headers.set('Content-Type', 'application/json; charset=utf-8');
              req.headers.set('Accept', 'application/json');
              req.add(utf8.encode(jsonEncode({
                'rustdesk_id': myId,
                'password': myPass,
                'customer_name': nameCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'note': noteCtrl.text.trim(),
                'hostname': Platform.localHostname,
              })));

              final res = await req.close();
              final body = await res.transform(utf8.decoder).join();
              client.close();

              if (res.statusCode >= 200 && res.statusCode < 300) {
                setState(() {
                  sending = false;
                  isError = false;
                  statusMsg = 'Destek talebiniz alındı! Ekibimiz birazdan bağlanacaktır.';
                });
              } else {
                String msg = 'Talep gönderilemedi (HTTP ${res.statusCode}).';
                try {
                  final decoded = jsonDecode(body);
                  if (decoded is Map && decoded['message'] is String) {
                    msg = decoded['message'];
                  }
                } catch (_) {}
                setState(() {
                  sending = false;
                  isError = true;
                  statusMsg = msg;
                });
              }
            } catch (e) {
              setState(() {
                sending = false;
                isError = true;
                statusMsg = 'Bağlantı hatası: $e';
              });
            }
          }

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.support_agent, color: Color(0xFFF97316)),
                SizedBox(width: 8),
                Text('KurumsalDesk — Destek Talep Et'),
              ],
            ),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withOpacity(0.35)),
                    ),
                    child: Text(
                      'Bağlantı ID: $myId\nTek Seferlik Şifre: $myPass',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ad Soyad / Firma Adı',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Telefon Numarası (Opsiyonel)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Kısa Açıklama / Sorununuz',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  if (statusMsg != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      statusMsg!,
                      style: TextStyle(
                        color: isError ? Colors.red : Colors.green,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: sending ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Kapat'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF97316),
                  foregroundColor: Colors.white,
                ),
                onPressed: sending ? null : submit,
                child: Text(sending ? 'Gönderiliyor...' : 'Destek Talebi Gönder'),
              ),
            ],
          );
        },
      );
    },
  );
}
