import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/tokens.dart';
import '../../core/errors.dart';
import '../../data/repositories/repositories.dart';
import '../../data/models/models.dart';
import '../../features/auth/auth_provider.dart';
import '../../shared/widgets/components.dart';

class PetugasKategoriPage extends StatefulWidget {
  const PetugasKategoriPage({super.key});
  @override
  State<PetugasKategoriPage> createState() => _PetugasKategoriPageState();
}

class _PetugasKategoriPageState extends State<PetugasKategoriPage> {
  final _authRepo = AuthRepository();
  final _katRepo = KategoriRepository();
  List<Kategori> _kats = [];
  final Set<int> _selected = {};
  bool _loading = true;
  bool _saving = false;
  bool _allowMulti = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final profile = context.read<AuthProvider>().profile;
      _allowMulti = profile?['allow_multi_kategori'] == true;
      final kats = await _katRepo.list();
      final selected = await _authRepo.getPetugasKategori();
      if (mounted) {
        setState(() {
          _kats = kats;
          _selected
            ..clear()
            ..addAll(selected.map((k) => k.id));
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _authRepo.setPetugasKategori(_selected.toList());
      if (mounted) Toast.show(context, 'Kategori tersimpan');
    } catch (e) {
      if (mounted) Toast.show(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Kategori Saya',
            subtitle: _allowMulti
                ? 'Pilih satu atau beberapa kategori yang Anda tangani'
                : 'Pilih satu kategori yang Anda tangani',
            actions: [
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_rounded),
                label: Text(context.tr('util.save')),
              ),
            ],
          ),
          if (!_allowMulti)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Text(
                'Akun Anda hanya diizinkan menangani satu kategori. Minta admin mengaktifkan multi-kategori jika diperlukan.',
                style: AppText.muted(context),
              ),
            ),
          if (_loading)
            const SectionCard(child: LoadingSkeleton(lines: 6, height: 40))
          else if (_kats.isEmpty)
            SectionCard(child: EmptyState(title: context.tr('kat.empty'), icon: Icons.category_outlined))
          else
            SectionCard(
              child: Column(
                children: _kats.map((k) {
                  final checked = _selected.contains(k.id);
                  return CheckboxListTile(
                    value: checked,
                    title: Text(k.ket),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          if (!_allowMulti) _selected.clear();
                          _selected.add(k.id);
                        } else {
                          _selected.remove(k.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}