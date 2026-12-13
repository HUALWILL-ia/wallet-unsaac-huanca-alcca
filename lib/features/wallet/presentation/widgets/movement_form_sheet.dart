import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Sesión 6: formulario de alta y edición en una hoja modal.
///
/// Valida y devuelve un [Movement] con `Navigator.pop`, o `null` si el
/// usuario cancela. **No conoce el bloc**: la pantalla decide si envía
/// `MovementAdded` (sin [initial]) o `MovementUpdated` (con [initial]).
/// Así el mismo formulario sirve para crear y para editar, con las mismas
/// validaciones que luego repiten las reglas de Firestore.
class MovementFormSheet extends StatefulWidget {
  const MovementFormSheet({super.key, this.initial});

  /// Movimiento a editar; `null` para un alta.
  final Movement? initial;

  @override
  State<MovementFormSheet> createState() => _MovementFormSheetState();
}

class _MovementFormSheetState extends State<MovementFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.initial?.title ?? '',
  );
  late final TextEditingController _category = TextEditingController(
    text: widget.initial?.category ?? '',
  );
  late final TextEditingController _amount = TextEditingController(
    text: widget.initial?.amount.toStringAsFixed(2) ?? '',
  );
  late MovementType _type = widget.initial?.type ?? MovementType.expense;
  late DateTime _date = widget.initial?.date ?? DateTime.now();

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _amount.dispose();
    super.dispose();
  }

  /// Acepta punto o coma decimal ("48.50" o "48,50").
  static double? _parseAmount(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  static String? validateTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Escribe un título.';
    if (text.length > 120) return 'Máximo 120 caracteres.';
    return null;
  }

  static String? validateCategory(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Escribe una categoría.';
    if (text.length > 60) return 'Máximo 60 caracteres.';
    return null;
  }

  static String? validateAmount(String? value) {
    final amount = _parseAmount(value ?? '');
    if (amount == null || amount <= 0) {
      return 'Ingresa un monto mayor que cero.';
    }
    if (amount > 1000000) return 'El monto máximo es S/ 1,000,000.';
    return null;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final title = _title.text.trim();
    final category = _category.text.trim();
    final amount = _parseAmount(_amount.text)!;
    final initial = widget.initial;
    final result = initial == null
        ? Movement(
            // El id se genera al crear; el repositorio usa el que recibe.
            id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
            title: title,
            category: category,
            amount: amount,
            type: _type,
            date: _date,
          )
        // copyWith conserva el id, deletedAt y la auditoría.
        : initial.copyWith(
            title: title,
            category: category,
            amount: amount,
            type: _type,
            date: _date,
          );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // El formulario sube con el teclado: viewInsets + SingleChildScrollView.
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEdit ? 'Editar movimiento' : 'Nuevo movimiento',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<MovementType>(
                key: const Key('movement_form_type'),
                segments: const [
                  ButtonSegment(
                    value: MovementType.income,
                    label: Text('Ingreso'),
                    icon: Icon(Icons.south_west_rounded),
                  ),
                  ButtonSegment(
                    value: MovementType.expense,
                    label: Text('Egreso'),
                    icon: Icon(Icons.north_east_rounded),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) =>
                    setState(() => _type = selection.first),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('movement_form_title'),
                controller: _title,
                decoration: const InputDecoration(labelText: 'Título'),
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 120,
                validator: validateTitle,
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('movement_form_category'),
                controller: _category,
                decoration: const InputDecoration(labelText: 'Categoría'),
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                validator: validateCategory,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('movement_form_amount'),
                controller: _amount,
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  prefixText: 'S/ ',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: validateAmount,
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: const Text('Fecha'),
                subtitle: Text(formatShortDate(_date)),
                trailing: TextButton(
                  key: const Key('movement_form_date'),
                  onPressed: _pickDate,
                  child: const Text('Cambiar'),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('movement_form_save'),
                      onPressed: _save,
                      child: Text(_isEdit ? 'Guardar' : 'Registrar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
