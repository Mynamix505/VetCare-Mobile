import 'package:flutter/material.dart';

import '../../../core/l10n/uk_strings.dart';
import '../../../core/theme/palette.dart';
import '../../../data/models/pet_model.dart';
import '../../components/vet_widgets.dart';

/// Картка тварини (реліз 2.0): кличка – найбільший елемент екрана,
/// атрибути згруповано в одній картці, цільова дія «Записатися на прийом» – акцентна кнопка внизу.
class PetDetailsScreenV2 extends StatelessWidget {
  const PetDetailsScreenV2(
      {super.key, required this.pet, required this.isDemo});

  final PetModel pet;
  final bool isDemo;

  // Онлайн-запис (VC-06) вмикається прапорцем ENABLE_APPOINTMENTS;
  // до того кнопка дає зрозумілий зворотний зв’язок замість «мертвої» дії.
  void _book(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(UkStrings.bookSoon)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 12),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton.icon(
          onPressed: () => _book(context),
          icon: const Icon(Icons.event_available_rounded),
          label: const Text(UkStrings.book),
          style: accentButtonStyle(context),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                Row(
                  children: [
                    PetAvatar(name: pet.name, size: 72),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pet.name, style: t.h1),
                          Text(pet.species, style: t.caption),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isDemo) ...[
                  const SizedBox(height: 12),
                  Text(UkStrings.demoCard, style: t.caption),
                ],
                const SizedBox(height: 20),
                VetCard(
                  padding: 4,
                  child: Column(
                    children: [
                      for (final (i, (label, value)) in [
                        (UkStrings.name, pet.name),
                        (UkStrings.species, pet.species),
                        (UkStrings.breed, pet.breed ?? UkStrings.breedUnknown),
                      ].indexed) ...[
                        if (i > 0) Divider(height: 1, color: p.outline),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          child: Row(children: [
                            Expanded(child: Text(label, style: t.caption)),
                            Text(value,
                                style: t.body
                                    .copyWith(fontWeight: FontWeight.w600)),
                          ]),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(UkStrings.medicalCard, style: t.h2),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.primarySoft.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.vaccines_outlined, color: p.primary),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(UkStrings.medicalEmpty, style: t.body)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
