/// 合同编辑 —— 分步表单（M1：单页合并版，分步交互 M2 细化）
///
/// 对应原型 s-cedit：① 基础信息 → ② 价格 → ③ 固定项 → ④ 分摊 → ⑤ 附件；
/// M1 先落「基础信息 + 价格」字段并写库，固定项/分摊/附件在 M2/M3 接入。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import '../../core/money.dart';
import '../../data/app_database.dart';
import '../../providers/providers.dart';

/// 合同编辑页（/contracts/new）
class ContractEditPage extends ConsumerStatefulWidget {
  const ContractEditPage({super.key});

  @override
  ConsumerState<ContractEditPage> createState() => _ContractEditPageState();
}

class _ContractEditPageState extends ConsumerState<ContractEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _address = TextEditingController();
  final _rent = TextEditingController();
  final _water = TextEditingController(text: '5.5');
  final _elec = TextEditingController(text: '1.2');
  final _deposit = TextEditingController();
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 365));
  int _paymentDay = 15;
  bool _saving = false;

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
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final rentCents = yuanToCents(_rent.text) ?? 0;
      final contractId = await db.createContract(ContractsCompanion.insert(
        title: _title.text.trim(),
        address: Value(_address.text.trim().isEmpty ? null : _address.text.trim()),
        monthlyRentCents: rentCents,
        startDate: _startDate,
        endDate: _endDate,
        paymentDay: Value(_paymentDay),
        depositCents: Value(yuanToCents(_deposit.text) ?? 0),
        status: ContractDbStatus.active,
      ));
      // 价格史：与合同同时落库（调价不回溯的起点记录）
      await db.into(db.priceHistory).insert(PriceHistoryCompanion.insert(
            contractId: contractId,
            monthlyRentCents: rentCents,
            waterUnitPrice: double.tryParse(_water.text) ?? 5.5,
            elecUnitPrice: double.tryParse(_elec.text) ?? 1.2,
            effectiveFrom: _startDate,
          ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('合同已创建')),
        );
        context.go('/home');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('创建合同')),
        body: Form(
          key: _formKey,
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
              _PaymentDayPicker(
                value: _paymentDay,
                onChanged: (d) => setState(() => _paymentDay = d),
              ),
              const _Section('② 价格'),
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
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? '保存中…' : '保存合同'),
              ),
            ],
          ),
        ),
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
  const _DateField({required this.label, required this.date, required this.onTap});

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(labelText: label),
          child: Text('${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'),
        ),
      );
}

class _PaymentDayPicker extends StatelessWidget {
  const _PaymentDayPicker({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: const InputDecoration(labelText: '交租日（每月）'),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final d in const [1, 5, 10, 15, 20, 25, 28])
              ChoiceChip(
                label: Text('$d 号'),
                selected: value == d,
                onSelected: (_) => onChanged(d),
              ),
          ],
        ),
      );
}
