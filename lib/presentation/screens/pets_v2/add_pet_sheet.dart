import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/uk_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/pet_repository.dart';
import '../../state/pets_notifier.dart';

/// Форма додавання тварини. Цільова дія «Зберегти» – акцентна заповнена кнопка,
/// другорядна «Скасувати» – нейтральна текстова кнопка без заливки (ПЗ № 19, принцип кольору).
Future<void> showAddPetSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<PetsNotifier>(),
        child: const AddPetSheet(),
      ),
    );

class AddPetSheet extends StatefulWidget {
  const AddPetSheet({super.key});

  @override
  State<AddPetSheet> createState() => _AddPetSheetState();
}

class _AddPetSheetState extends State<AddPetSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _species = TextEditingController();
  final _breed = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _species.dispose();
    _breed.dispose();
    super.dispose();
  }

  /// UX-02/UX-03 (ПЗ № 22): під час запиту кнопка заблокована й показує індикатор,
  /// повторне натискання не надсилає другий запит; форма закривається лише після успіху.
  Future<void> _save() async {
    final notifier = context.read<PetsNotifier>();
    if (notifier.saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final breed = _breed.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final error = await notifier.addPet(PetDraft(
      name: _name.text.trim(),
      species: _species.text.trim(),
      breed: breed.isEmpty ? null : breed,
    ));
    if (!mounted) return;
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    navigator.pop();
    messenger.showSnackBar(const SnackBar(content: Text(UkStrings.petSaved)));
  }

  String? _required(String? value, String message) =>
      value == null || value.trim().isEmpty ? message : null;

  @override
  Widget build(BuildContext context) {
    final saving = context.select<PetsNotifier, bool>((s) => s.saving);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(UkStrings.addPet, style: AppTextStyles.h2),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: UkStrings.name),
              textInputAction: TextInputAction.next,
              validator: (v) => _required(v, UkStrings.nameRequired),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _species,
              decoration: const InputDecoration(labelText: UkStrings.species),
              textInputAction: TextInputAction.next,
              validator: (v) => _required(v, UkStrings.speciesRequired),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _breed,
              decoration: const InputDecoration(labelText: UkStrings.breed),
              enabled: !saving,
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed:
                        saving ? null : () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: const Text(UkStrings.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.accent.withValues(alpha: 0.7),
                      disabledForegroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      textStyle: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    child: saving
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white),
                              ),
                              SizedBox(width: 12),
                              Flexible(
                                child: Text(UkStrings.saving,
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          )
                        : const Text(UkStrings.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
