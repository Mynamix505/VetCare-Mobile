import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/uk_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/pet_model.dart';
import '../../state/pets_notifier.dart';
import 'add_pet_sheet.dart';
import 'pet_details_screen_v2.dart';

/// Новий головний екран (ПЗ № 19). Компонування за F-патерном:
/// 1) верхній лівий кут – H1 і пояснення; 2) другий горизонтальний «рядок» – цільова дія;
/// 3) вертикальне сканування лівого краю – аватари та клички тварин.
class PetsScreenV2 extends StatelessWidget {
  const PetsScreenV2({super.key, required this.isDemo});

  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PetsNotifier>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: context.read<PetsNotifier>().load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                children: [
                  const Text(UkStrings.appTitle, style: AppTextStyles.caption),
                  const SizedBox(height: 8),
                  const Text(UkStrings.petsTitle, style: AppTextStyles.h1),
                  const SizedBox(height: 8),
                  const Text(UkStrings.petsSubtitle, style: AppTextStyles.body),
                  const SizedBox(height: 20),
                  _PrimaryAction(onPressed: () => showAddPetSheet(context)),
                  if (isDemo) ...[
                    const SizedBox(height: 16),
                    const _DemoNote(),
                  ],
                  const SizedBox(height: 20),
                  ..._content(context, state),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, PetsNotifier state) {
    if (state.status == PetsStatus.loading ||
        state.status == PetsStatus.initial) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (state.status == PetsStatus.failure) {
      return [
        Text(state.error!,
            style: AppTextStyles.body, semanticsLabel: state.error),
        const SizedBox(height: 12),
        OutlinedButton(
            onPressed: state.load, child: const Text(UkStrings.retry)),
      ];
    }
    if (state.pets.isEmpty) {
      return const [Text(UkStrings.emptyList, style: AppTextStyles.caption)];
    }
    return [
      for (final pet in state.pets)
        _PetTile(
          pet: pet,
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
                builder: (_) => PetDetailsScreenV2(pet: pet, isDemo: isDemo)),
          ),
        ),
    ];
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.add),
        label: const Text(UkStrings.addPet),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
}

class _DemoNote extends StatelessWidget {
  const _DemoNote();

  @override
  Widget build(BuildContext context) => const Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.muted),
          SizedBox(width: 8),
          Expanded(
              child: Text(UkStrings.demoBanner, style: AppTextStyles.caption)),
        ],
      );
}

class _PetTile extends StatelessWidget {
  const _PetTile({required this.pet, required this.onTap});

  final PetModel pet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.outline),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Text(
                      pet.name.characters.first,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pet.name,
                          style: AppTextStyles.cardName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [pet.species, pet.breed]
                              .whereType<String>()
                              .join(' · '),
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
            ),
          ),
        ),
      );
}
