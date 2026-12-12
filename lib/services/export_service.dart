import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:personal_expense_tracker/core/l10n/strings.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:share_plus/share_plus.dart';

abstract final class ExportService {
  /// Builds an Excel-friendly CSV (UTF-8 with BOM so Arabic shows correctly).
  static String buildCsv(List<Txn> txns, FinanceState data, S s) {
    String cell(Object? v) {
      final text = '${v ?? ''}';
      final needsQuotes = text.contains(RegExp(r'[",\n\r]'));
      return needsQuotes ? '"${text.replaceAll('"', '""')}"' : text;
    }

    String two(int n) => n.toString().padLeft(2, '0');
    String walletName(String? id) {
      final w = data.wallet(id);
      if (w == null) return '';
      return w.id == kDefaultWalletId && w.name.isEmpty ? s.cash : w.name;
    }

    final rows = <List<Object?>>[
      [s.date, s.typeLabel, s.category,
        s.amount, s.wallet, s.toWallet, s.note],
      for (final t in txns)
        [
          '${t.date.year}-${two(t.date.month)}-${two(t.date.day)} '
              '${two(t.date.hour)}:${two(t.date.minute)}',
          s.txType(t.type),
          t.isTransfer ? '' : data.category(t.categoryId, type: t.type).name(s.isArabic),
          t.isExpense ? -t.amount : t.amount,
          walletName(t.walletId),
          walletName(t.toWalletId),
          t.note,
        ],
    ];
    return '﻿${rows.map((r) => r.map(cell).join(',')).join('\r\n')}';
  }

  static Future<void> shareCsv(List<Txn> txns, FinanceState data, S s) async {
    final csv = buildCsv(txns, data, s);
    final dir = await getTemporaryDirectory();
    final now = DateTime.now();
    final file = File(
        '${dir.path}/masroofy_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.csv');
    await file.writeAsBytes(utf8.encode(csv));
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'text/csv')],
      subject: s.appName,
    ));
  }
}
