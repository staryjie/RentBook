/// 室友与分摊规则 —— 原型 s-roommates / sh-addroommate 的 Flutter 实现。
///
/// 口径（API_CONTRACT.tmp.md §8）：水/电两类规则各自独立，perHead/ratio/fixed
/// 三选一；ratio 存 0~1，fixed 存「分」。整租不展示室友与规则，也不生成分摊。
/// 规则保存后不做历史账单回溯，generateBill 时自动按当前规则写新的分摊快照。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../data/app_database.dart';
import '../../providers/providers.dart';

class RoommatesPage extends ConsumerStatefulWidget {
  const RoommatesPage({required this.contractId, super.key});

  final int contractId;

  @override
  ConsumerState<RoommatesPage> createState() => _RoommatesPageState();
}

class _RoommatesPageState extends ConsumerState<RoommatesPage> {
  late final Stream<List<Roommate>> _roommatesStream;

  RentMode _mode = RentMode.shared;
  bool _modeLoading = true;
  bool _switchingMode = false;

  List<SplitRule> _rules = const [];
  bool _rulesLoading = true;

  @override
  void initState() {
    super.initState();
    _roommatesStream =
        ref.read(contractRepositoryProvider).watchRoommates(widget.contractId);
    _loadMode();
    _loadRules();
  }

  /// 直接读合同行的 rentMode（domain.Contract 是否暴露该字段由主 agent 决定，
  /// UI 只依赖 Contracts 表列，避免对领域模型形状做假设）。
  Future<void> _loadMode() async {
    final db = ref.read(appDatabaseProvider);
    final row = await (db.select(db.contracts)
          ..where((t) => t.id.equals(widget.contractId)))
        .getSingleOrNull();
    if (!mounted) return;
    setState(() {
      _mode = row?.rentMode ?? RentMode.shared;
      _modeLoading = false;
    });
  }

  Future<void> _loadRules() async {
    try {
      final rules = await ref
          .read(contractRepositoryProvider)
          .splitRules(widget.contractId);
      if (!mounted) return;
      setState(() {
        _rules = rules;
        _rulesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _rulesLoading = false);
    }
  }

  Future<void> _setMode(RentMode mode) async {
    if (mode == _mode || _switchingMode) return;
    final previous = _mode;
    setState(() {
      _mode = mode;
      _switchingMode = true;
    });
    try {
      await ref
          .read(contractRepositoryProvider)
          .setRentMode(widget.contractId, mode);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(mode == RentMode.whole
              ? '已切换为整租 · 不启用分摊'
              : '已切换为合租 · 可添加室友并配置规则'),
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _mode = previous);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('切换租房方式失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _switchingMode = false);
    }
  }

  SplitRule? _ruleFor(int roommateId, SplitKind kind) {
    for (var i = _rules.length - 1; i >= 0; i--) {
      final r = _rules[i];
      if (r.roommateId == roommateId && r.kind == kind) return r;
    }
    return null;
  }

  Future<void> _upsert(
    int roommateId,
    SplitKind kind,
    SplitMode mode, {
    double? ratio,
    int? fixedCents,
  }) async {
    try {
      await ref.read(contractRepositoryProvider).upsertSplitRule(
            contractId: widget.contractId,
            roommateId: roommateId,
            kind: kind,
            mode: mode,
            ratio: ratio,
            fixedCents: fixedCents,
          );
      await _loadRules();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('分摊规则已保存 · 后续账单生成时自动生效')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存规则失败：$e')),
        );
      }
    }
  }

  /// 弹窗输入一个数字；ratio 传 0~100，fixed 传元。
  Future<double?> _promptNumber({
    required String title,
    required String label,
    required String hint,
    required double min,
    required double max,
  }) {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    return showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: label, hintText: hint),
            validator: (v) {
              final value = double.tryParse((v ?? '').trim());
              if (value == null || value < min || value > max) {
                return '请输入 $min ~ $max 的数字';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, double.parse(controller.text.trim()));
            },
            child: const Text('保存'),
          ),
        ],
      ),
    ).then((value) {
      controller.dispose();
      return value;
    });
  }

  Future<void> _onModeSelected(
    Roommate roommate,
    SplitKind kind,
    SplitMode mode,
  ) async {
    if (mode == SplitMode.perHead) {
      await _upsert(roommate.id, kind, mode);
      return;
    }
    if (mode == SplitMode.ratio) {
      final value = await _promptNumber(
        title: '固定比例 · ${_kindLabel(kind)}',
        label: '比例（%）',
        hint: '如：50 表示 50%',
        min: 0,
        max: 100,
      );
      if (value == null) return;
      await _upsert(roommate.id, kind, mode, ratio: value / 100);
      return;
    }
    final yuan = await _promptNumber(
      title: '固定金额 · ${_kindLabel(kind)}',
      label: '金额（元）',
      hint: '如：30',
      min: 0,
      max: 1000000,
    );
    if (yuan == null) return;
    await _upsert(
      roommate.id,
      kind,
      mode,
      fixedCents: (yuan * 100).round(),
    );
  }

  String _kindLabel(SplitKind kind) => switch (kind) {
        SplitKind.water => '水费',
        SplitKind.electricity => '电费',
      };

  String _modeLabel(SplitMode mode) => switch (mode) {
        SplitMode.perHead => '人头均摊',
        SplitMode.ratio => '固定比例',
        SplitMode.fixed => '固定金额',
      };

  Widget _ruleChip(Roommate roommate, SplitKind kind, SplitMode mode) {
    final rule = _ruleFor(roommate.id, kind);
    final selected = rule?.mode == mode;
    final label = switch (mode) {
      SplitMode.perHead => '人头均摊',
      SplitMode.ratio => rule != null && rule.mode == SplitMode.ratio
          ? '固定比例 ${((rule.ratio ?? 0) * 100).round()}%'
          : '固定比例',
      SplitMode.fixed => rule != null && rule.mode == SplitMode.fixed
          ? '固定金额 ${formatCents(rule.fixedCents ?? 0)}'
          : '固定金额',
    };
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => _onModeSelected(roommate, kind, mode),
    );
  }

  Widget _ruleRow(Roommate roommate, SplitKind kind) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_kindLabel(kind)}规则',
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            children: [
              for (final mode in SplitMode.values)
                _ruleChip(roommate, kind, mode),
            ],
          ),
        ],
      ),
    );
  }

  /// 每种 kind 单独校验：仅当所有室友该项均为 ratio 时检查合计是否 100%。
  Widget _validationCards(List<Roommate> roommates) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final kind in SplitKind.values)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _validationLine(kind, roommates, scheme),
          ),
        const SizedBox(height: 4),
        const Text(
          '规则变更不回溯历史账单；生成账单时自动按当前规则写入新快照，无需手动重排。',
          style: TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
        ),
      ],
    );
  }

  Widget _validationLine(
    SplitKind kind,
    List<Roommate> roommates,
    ColorScheme scheme,
  ) {
    final label = _kindLabel(kind);
    final rules = <SplitRule>[];
    for (final roommate in roommates) {
      final rule = _ruleFor(roommate.id, kind);
      if (rule != null) rules.add(rule);
    }
    final allRatio = roommates.isNotEmpty &&
        rules.length == roommates.length &&
        rules.every((r) => r.mode == SplitMode.ratio);

    if (!allRatio) {
      final missing = rules.length < roommates.length;
      return Text(
        'ⓘ $label：${missing ? '尚有室友未配置该规则' : '当前包含人头均摊/固定金额'}，不校验比例合计',
        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      );
    }

    final percent =
        rules.fold<double>(0, (sum, r) => sum + (r.ratio ?? 0) * 100).round();
    final ok = percent == 100;
    return Text(
      '${ok ? '✓' : '⚠'} $label比例合计 $percent% · ${ok ? '校验通过' : '请调整'}',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: ok ? Colors.green.shade700 : Colors.orange.shade800,
      ),
    );
  }

  void _showAddRoommateSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddRoommateSheet(
        onAdd: (name, note) async {
          await ref.read(contractRepositoryProvider).addRoommate(
                contractId: widget.contractId,
                name: name,
                note: note,
              );
        },
        onDemo: _loadDemoRoommates,
      ),
    );
  }

  /// 原型演示用假名（非真实姓名），每人配置水/电「人头均摊」。
  Future<bool> _loadDemoRoommates() async {
    const demoNames = ['演示甲', '演示乙', '演示丙'];
    try {
      final repo = ref.read(contractRepositoryProvider);
      final existing = await _roommatesStream.first;
      final existingNames = existing.map((r) => r.name).toSet();
      var added = 0;
      for (final name in demoNames) {
        if (existingNames.contains(name)) continue;
        final id = await repo.addRoommate(
          contractId: widget.contractId,
          name: name,
          note: '原型演示假名',
        );
        for (final kind in SplitKind.values) {
          await repo.upsertSplitRule(
            contractId: widget.contractId,
            roommateId: id,
            kind: kind,
            mode: SplitMode.perHead,
          );
        }
        added++;
      }
      await _loadRules();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              added == 0 ? '演示室友已存在，无需重复添加' : '已载入 $added 位演示室友（假名）· 水电均按人头均摊'),
        ));
      }
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('载入演示室友失败：$e')),
        );
      }
      return false;
    }
  }

  Future<void> _removeRoommate(Roommate roommate) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('移除室友'),
        content: Text('移除「${roommate.name}」会同时清除其分摊规则；历史账单不受影响。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('移除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(contractRepositoryProvider).removeRoommate(roommate.id);
      await _loadRules();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('移除失败：$e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('室友与分摊规则')),
      body: _modeLoading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('租房方式',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('👥 合租'),
                                selected: _mode == RentMode.shared,
                                onSelected: _switchingMode
                                    ? null
                                    : (_) => _setMode(RentMode.shared),
                              ),
                              ChoiceChip(
                                label: const Text('🏠 整租'),
                                selected: _mode == RentMode.whole,
                                onSelected: _switchingMode
                                    ? null
                                    : (_) => _setMode(RentMode.whole),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '整租 = 无室友、不分摊；合租分摊只影响「我的应付」，不改账单总额。',
                            style: TextStyle(
                                fontSize: 11, color: Color(0xFF8E8E93)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _mode == RentMode.whole
                      ? _wholeEmpty(scheme)
                      : StreamBuilder<List<Roommate>>(
                          stream: _roommatesStream,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(
                                  child: Text('室友列表加载失败：${snapshot.error}'));
                            }
                            if (!snapshot.hasData) {
                              return const Center(
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2));
                            }
                            final roommates = snapshot.data!;
                            if (roommates.isEmpty) {
                              return _sharedEmpty();
                            }
                            return _roommateList(roommates, scheme);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _wholeEmpty(ColorScheme scheme) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Column(
                children: [
                  const Text('🏠', style: TextStyle(fontSize: 34)),
                  const SizedBox(height: 8),
                  const Text('自己整租 · 不启用分摊',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    '账单全额计入个人支出，统计与图表不受影响\n'
                    '之后若转为合租，可随时回来添加室友',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                        height: 1.7),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _sharedEmpty() => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Column(
                children: [
                  const Text('👥', style: TextStyle(fontSize: 34)),
                  const SizedBox(height: 8),
                  const Text('还没有室友',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text(
                    '合租请手动添加室友，再为每人配置水 / 电分摊规则\n'
                    '分摊只影响「我的应付」，不改账单总额',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, color: Color(0xFF8E8E93), height: 1.7),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _showAddRoommateSheet,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('＋ 添加室友'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _loadDemoRoommates,
                    child: const Text('载入演示室友（假名）'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _roommateList(List<Roommate> roommates, ColorScheme scheme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          '每个室友的水费 / 电费规则独立配置：人头均摊 / 固定比例 / 固定金额',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        for (final roommate in roommates)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: scheme.primary.withOpacity(0.12),
                        child: Text(
                          roommate.name.characters.first.toUpperCase(),
                          style: TextStyle(fontSize: 13, color: scheme.primary),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(roommate.name,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w700)),
                            if (roommate.note != null &&
                                roommate.note!.trim().isNotEmpty)
                              Text(roommate.note!,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _removeRoommate(roommate),
                        style:
                            TextButton.styleFrom(foregroundColor: scheme.error),
                        child: const Text('删除'),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  _ruleRow(roommate, SplitKind.water),
                  _ruleRow(roommate, SplitKind.electricity),
                ],
              ),
            ),
          ),
        if (_rulesLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
                child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))),
          ),
        _validationCards(roommates),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showAddRoommateSheet,
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: const Text('＋ 添加室友'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: _loadDemoRoommates,
                child: const Text('载入演示室友（假名）'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============ 添加室友弹窗（原型 sh-addroommate） ============

class _AddRoommateSheet extends StatefulWidget {
  const _AddRoommateSheet({
    required this.onAdd,
    required this.onDemo,
  });

  final Future<void> Function(String name, String? note) onAdd;
  final Future<bool> Function() onDemo;

  @override
  State<_AddRoommateSheet> createState() => _AddRoommateSheetState();
}

class _AddRoommateSheetState extends State<_AddRoommateSheet> {
  final _name = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    await widget.onAdd(name, note);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('添加室友',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('合租请根据实际情况手动添加；添加后可单独配置水 / 电分摊规则。',
              style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: '姓名 / 称呼',
              hintText: '如：小林',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            decoration: const InputDecoration(
              labelText: '备注（可选）',
              hintText: '如：主卧 · 2026-09 入住',
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _save, child: const Text('添加')),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () async {
                final ok = await widget.onDemo();
                if (ok && mounted) Navigator.pop(context);
              },
              child: const Text('载入演示室友（原型演示用假名）'),
            ),
          ),
        ],
      ),
    );
  }
}
