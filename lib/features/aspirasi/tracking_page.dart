import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/components.dart';
import '../../shared/widgets/theme_toggle.dart';
import '../../shared/widgets/locale_toggle.dart';

class TrackingPage extends StatefulWidget {
  final String? code;
  const TrackingPage({super.key, this.code});

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  final _ctrl = TextEditingController();
  final _repo = PublicTrackingRepository();
  Map<String, dynamic>? _data;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.code != null && widget.code!.isNotEmpty) {
      _ctrl.text = widget.code!;
      _track();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _track() async {
    final code = _ctrl.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
      _data = null;
    });
    try {
      final res = await _repo.track(code);
      if (!mounted) return;
      if (res['found'] != true) {
        setState(() {
          _error = context.l10n('stt.notFound');
          _loading = false;
        });
      } else {
        setState(() {
          _data = res;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _date(dynamic v) {
    if (v == null) return '-';
    final d = DateTime.tryParse(v.toString());
    if (d == null) return '-';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l('page.track')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/'),
        ),
        actions: [const LocaleToggle(), const ThemeToggle()],
      ),
      body: AppPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: l('page.track'), subtitle: l('common.track')),
            SectionCard(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: l('common.trackingCode'),
                        hintText: 'ABCD-1234',
                        prefixIcon: const Icon(Icons.qr_code_rounded),
                      ),
                      onSubmitted: (_) => _track(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  FilledButton(
                    onPressed: _loading ? null : _track,
                    child: _loading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(l('common.track')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_error != null)
              SectionCard(
                child: EmptyState(title: _error!, icon: Icons.search_off),
              ),
            if (_data != null) ...[
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('${l('common.trackingCode')}: ${_data!['tracking_code'] ?? '-'}  •  ${_data!['kategori'] ?? '-'}',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        ),
                        StatusBadge(status: _data!['status'] as String),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: AppRadius.rPill,
                            child: LinearProgressIndicator(
                              value: ((_data!['progress'] as num?)?.toInt() ?? 0) / 100,
                              minHeight: 10,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${_data!['progress']}%', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(spacing: AppSpacing.xl, runSpacing: AppSpacing.sm, children: [
                      _meta(context, Icons.calendar_today_outlined, l('util.date'), _date(_data!['created_at'])),
                      _meta(context, Icons.flag_outlined, l('common.slaDue'), _date(_data!['sla_deadline'])),
                    ]),
                    const SizedBox(height: AppSpacing.lg),
                    Text(l('util.status'), style: AppText.sectionTitle(context)),
                    const SizedBox(height: AppSpacing.sm),
                    StatusTimeline(status: _data!['status'] as String),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/login'),
                   child: Text('${l('auth.login')} →'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _meta(BuildContext context, IconData icon, String label, String value) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 15, color: AppText.muted(context).color),
      const SizedBox(width: 6),
      Text('$label: ', style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
      Text(value, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
    ]);
  }
}
