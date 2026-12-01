import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/supabase_client.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';

/// Thread chat (percakapan) untuk aduan. Mendukung realtime via Supabase.
class ThreadSection extends StatefulWidget {
  final int aspirasiId;
  final String nis; // dipakai siswa untuk fetch; boleh kosong untuk staff
  final String ownPengirim; // 'siswa' | 'petugas' | 'admin' (penentu alignment/label)
  final bool canReply;
  final String replyPengirim; // pengirim saat kirim balasan

  const ThreadSection({
    super.key,
    required this.aspirasiId,
    this.nis = '',
    this.ownPengirim = 'siswa',
    this.canReply = true,
    this.replyPengirim = 'siswa',
  });

  @override
  State<ThreadSection> createState() => _ThreadSectionState();
}

class _ThreadSectionState extends State<ThreadSection> {
  final _repo = FeedbackRepository();
  final _ctrl = TextEditingController();
  List<UmpanBalik> _items = const [];
  bool _loading = true;
  bool _sending = false;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _load();
    _subscribe();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    if (_channel != null) supabase.removeChannel(_channel!);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await _repo.listByAspirasi(widget.aspirasiId, nis: widget.nis);
      if (mounted) setState(() { _items = list; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _subscribe() {
    _channel = supabase
        .channel('thread-${widget.aspirasiId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'umpan_balik',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id_aspirasi', value: widget.aspirasiId),
          callback: (payload) {
            final rec = payload.newRecord;
            try {
              final fb = UmpanBalik(
                id: rec['id'] as int,
                idAspirasi: widget.aspirasiId,
                adminId: rec['admin_id']?.toString() ?? '',
                isi: rec['isi'] as String,
                pengirim: rec['pengirim'] as String? ?? 'admin',
                dibaca: rec['dibaca'] as bool? ?? false,
                createdAt: DateTime.parse(rec['created_at'] as String),
              );
              if (_items.any((e) => e.id == fb.id)) return;
              if (mounted) setState(() => _items = [..._items, fb]);
            } catch (_) {}
          },
        )
        .subscribe();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await _repo.reply(widget.aspirasiId, text, pengirim: widget.replyPengirim);
      _ctrl.clear();
      await _load();
    } catch (e) {
      if (mounted) {
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  bool _isStaff(String pengirim) => pengirim == 'admin' || pengirim == 'petugas';

  String _label(String pengirim, BuildContext ctx) {
    if (pengirim == 'admin') return ctx.tr('det.byAdmin');
    if (pengirim == 'petugas') return ctx.tr('det.byPetugas');
    return ctx.tr('det.byYou');
  }

  Color _bubbleColor(String pengirim, BuildContext ctx) {
    if (_isStaff(pengirim)) return AppColors.primary.withValues(alpha: 0.10);
    return Theme.of(ctx).colorScheme.surfaceContainerHighest;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(context.tr('adet.noFeedback'), style: AppText.muted(context)),
          )
        else
          ..._items.map((f) {
            final staff = _isStaff(f.pengirim);
            final isOwn = f.pengirim == widget.ownPengirim;
            return Align(
              alignment: (isOwn ? Alignment.centerRight : Alignment.centerLeft),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 420),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: _bubbleColor(f.pengirim, context),
                  borderRadius: AppRadius.rMd,
                  border: Border.all(color: staff ? AppColors.primary.withValues(alpha: 0.2) : Theme.of(context).dividerTheme.color ?? AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_label(f.pengirim, context)} • ${f.createdAt.day.toString().padLeft(2, '0')}/${f.createdAt.month.toString().padLeft(2, '0')}/${f.createdAt.year}',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: staff ? AppColors.primary : Theme.of(context).textTheme.bodySmall?.color),
                    ),
                    const SizedBox(height: 4),
                    Text(f.isi, style: TextStyle(height: 1.5, color: Theme.of(context).colorScheme.onSurface)),
                  ],
                ),
              ),
            );
          }),
        if (widget.canReply) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  minLines: 1,
                  maxLines: 3,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                  decoration: InputDecoration(hintText: context.tr('det.replyPlaceholder')),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: _sending ? null : _send,
                child: _sending
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded, size: 18),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
