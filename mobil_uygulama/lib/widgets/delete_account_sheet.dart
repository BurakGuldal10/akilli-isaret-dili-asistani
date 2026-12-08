import 'package:flutter/material.dart';
import '../core/app_theme.dart';

/// Hesabı Sil Onay Penceresi (Onay 2 Alt Pencere + Onay 3 Güvenli Onay Kutucuğu)
class DeleteAccountSheet extends StatefulWidget {
  final AppPalette palette;

  const DeleteAccountSheet({super.key, required this.palette});

  static Future<bool?> show(BuildContext context, AppPalette palette) {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DeleteAccountSheet(palette: palette),
    );
  }

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: p.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: p.border,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Hesabı Kalıcı Sil',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.danger,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tüm öğrenme geçmişiniz ve hesap verileriniz kalıcı olarak silinecektir. Bu işlem geri alınamaz.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: p.muted,
            ),
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: () => setState(() => _confirmed = !_confirmed),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _confirmed ? p.danger : p.border,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: _confirmed ? p.danger : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _confirmed ? p.danger : p.muted,
                        width: 1.5,
                      ),
                    ),
                    child: _confirmed
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Verilerimin kalıcı olarak silineceğini anlıyorum',
                      style: TextStyle(fontSize: 12, color: p.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  _confirmed ? () => Navigator.of(context).pop(true) : null,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: p.danger,
                disabledBackgroundColor: p.danger.withValues(alpha: 0.35),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white70,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Evet, Hesabımı Sil',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: BorderSide(color: p.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Vazgeç',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
