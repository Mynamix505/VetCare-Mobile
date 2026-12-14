import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/uk_strings.dart';
import '../../../core/theme/palette.dart';
import '../../../data/models/pet_model.dart';
import '../../components/vet_widgets.dart';
import '../../state/pets_notifier.dart';
import 'add_pet_sheet.dart';
import 'pet_details_screen_v2.dart';

/// Головний екран релізу 2.0. Компонування за F-патерном:
/// 1) шапка – бренд ліворуч, перемикач теми праворуч; 2) H1 і пояснення;
/// 3) цільова дія та зведення; 4) вертикальне сканування лівого краю – аватари й клички.
class PetsScreenV2 extends StatelessWidget {
  const PetsScreenV2({super.key, required this.isDemo});

  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PetsNotifier>();
    final t = context.type;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: context.read<PetsNotifier>().load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  const _Header(),
                  const SizedBox(height: 22),
                  Text(UkStrings.petsTitle, style: t.h1),
                  const SizedBox(height: 8),
                  Text(UkStrings.petsSubtitle, style: t.body),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => showAddPetSheet(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(UkStrings.addPet),
                    style: accentButtonStyle(context),
                  ),
                  const SizedBox(height: 16),
                  _Summary(count: state.pets.length),
                  if (isDemo) ...[
                    const SizedBox(height: 12),
                    const _DemoNote(),
                  ],
                  const SizedBox(height: 24),
                  Text(UkStrings.yourPets, style: t.overline),
                  const SizedBox(height: 12),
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
    final t = context.type;
    if (state.status == PetsStatus.loading ||
        state.status == PetsStatus.initial) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (state.status == PetsStatus.failure) {
      return [
        Text(state.error!, style: t.body, semanticsLabel: state.error),
        const SizedBox(height: 12),
        OutlinedButton(
            onPressed: state.load, child: const Text(UkStrings.retry)),
      ];
    }
    if (state.pets.isEmpty) {
      return [Text(UkStrings.emptyList, style: t.caption)];
    }
    return [
      for (final pet in state.pets)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _PetTile(
            pet: pet,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                  builder: (_) => PetDetailsScreenV2(pet: pet, isDemo: isDemo)),
            ),
          ),
        ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: p.primary, borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.pets_rounded, color: p.background, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(UkStrings.appTitle,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: p.ink)),
        ),
        const ThemeToggleButton(),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    Widget cell(IconData icon, String label, String value) => Expanded(
          child: Row(children: [
            Icon(icon, color: p.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: t.caption, maxLines: 1),
                  Text(value,
                      style: t.body.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ]),
        );
    return VetCard(
      child: Row(children: [
        cell(Icons.favorite_rounded, UkStrings.petsCount, '$count'),
        Container(width: 1, height: 36, color: p.outline),
        const SizedBox(width: 14),
        cell(Icons.event_rounded, UkStrings.nextVisit, UkStrings.noVisits),
      ]),
    );
  }
}

class _DemoNote extends StatelessWidget {
  const _DemoNote();

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(Icons.info_outline_rounded,
              size: 18, color: context.palette.muted),
          const SizedBox(width: 8),
          Expanded(
              child: Text(UkStrings.demoBanner, style: context.type.caption)),
        ],
      );
}

class _PetTile extends StatelessWidget {
  const _PetTile({required this.pet, required this.onTap});

  final PetModel pet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return VetCard(
      onTap: onTap,
      child: Row(
        children: [
          PetAvatar(name: pet.name),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pet.name,
                    style: t.cardName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text([pet.species, pet.breed].whereType<String>().join(' · '),
                    style: t.caption),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: context.palette.muted),
        ],
      ),
    );
  }
}
