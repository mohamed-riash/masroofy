import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/defaults/default_categories.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/smart_parser.dart';
import 'package:personal_expense_tracker/domain/sms_parser.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';
import 'package:personal_expense_tracker/ui/transactions/transaction_editor.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Natural-language, voice and bank-SMS entry.
class SmartAddSheet extends StatefulWidget {
  const SmartAddSheet({super.key, this.startWithSms = false, this.listen = false});

  final bool startWithSms;
  final bool listen;

  static Future<void> open(
    BuildContext context, {
    bool sms = false,
    bool listen = false,
  }) =>
      showSheet(
        context,
        (_) => SmartAddSheet(startWithSms: sms, listen: listen),
      );

  @override
  State<SmartAddSheet> createState() => _SmartAddSheetState();
}

class _SmartAddSheetState extends State<SmartAddSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs =
      TabController(length: 2, vsync: this, initialIndex: widget.startWithSms ? 1 : 0);
  final _text = TextEditingController();
  final _sms = TextEditingController();
  final SpeechToText _speech = SpeechToText();
  bool _speechReady = false;
  bool _listening = false;
  bool _usedVoice = false;
  double _level = 0;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    _sms.addListener(() => setState(() {}));
    _tabs.addListener(() => setState(() {}));
    if (widget.listen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toggleListening());
    }
  }

  @override
  void dispose() {
    if (_listening) _speech.cancel();
    _tabs.dispose();
    _text.dispose();
    _sms.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final s = context.s;
    final arabic = context.isArabic;
    if (!_speechReady) {
      try {
        _speechReady = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            if (status == SpeechToText.doneStatus ||
                status == SpeechToText.notListeningStatus) {
              setState(() => _listening = false);
            }
          },
          onError: (_) {
            if (mounted) setState(() => _listening = false);
          },
        );
      } catch (_) {
        _speechReady = false;
      }
    }
    if (!mounted) return;
    if (!_speechReady) {
      context.toast(s.micUnavailable, error: true);
      return;
    }
    String? localeId;
    try {
      final locales = await _speech.locales();
      final wanted = arabic ? 'ar' : 'en';
      final match = locales.where((l) => l.localeId.startsWith(wanted)).toList();
      final preferred = match.where((l) =>
          l.localeId.contains(arabic ? 'EG' : 'US'));
      localeId = preferred.isNotEmpty
          ? preferred.first.localeId
          : (match.isNotEmpty ? match.first.localeId : null);
    } catch (_) {
      localeId = null;
    }
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _listening = true;
      _usedVoice = true;
    });
    await _speech.listen(
      onResult: (SpeechRecognitionResult r) {
        if (!mounted) return;
        _text.value = TextEditingValue(
          text: r.recognizedWords,
          selection: TextSelection.collapsed(offset: r.recognizedWords.length),
        );
      },
      onSoundLevelChange: (level) {
        if (mounted) setState(() => _level = level);
      },
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        partialResults: true,
        listenMode: ListenMode.dictation,
        cancelOnError: true,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && text.isNotEmpty) _sms.text = text;
  }

  /// Draft built from the current tab, or null if nothing usable yet.
  Txn? _draft(FinanceState data) {
    final now = DateTime.now();
    if (_tabs.index == 0) {
      if (_text.text.trim().isEmpty) return null;
      final r = SmartParser.parse(_text.text, now: now);
      final date = r.date.year == now.year &&
              r.date.month == now.month &&
              r.date.day == now.day
          ? now
          : DateTime(r.date.year, r.date.month, r.date.day, 12);
      return Txn(
        id: '',
        amount: r.amount ?? 0,
        type: r.type,
        categoryId: r.categoryId ?? DefaultCategories.fallbackFor(r.type),
        walletId: kDefaultWalletId,
        date: date,
        note: r.note,
        source: _usedVoice ? TxSource.voice : TxSource.smart,
      );
    }
    final r = SmsParser.parse(_sms.text, now: now);
    if (r == null) return null;
    final wallet = _walletFor(data, r.walletHint);
    final isTransfer = r.type == TxType.transfer;
    const cashWallet = kDefaultWalletId;
    return Txn(
      id: '',
      amount: r.amount,
      type: isTransfer && wallet == cashWallet ? TxType.expense : r.type,
      categoryId: r.categoryId ??
          DefaultCategories.fallbackFor(
              r.type == TxType.income ? TxType.income : TxType.expense),
      walletId: wallet,
      toWalletId: isTransfer && wallet != cashWallet ? cashWallet : null,
      date: r.date == null
          ? now
          : DateTime(r.date!.year, r.date!.month, r.date!.day, now.hour,
              now.minute),
      note: isTransfer ? context.s.atmTransferNote : (r.merchant ?? ''),
      source: TxSource.sms,
    );
  }

  String _walletFor(FinanceState data, WalletType? hint) {
    if (hint == null) return kDefaultWalletId;
    final match = data.wallets.where((w) => w.type == hint).toList();
    if (match.isNotEmpty) return match.first.id;
    if (hint == WalletType.card) {
      final bank = data.wallets.where((w) => w.type == WalletType.bank);
      if (bank.isNotEmpty) return bank.first.id;
    }
    return kDefaultWalletId;
  }

  void _saveDirect(Txn draft) {
    final cubit = context.read<FinanceCubit>();
    final txn = Txn(
      id: cubit.newTransactionId(),
      amount: draft.amount,
      type: draft.type,
      categoryId: draft.isTransfer ? 'transfer' : draft.categoryId,
      walletId: draft.walletId,
      toWalletId: draft.toWalletId,
      date: draft.date,
      note: draft.note,
      source: draft.source,
    );
    final alert = cubit.saveTransaction(txn);
    HapticFeedback.mediumImpact();
    final s = context.s;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      content: Text(alert == null
          ? s.transactionSaved
          : s.budgetAlertAfterSave(alert.budget.name, alert.percent)),
      backgroundColor: alert == null ? null : AppColors.warning,
    ));
  }

  void _review(Txn draft) {
    final nav = Navigator.of(context);
    nav.pop();
    TransactionEditor.open(nav.context, initial: draft);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    final data = context.watch<FinanceCubit>().state;
    final draft = _draft(data);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: AppColors.gold),
                const SizedBox(width: 8),
                Text(s.smartAdd, style: context.text.titleLarge),
              ],
            ),
          ),
          TabBar(
            controller: _tabs,
            dividerColor: Colors.transparent,
            tabs: [
              Tab(icon: const Icon(Icons.keyboard_voice_rounded), text: s.smartAdd),
              Tab(icon: const Icon(Icons.sms_rounded), text: s.pasteSms),
            ],
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: _tabs.index == 0 ? _smartTab(context) : _smsTab(context),
              ),
            ),
          ),
          if (draft != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FadeSlideIn(child: _Preview(draft: draft)),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: draft == null ? null : () => _review(draft),
                      child: Text(s.edit),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: draft != null && draft.amount > 0
                          ? () => _saveDirect(draft)
                          : null,
                      child: Text(s.save),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_tabs.index == 0 && draft != null && draft.amount <= 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(s.needAmount,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.error)),
            ),
          if (_tabs.index == 1 && _sms.text.trim().isNotEmpty && draft == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(s.smsNotRecognized,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.error)),
            ),
        ],
      ),
    );
  }

  Widget _smartTab(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    return Column(
      key: const ValueKey('smart'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.smartAddSubtitle,
            style: context.text.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
        const SizedBox(height: 14),
        TextField(
          controller: _text,
          autofocus: !widget.listen,
          minLines: 1,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(hintText: s.smartAddHint),
        ),
        const SizedBox(height: 18),
        Center(
          child: GestureDetector(
            onTap: _toggleListening,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 76 + (_listening ? (_level.clamp(0, 10) * 2.4) : 0),
              height: 76 + (_listening ? (_level.clamp(0, 10) * 2.4) : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: _listening
                      ? [c.expense, AppColors.gold]
                      : AppColors.heroGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (_listening ? c.expense : c.primary)
                        .withValues(alpha: 0.35),
                    blurRadius: 20,
                    spreadRadius: _listening ? 4 : 0,
                  ),
                ],
              ),
              child: Icon(
                _listening ? Icons.stop_rounded : Icons.mic_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _listening ? s.speakNow : s.tapToSpeak,
          textAlign: TextAlign.center,
          style: context.text.labelLarge?.copyWith(color: c.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _smsTab(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    return Column(
      key: const ValueKey('sms'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.pasteSmsTitle,
            style: context.text.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
        const SizedBox(height: 14),
        TextField(
          controller: _sms,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(
            hintText: s.pasteSmsHint,
            suffixIcon: IconButton(
              tooltip: s.pasteFromClipboard,
              onPressed: _paste,
              icon: const Icon(Icons.content_paste_rounded),
            ),
          ),
        ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.draft});

  final Txn draft;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final fmt = context.fmt;
    final c = context.colors;
    final data = context.watch<FinanceCubit>().state;
    final cat = data.category(draft.categoryId, type: draft.type);
    final wallet = data.wallet(draft.walletId);
    final color = switch (draft.type) {
      TxType.income => c.income,
      TxType.expense => c.expense,
      TxType.transfer => c.transfer,
    };
    return AppCard(
      color: c.surfaceContainerHigh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.understood,
              style: context.text.labelLarge?.copyWith(color: c.onSurfaceVariant)),
          const SizedBox(height: 10),
          Row(
            children: [
              draft.isTransfer
                  ? IconBadge(icon: Icons.swap_horiz_rounded, color: c.transfer)
                  : CategoryBadge(cat),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.isTransfer ? s.transfer : cat.name(context.isArabic),
                      style: context.text.titleSmall,
                    ),
                    Text(
                      [
                        s.txType(draft.type),
                        fmt.dayLabel(draft.date),
                        if (wallet != null) walletName(context, wallet),
                        if (draft.note.isNotEmpty) draft.note,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall
                          ?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Text(
                draft.amount > 0 ? fmt.money(draft.amount, ignoreHidden: true) : '—',
                style: context.text.titleMedium
                    ?.copyWith(color: color, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
