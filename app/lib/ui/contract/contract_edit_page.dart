/// 合同编辑 —— 原型 s-cedit 的四步表单。
///
/// ① 基础信息（含月租/押金/交租日）→ ② 价格 → ③ 固定费用项 → ④ 室友与分摊；
/// 固定项在编辑态就地启用/停用/设金额，室友页通过路由跳转，新建态先保存合同。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import '../../core/money.dart';
import '../../core/notification_service.dart';
import '../../data/app_database.dart';
import '../../data/reminder_repository.dart';
import '../../domain/period_mode.dart';
import '../../providers/providers.dart';
import 'payment_day_picker.dart';

/// 合同编辑页（/contracts/new 新建 · /contracts/:id/edit 编辑）
class ContractEditPage extends ConsumerStatefulWidget {
  const ContractEditPage({this.contractId, super.key});

  /// 为空 = 新建；非空 = 编辑现有合同（回填 + 局部更新）
  final int? contractId;

  @override
  ConsumerState<ContractEditPage> createState() => _ContractEditPageState();
}

class _ContractEditPageState extends ConsumerState<ContractEditPage> {
  final _basicFormKey = GlobalKey<FormState>();
  final _priceFormKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _address = TextEditingController();
  final _rent = TextEditingController();
  final _water = TextEditingController(text: '5.5');
  final _elec = TextEditingController(text: '1.2');
  final _deposit = TextEditingController();
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 365));
  int _paymentDay = 15;
  int _originalPaymentDay = 15;
  PeriodMode _periodMode = PeriodMode.anniversary;
  int _step = 0;
  List<FixedFee> _fees = const [];
  bool _feesLoading = false;
  bool _saving = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.contractId != null) {
      _loadContract();
      _loadFees();
    }
  }

  /// 编辑模式：回填合同基础信息与当前单价
  Future<void> _loadContract() async {
    setState(() => _loading = true);
    final db = ref.read(appDatabaseProvider);
    final c = await db.getContract(widget.contractId!);
    final price = await ref
        .read(contractRepositoryProvider)
        .currentPrice(widget.contractId!);
    if (c == null || !mounted) return;
    setState(() {
      _title.text = c.title;
      _address.text = c.address;
      _rent.text = (c.monthlyRentCents / 100).toString();
      _deposit.text = (c.depositCents / 100).toString();
      _startDate = c.startDate;
      _endDate = c.endDate;
      _paymentDay = c.paymentDay;
      _originalPaymentDay = c.paymentDay;
      _periodMode = c.periodMode;
      if (price != null) {
        _water.text = price.waterUnitPrice.toString();
        _elec.text = price.elecUnitPrice.toString();
      }
      _loading = false;
    });
  }

  /// 编辑态：读取全部固定项（含已停用），供就地启用/停用/改金额。
  Future<void> _loadFees() async {
    final id = widget.contractId;
    if (id == null) return;
    setState(() => _feesLoading = true);
    try {
      final fees = await ref.read(contractRepositoryProvider).allFees(id);
      if (mounted) setState(() => _fees = fees);
    } catch (_) {
      if (mounted) setState(() => _fees = const []);
    } finally {
      if (mounted) setState(() => _feesLoading = false);
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _address, _rent, _water, _elec, _deposit]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() => isStart ? _startDate = picked : _endDate = picked);
    }
  }

  Future<void> _save() async {
    final basicOk = _basicFormKey.currentState?.validate() ?? false;
    final priceOk = _priceFormKey.currentState?.validate() ?? false;
    if (!basicOk || !priceOk) {
      // 跳回第一个有问题的步骤，避免「保存没反应」。
      setState(() => _step = basicOk ? 1 : 0);
      return;
    }
    setState(() => _saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final rentCents = yuanToCents(_rent.text) ?? 0;
      final depositCents = yuanToCents(_deposit.text) ?? 0;
      final waterPrice = double.tryParse(_water.text) ?? 5.5;
      final elecPrice = double.tryParse(_elec.text) ?? 1.2;

      if (widget.contractId == null) {
        // ---- 新建 ----（F-02：唯一进行中合同校验 + 合同/价格史事务落库在仓库层）
        try {
          await ref.read(contractRepositoryProvider).createContract(
                title: _title.text.trim(),
                address: _address.text.trim().isEmpty
                    ? null
                    : _address.text.trim(),
                monthlyRentCents: rentCents,
                startDate: _startDate,
                endDate: _endDate,
                paymentDay: _paymentDay,
                periodMode: _periodMode,
                depositCents: depositCents,
                waterUnitPrice: waterPrice,
                elecUnitPrice: elecPrice,
              );
        } on ArgumentError catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(e.message.toString())));
          }
          return;
        }
      } else {
        // ---- 编辑：基础信息局部更新 + 价格变更走 changePrice（自下期生效） ----
        final id = widget.contractId!;
        await db.updateContract(ContractsCompanion(
          id: Value(id),
          title: Value(_title.text.trim()),
          address:
              Value(_address.text.trim().isEmpty ? null : _address.text.trim()),
          startDate: Value(_startDate),
          endDate: Value(_endDate),
          depositCents: Value(depositCents),
        ));
        final next =
            await ref.read(contractRepositoryProvider).nextPeriodStart(id);
        // 交租日与价格同口径：自下一账期生效，历史账单不回溯。
        if (_paymentDay != _originalPaymentDay) {
          await ref.read(contractRepositoryProvider).changePaymentDay(
                contractId: id,
                paymentDay: _paymentDay,
                effectiveFrom: next,
              );
          _originalPaymentDay = _paymentDay;
        }
        await ref.read(contractRepositoryProvider).changePrice(
              contractId: id,
              rentCents: rentCents,
              waterUnitPrice: waterPrice,
              elecUnitPrice: elecPrice,
              effectiveFrom: next,
            );
      }
      // 合同新建/改租期/改交租日后，账期与交租日已变，必须重排提醒，
      // 否则已结束合同仍提醒、改期后仍按旧日期提醒。
      final granted = await NotificationService.instance.hasPermission();
      await rescheduleReminders(
        db: db,
        billing: ref.read(billingRepositoryProvider),
        reminder: ref.read(reminderRepositoryProvider),
        granted: granted,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(widget.contractId == null ? '合同已创建' : '合同已保存（价格自下期生效）')),
        );
        // 编辑已有合同：返回来源（通常是合同详情）并让刷新逻辑重新读取价格。
        // 新建合同：无来源可返回，回首页。
        if (widget.contractId != null && context.canPop()) {
          context.pop(true);
        } else {
          context.go('/home');
        }
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.contractId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? '编辑合同' : '创建合同'),
        // 显式返回键：编辑页是根级路由（不在 Tab 壳内），某些入口下
        // automaticallyImplyLeading 不生成返回箭头；右滑若无栈会直接退出 App。
        // 有栈就 pop，无栈退回首页，保证永远有退路。
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '返回',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : Column(
              children: [
                _StepIndicator(current: _step),
                Expanded(
                  child: IndexedStack(
                    index: _step,
                    children: [
                      _basicStep(),
                      _priceStep(),
                      _fixedFeesStep(),
                      _roommatesStep(),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _step == 0 ? null : _prevStep,
                  child: const Text('上一步'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _step == 3 ? null : _nextStep,
                  child: const Text('下一步'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? '保存中…' : '保存'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _prevStep() {
    if (_step > 0) setState(() => _step--);
  }

  void _nextStep() {
    if (_step == 0 && !_basicFormKey.currentState!.validate()) return;
    if (_step == 1 && !_priceFormKey.currentState!.validate()) return;
    if (_step < 3) setState(() => _step++);
  }

  // ============ ① 基础信息 ============

  Widget _basicStep() => Form(
        key: _basicFormKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _Section('① 基础信息'),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                  labelText: '合同名称', hintText: '如：XX公寓 8 楼 801'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '请填写合同名称' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(
                  labelText: '地址（可选）', hintText: '详细地址，仅本机保存'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _DateField(
                  label: '租期开始',
                  date: _startDate,
                  onTap: () => _pickDate(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DateField(
                  label: '租期结束',
                  date: _endDate,
                  onTap: () => _pickDate(false),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _rent,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: '月租金（元）', hintText: '2600'),
                  validator: (v) =>
                      yuanToCents(v ?? '') == null ? '请填写数字' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _deposit,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: '押金（元，可选）', hintText: '5200'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _periodModeField(),
            const SizedBox(height: 12),
            _PaymentDayPicker(
              value: _paymentDay,
              onChanged: (d) => setState(() => _paymentDay = d),
            ),
          ],
        ),
      );

  // ============ ② 价格 ============

  /// 账期口径：新建可选；编辑态只读展示，避免切换口径造成已生成账期/账单口径不一致
  Widget _periodModeField() {
    if (widget.contractId != null) {
      return InputDecorator(
        decoration: const InputDecoration(
          labelText: '账期口径',
          helperText: '编辑合同不修改口径，历史账期与账单保持原口径',
        ),
        child: Text(_periodMode.label),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('账期口径',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SegmentedButton<PeriodMode>(
          segments: const [
            ButtonSegment(
              value: PeriodMode.anniversary,
              label: Text('起租日推算'),
            ),
            ButtonSegment(
              value: PeriodMode.calendar,
              label: Text('自然月折算'),
            ),
          ],
          selected: {_periodMode},
          onSelectionChanged: (selection) {
            setState(() => _periodMode = selection.first);
          },
        ),
        const SizedBox(height: 6),
        Text(_periodMode.hint,
            style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93))),
      ],
    );
  }

  Widget _priceStep() => Form(
        key: _priceFormKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _Section('② 价格'),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _water,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: '水单价（元/m³）', hintText: '5.5'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _elec,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: '电单价（元/kWh）', hintText: '1.2'),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            const Text(
              '💡 改价从下一账期生效，历史账单不回溯（price_history 留痕）',
              style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
            ),
          ],
        ),
      );

  // ============ ③ 固定费用项 ============

  FixedFee? _activeFee(String name) {
    for (final fee in _fees) {
      if (fee.name == name && fee.active) return fee;
    }
    return null;
  }

  Widget _fixedFeesStep() {
    if (widget.contractId == null) {
      return _saveFirstHint('请先保存合同，再启用固定费用项。');
    }
    if (_feesLoading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    final scheme = Theme.of(context).colorScheme;
    final cleaning = _activeFee('清洁费');
    final property = _activeFee('物业费');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _Section('③ 固定费用项（可选）'),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              _feeRow(
                emoji: '🧹',
                name: '清洁费',
                fee: cleaning,
                scheme: scheme,
                onEnable: () => _showFeeSheet(presetName: '清洁费'),
              ),
              const Divider(height: 1),
              _feeRow(
                emoji: '🏢',
                name: '物业费',
                fee: property,
                scheme: scheme,
                onEnable: () => _showFeeSheet(presetName: '物业费'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Text('✏️', style: TextStyle(fontSize: 20)),
                title: const Text('＋ 添加其他固定项', style: TextStyle(fontSize: 14)),
                onTap: () => _showFeeSheet(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '💡 清洁费 / 物业费为常用预设，逻辑相同：跟合同走、启用才计费、金额自定，改金额自下期生效。',
          style: TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
        ),
      ],
    );
  }

  Widget _feeRow({
    required String emoji,
    required String name,
    required FixedFee? fee,
    required ColorScheme scheme,
    required VoidCallback onEnable,
  }) =>
      ListTile(
        leading: Text(emoji, style: const TextStyle(fontSize: 20)),
        title: Text(name, style: const TextStyle(fontSize: 14)),
        subtitle: Text(
          fee == null ? '未启用' : '${formatCents(fee.amountCents)}/月 · ✓ 已启用',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        trailing: fee == null
            ? TextButton(onPressed: onEnable, child: const Text('＋ 启用并设金额'))
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(onPressed: onEnable, child: const Text('改金额')),
                  TextButton(
                    onPressed: () => _deactivateFee(fee),
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                    child: const Text('删除'),
                  ),
                ],
              ),
      );

  Future<void> _deactivateFee(FixedFee fee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('停用固定项'),
        content: Text('「${fee.name}」自下一账期起不再计费，历史账单保持不变。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('停用'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(contractRepositoryProvider).deactivateFee(fee.id);
    await _loadFees();
  }

  void _showFeeSheet({String? presetName}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FeeSheet(
        presetName: presetName,
        onSave: (name, amountCents) async {
          final id = widget.contractId;
          if (id == null) return;
          final repo = ref.read(contractRepositoryProvider);
          final effective = await repo.nextPeriodStart(id);
          await repo.addFee(
            contractId: id,
            name: name,
            amountCents: amountCents,
            effectiveFrom: effective,
          );
          await _loadFees();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('$name 已设置：${formatCents(amountCents)}/月 · 自下期生效'),
            ));
          }
        },
      ),
    );
  }

  // ============ ④ 室友与分摊 ============

  Widget _roommatesStep() {
    if (widget.contractId == null) {
      return _saveFirstHint('请先保存合同，再添加室友并配置分摊规则。');
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _Section('④ 室友与分摊'),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const Text('👥', style: TextStyle(fontSize: 20)),
            title: const Text('管理室友与分摊规则', style: TextStyle(fontSize: 14)),
            subtitle:
                const Text('合租时启用，整租无需添加', style: TextStyle(fontSize: 12)),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () =>
                context.push('/contracts/${widget.contractId}/roommates'),
          ),
        ),
      ],
    );
  }

  Widget _saveFirstHint(String text) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Section('请先保存合同'),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(text,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 13, color: Color(0xFF8E8E93))),
            ),
          ),
        ],
      );
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2F6FE8),
          ),
        ),
      );
}

class _DateField extends StatelessWidget {
  const _DateField(
      {required this.label, required this.date, required this.onTap});

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(labelText: label),
          child: Text(
              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'),
        ),
      );
}

class _PaymentDayPicker extends StatelessWidget {
  const _PaymentDayPicker({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) =>
      PaymentDayPicker(value: value, onChanged: onChanged);
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.current});

  final int current;
  static const labels = ['基础信息', '价格', '固定费用项', '室友与分摊'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      color: scheme.surface,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          i == current
                              ? scheme.primary
                              : scheme.surfaceContainerHighest,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: i == current
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: i == current
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FeeSheet extends StatefulWidget {
  const _FeeSheet({required this.onSave, this.presetName});

  final String? presetName;
  final Future<void> Function(String name, int amountCents) onSave;

  @override
  State<_FeeSheet> createState() => _FeeSheetState();
}

class _FeeSheetState extends State<_FeeSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    final name = (widget.presetName ?? _nameController.text).trim();
    final cents = yuanToCents(_amountController.text.trim());
    if (name.isEmpty) {
      _showError('请填写固定项名称');
      return;
    }
    if (cents == null || cents <= 0) {
      _showError('金额需大于 0 且为有效数字');
      return;
    }
    await widget.onSave(name, cents);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.presetName == null
                ? '添加其他固定项'
                : '设置「${widget.presetName}」金额',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (widget.presetName == null)
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: '固定项名称',
                hintText: '如：网络费',
              ),
            ),
          if (widget.presetName == null) const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: '每月金额（元）',
              hintText: '30',
            ),
            onSubmitted: (_) {
              _submit();
            },
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _submit,
            child: const Text('启用（自下期生效）'),
          ),
        ],
      ),
    );
  }
}
