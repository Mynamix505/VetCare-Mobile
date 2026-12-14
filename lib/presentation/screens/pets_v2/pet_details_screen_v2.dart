import 'package:flutter/material.dart';

import '../../../core/l10n/uk_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/pet_model.dart';

/// Нова картка тварини (ПЗ № 19): кличка – найбільший елемент екрана,
/// атрибути згруповано в одній картці, цільова дія «Записатися на прийом» – акцентна кнопка внизу.
class PetDetailsScreenV2 extends StatelessWidget {
  const PetDetailsScreenV2(
      {super.key, required this.pet, required this.isDemo});

  final PetModel pet;
  final bool isDemo;

  // Онлайн-запис (VC-06) з’явиться за прапорцем ENABLE_APPOINTMENTS у релізі v1.2.0;
  // до того кнопка дає зрозумілий зворотний зв’язок замість «мертвої» дії.
  void _book(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(UkStrings.bookSoon)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton.icon(
            onPressed: () => _book(context),
            icon: const Icon(Icons.event_available),
            label: const Text(UkStrings.book),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              textStyle:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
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
                      CircleAvatar(
                        radius: 34,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.12),
                        child: const Icon(Icons.pets,
                            size: 34, color: AppColors.primary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(pet.name, style: AppTextStyles.h1),
                            Text(pet.species, style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (isDemo) ...[
                    const SizedBox(height: 12),
                    const Text(UkStrings.demoCard,
                        style: AppTextStyles.caption),
                  ],
                  const SizedBox(height: 20),
                  _InfoCard(rows: [
                    (UkStrings.name, pet.name),
                    (UkStrings.species, pet.species),
                    (UkStrings.breed, pet.breed ?? UkStrings.breedUnknown),
                  ]),
                  const SizedBox(height: 28),
                  const Text(UkStrings.medicalCard, style: AppTextStyles.h2),
                  const SizedBox(height: 12),
                  const _EmptyMedical(),
                ],
              ),
            ),
          ),
        ),
      );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          children: [
            for (final (label, value) in rows)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(child: Text(label, style: AppTextStyles.caption)),
                    Text(value,
                        style: AppTextStyles.body
                            .copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
        ),
      );
}

class _EmptyMedical extends StatelessWidget {
  const _EmptyMedical();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          children: [
            Icon(Icons.vaccines_outlined, color: AppColors.primary),
            SizedBox(width: 12),
            Expanded(
                child: Text(UkStrings.medicalEmpty, style: AppTextStyles.body)),
          ],
        ),
      );
}
