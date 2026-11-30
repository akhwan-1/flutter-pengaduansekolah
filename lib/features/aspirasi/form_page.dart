import 'package:material_ui/material_ui.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/supabase_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/l10n/l10n.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/components.dart';
import 'package:provider/provider.dart';
import '../auth/auth_provider.dart';

class FormPage extends StatefulWidget {
  const FormPage({super.key});
  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final _repo = SiswaRepository();
  final _nis = TextEditingController();
  final _lokasi = TextEditingController();
  final _ket = TextEditingController();
  final _solusi = TextEditingController();
  List<Kategori> _kats = [];
  int? _selectedKat;
  bool _saving = false;
  bool _verifying = false;
  String? _nama;
  String? _kelas;
  String? _nisError;
  final List<XFile> _images = [];
  final _picker = ImagePicker();
  bool _anonymous = false;
  List<Map<String, dynamic>> _similar = [];
  Timer? _similarTimer;

  @override
  void initState() {
    super.initState();
    final nis = context.read<AuthProvider>().profile?['nis'] as String?;
    if (nis != null && nis.isNotEmpty) {
      _nis.text = nis;
      _verifyNis();
    }
    _repo.getKategori().then((v) {
      if (mounted) setState(() => _kats = v);
    });
    _ket.addListener(_onKetChanged);
  }

  void _onKetChanged() {
    _similarTimer?.cancel();
    final text = _ket.text.trim();
    if (_selectedKat == null || text.length < 20) {
      if (_similar.isNotEmpty) setState(() => _similar = []);
      return;
    }
    _similarTimer = Timer(const Duration(milliseconds: 600), () async {
      try {
        final r = await _repo.findSimilar(_selectedKat!, text);
        if (mounted) setState(() => _similar = r);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _similarTimer?.cancel();
    _ket.removeListener(_onKetChanged);
    _nis.dispose();
    _lokasi.dispose();
    _ket.dispose();
    _solusi.dispose();
    super.dispose();
  }

  Future<void> _verifyNis() async {
    final nis = _nis.text.trim();
    if (nis.isEmpty) return;
    setState(() { _verifying = true; _nisError = null; _nama = null; });
    final siswa = await _repo.verifySiswa(nis);
    if (!mounted) return;
    if (siswa == null) {
      setState(() { _nisError = context.tr('stt.notFound'); _verifying = false; });
    } else {
      setState(() { _nama = siswa['nama'] as String?; _kelas = siswa['kelas'] as String?; _verifying = false; });
    }
  }

  Future<void> _pickImages() async {
    final picked = await _picker.pickMultiImage(imageQuality: 75);
    if (picked.isNotEmpty) setState(() => _images.addAll(picked));
  }

  Future<List<String>> _uploadImages(String nis) async {
    final urls = <String>[];
    final safeNis = nis.trim().isEmpty ? 'anon' : nis.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    for (final img in _images) {
      final bytes = await img.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) throw Exception('Ukuran foto maksimal 5MB');
      final ext = img.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) throw Exception('Format foto tidak didukung');
      final path = '$safeNis/${DateTime.now().millisecondsSinceEpoch}_${urls.length}.$ext';
      try {
        await supabase.storage.from('bukti-aspirasi').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: 'image/$ext', upsert: true),
        );
      } catch (e) {
        throw Exception('Upload foto gagal: $e');
      }
      final url = supabase.storage.from('bukti-aspirasi').getPublicUrl(path);
      urls.add(url);
    }
    return urls;
  }

  Future<void> _submit() async {
    final nis = _nis.text.trim();
    if (!_anonymous && _nama == null) {
      Toast.show(context, context.tr('form.verifyFirst'), error: true);
      return;
    }
    if (_selectedKat == null || _lokasi.text.trim().isEmpty || _ket.text.trim().isEmpty) {
      Toast.show(context, context.tr('form.completeFields'), error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final urls = await _uploadImages(nis.isEmpty ? 'anon' : nis);
      final id = _anonymous
          ? await _repo.submitAspirasiAnon(
              idKategori: _selectedKat!,
              lokasi: _lokasi.text.trim(),
              keterangan: _ket.text.trim(),
              solusiDiharapkan: _solusi.text.trim().isEmpty ? null : _solusi.text.trim(),
              bukti: urls.isEmpty ? null : urls,
            )
          : await _repo.submitAspirasi(
              nis: nis,
              idKategori: _selectedKat!,
              lokasi: _lokasi.text.trim(),
              keterangan: _ket.text.trim(),
              solusiDiharapkan: _solusi.text.trim().isEmpty ? null : _solusi.text.trim(),
              bukti: urls.isEmpty ? null : urls,
            );
       if (!mounted) return;
      final aspirasi = await _repo.getAspirasiById(id);
      final code = aspirasi?.trackingCode;
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.rLg),
          icon: const Icon(Icons.check_circle_outline, color: AppColors.success, size: 44),
          title: Text(context.tr('common.submittedTitle'), textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.tr('common.keepId')),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: AppRadius.rMd,
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                ),
                child: Text('#$id', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.primary)),
              ),
              if (code != null) ...[
                const SizedBox(height: 12),
                Text(context.tr('common.trackingCode'), style: AppText.muted(context)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.10),
                    borderRadius: AppRadius.rMd,
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(code, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.success, letterSpacing: 1.2)),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        tooltip: context.tr('util.copy'),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: code));
                          Toast.show(context, context.tr('util.copied'));
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: '#$id'));
                    if (mounted) Toast.show(context, context.tr('form.copiedCode'));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(context.tr('form.copyCode')),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 200,
                  child: FilledButton(
                    onPressed: () { Navigator.pop(context); context.go('/app/complaints'); },
                    child: Text(context.tr('form.viewStatus')),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) Toast.show(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      maxWidth: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
           PageHeader(title: context.tr('form.title'), subtitle: context.tr('form.description')),
          _section(context, 1, context.tr('form.identity'), child: _identitySection(context)),
          const SizedBox(height: AppSpacing.lg),
          _section(context, 2, context.tr('form.detail'), child: _detailSection(context)),
          const SizedBox(height: AppSpacing.lg),
          _section(context, 3, context.tr('form.evidenceOptional'), child: _evidenceSection(context)),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded),
              label: Text(_saving ? context.tr('util.loading') : context.tr('form.submit')),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, int step, String title, {required Widget child}) {
    return SectionCard(
      leading: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        child: Text('$step', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
      ),
      title: title,
      child: child,
    );
  }

  Widget _identitySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.05),
            borderRadius: AppRadius.rMd,
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
          ),
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            title: Text(context.tr('form.anonTitle'), style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(context.tr('form.anonSub'), style: TextStyle(fontSize: 12)),
            value: _anonymous,
            onChanged: (v) => setState(() => _anonymous = v),
          ),
        ),
        if (!_anonymous) ...[
          const SizedBox(height: AppSpacing.lg),
          if (_nis.text.isEmpty)
            TextField(
              controller: _nis,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'NIS',
                hintText: context.tr('form.enterNis'),
                prefixIcon: const Icon(Icons.badge_outlined),
                errorText: _nisError,
                suffixIcon: _verifying
                    ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
                    : IconButton(
                        icon: const Icon(Icons.check_circle_outline, color: AppColors.primary),
                        tooltip: context.tr('form.verifyNis'),
                        onPressed: _verifyNis,
                      ),
              ),
              onSubmitted: (_) => _verifyNis(),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: AppRadius.rMd,
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.verified_user_outlined, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text('${context.tr('form.as')}: ${_nama ?? '-'} (NIS: ${_nis.text})',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary))),
              ]),
            ),
          if (_nama != null && _nis.text.isEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.08),
                borderRadius: AppRadius.rMd,
                border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.check_circle, size: 18, color: AppColors.success),
                const SizedBox(width: 8),
                Expanded(child: Text('${_nama ?? '-'} - ${context.tr('reg.kelas')}: ${_kelas ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.success))),
              ]),
            ),
          ],
        ],
      ],
    );
  }

  Widget _detailSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('form.categoryLabel'), style: AppText.muted(context, base: Theme.of(context).textTheme.labelLarge)),
        const SizedBox(height: 10),
        if (_kats.isEmpty)
          const LoadingSkeleton(lines: 2, height: 32)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kats.map((k) {
              final sel = _selectedKat == k.id;
              return ChoiceChip(
                label: Text(k.ket),
                selected: sel,
                selectedColor: AppColors.primary.withValues(alpha: 0.15),
                labelStyle: TextStyle(
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                  color: sel ? AppColors.primary : null,
                ),
                onSelected: (_) => setState(() {
                  _selectedKat = k.id;
                  _onKetChanged();
                }),
              );
            }).toList(),
          ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: _lokasi,
          decoration: InputDecoration(labelText: context.tr('form.locationLabel'), hintText: context.tr('form.locationHint'), prefixIcon: const Icon(Icons.place_outlined)),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: _ket,
          maxLines: 4,
        decoration: InputDecoration(
          labelText: context.tr('form.remarkLabel'),
          hintText: context.tr('form.descPlaceholder'),
            prefixIcon: Icon(Icons.description_outlined),
          ),
        ),
        if (_similar.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.08),
              borderRadius: AppRadius.rMd,
              border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.info_outline, size: 16, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Text(context.tr('common.similar'), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.warning)),
                ]),
                const SizedBox(height: 6),
                  for (final s in _similar)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text('• ${s['tracking_code']} — ${context.l10n.statusLabel(s['status'] as String? ?? '')}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                const SizedBox(height: 6),
                Text(context.tr('common.submitAnyway'), style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: _solusi,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: context.tr('form.expectedLabel'),
            hintText: context.tr('form.expectedPlaceholder'),
            prefixIcon: const Icon(Icons.lightbulb_outline),
          ),
        ),
      ],
    );
  }

  Widget _evidenceSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('form.maxPhotos'), style: AppText.muted(context, base: Theme.of(context).textTheme.bodySmall)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ..._images.asMap().entries.map((e) {
              final i = e.key;
              final img = e.value;
              return Stack(
                children: [
                  FutureBuilder<Uint8List>(
                    future: img.readAsBytes(),
                    builder: (_, snap) => ClipRRect(
                      borderRadius: AppRadius.rMd,
                      child: snap.hasData
                          ? Image.memory(snap.data!, width: 88, height: 88, fit: BoxFit.cover)
                          : Container(
                              width: 88,
                              height: 88,
                              color: Theme.of(context).colorScheme.surfaceContainerHighest,
                              child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                            ),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Tooltip(
                      message: context.tr('form.removePhoto'),
                      child: InkWell(
                        onTap: () => setState(() => _images.removeAt(i)),
                        borderRadius: AppRadius.rPill,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
            OutlinedButton.icon(
              onPressed: _pickImages,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(context.tr('form.addPhoto')),
              style: OutlinedButton.styleFrom(fixedSize: const Size(150, 88)),
            ),
          ],
        ),
      ],
    );
  }
}
