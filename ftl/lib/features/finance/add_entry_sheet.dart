import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/finance_entry.dart';
import '../../providers/finance_provider.dart';

class AddEntrySheet extends ConsumerStatefulWidget {
  const AddEntrySheet({super.key});

  @override
  ConsumerState<AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends ConsumerState<AddEntrySheet> {
  final _description = TextEditingController();
  final _amount = TextEditingController();
  final _category = TextEditingController();
  FinanceType _type = FinanceType.expense;
  DateTime _date = DateTime.now();
  bool _saving = false;

  static const _defaultCategories = [
    'Food',
    'Transport',
    'Bills',
    'Shopping',
    'Health',
    'Salary',
    'Freelance',
    'Other',
  ];

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    _category.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final repo = ref.read(financeRepositoryProvider);
    if (repo == null) return;

    final desc = _description.text.trim();
    final amountStr = _amount.text.trim();
    final cat = _category.text.trim();
    if (desc.isEmpty || amountStr.isEmpty) return;

    final amount = double.tryParse(amountStr);
    if (amount == null || amount <= 0) return;

    setState(() => _saving = true);
    try {
      await repo.createEntry(
        type: _type,
        amount: amount,
        category: cat.isEmpty ? 'Other' : cat,
        description: desc,
        date: _date,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: cs.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('New entry', style: tt.headlineSmall),
          const SizedBox(height: 20),
          SegmentedButton<FinanceType>(
            segments: const [
              ButtonSegment(value: FinanceType.expense, label: Text('Expense')),
              ButtonSegment(value: FinanceType.income, label: Text('Income')),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _description,
            decoration: const InputDecoration(hintText: 'Description'),
            autofocus: true,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 120,
                child: TextField(
                  controller: _amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    hintText: 'Amount',
                    prefixText: '\$ ',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Autocomplete<String>(
                  optionsBuilder: (v) {
                    if (v.text.isEmpty) return _defaultCategories;
                    return _defaultCategories
                        .where((c) =>
                            c.toLowerCase().contains(v.text.toLowerCase()));
                  },
                  fieldViewBuilder: (_, controller, focus, onSubmit) {
                    _category.text = controller.text;
                    return TextField(
                      controller: controller,
                      focusNode: focus,
                      decoration:
                          const InputDecoration(hintText: 'Category'),
                      onChanged: (v) => _category.text = v,
                    );
                  },
                  onSelected: (v) => _category.text = v,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event),
            label: Text(
              '${_date.month}/${_date.day}/${_date.year}',
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save'),
            ),
          ),
        ],
      ),
    );
  }
}
