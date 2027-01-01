import '../models/care_task.dart';
import '../models/pet.dart';

/// Default recurring care task suggestion tailored to a species.
class CareTaskPreset {
  final String title;
  final CareTaskCategory category;
  final int intervalDays;

  const CareTaskPreset({
    required this.title,
    required this.category,
    required this.intervalDays,
  });
}

/// Species-specific quick suggestions for feeding units, care schedules,
/// symptom monitoring, and daily habitat or routine care.
class SpeciesPreset {
  final PetSpecies species;
  final String typicalFeedingUnit;
  final List<CareTaskPreset> careTaskPresets;
  final List<String> symptomWatchOuts;
  final String habitatRoutineTip;

  const SpeciesPreset({
    required this.species,
    required this.typicalFeedingUnit,
    required this.careTaskPresets,
    required this.symptomWatchOuts,
    required this.habitatRoutineTip,
  });
}

/// Curated default quick suggestions for every [PetSpecies] value.
///
/// All [SpeciesPreset.typicalFeedingUnit] values match `FeedingLog.commonUnits`.
class SpeciesPresets {
  SpeciesPresets._();

  static const Map<PetSpecies, SpeciesPreset> bySpecies = {
    PetSpecies.dog: SpeciesPreset(
      species: PetSpecies.dog,
      typicalFeedingUnit: 'cups',
      careTaskPresets: [
        CareTaskPreset(
          title: 'Flea & tick preventive',
          category: CareTaskCategory.fleaTick,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Heartworm preventive',
          category: CareTaskCategory.heartworm,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Nail trim',
          category: CareTaskCategory.nailTrim,
          intervalDays: 21,
        ),
        CareTaskPreset(
          title: 'Tooth brushing',
          category: CareTaskCategory.dental,
          intervalDays: 7,
        ),
        CareTaskPreset(
          title: 'Bath & brush',
          category: CareTaskCategory.grooming,
          intervalDays: 30,
        ),
      ],
      symptomWatchOuts: [
        'Vomiting or diarrhea',
        'Limping or stiffness',
        'Appetite change',
        'Lethargy',
        'Coughing',
        'Scratching or ear head-shaking',
      ],
      habitatRoutineTip:
          'Keep consistent meal and walk times, refresh water daily, and check paws and ears after outdoor play.',
    ),
    PetSpecies.cat: SpeciesPreset(
      species: PetSpecies.cat,
      typicalFeedingUnit: 'cans',
      careTaskPresets: [
        CareTaskPreset(
          title: 'Flea & tick preventive',
          category: CareTaskCategory.fleaTick,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Heartworm / parasite dose',
          category: CareTaskCategory.heartworm,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Deep clean litter box',
          category: CareTaskCategory.habitat,
          intervalDays: 7,
        ),
        CareTaskPreset(
          title: 'Nail trim',
          category: CareTaskCategory.nailTrim,
          intervalDays: 21,
        ),
        CareTaskPreset(
          title: 'Dental check / brush',
          category: CareTaskCategory.dental,
          intervalDays: 7,
        ),
      ],
      symptomWatchOuts: [
        'Litter box changes or straining',
        'Appetite change or skipping meals',
        'Hiding or behavior change',
        'Vomiting or hairballs',
        'Lethargy',
        'Sneezing or watery eyes',
      ],
      habitatRoutineTip:
          'Scoop the litter box daily, place fresh water away from food bowls, and monitor subtle changes in grooming or hiding.',
    ),
    PetSpecies.bird: SpeciesPreset(
      species: PetSpecies.bird,
      typicalFeedingUnit: 'tbsp',
      careTaskPresets: [
        CareTaskPreset(
          title: 'Full cage & perch wash',
          category: CareTaskCategory.habitat,
          intervalDays: 7,
        ),
        CareTaskPreset(
          title: 'Nail & beak check',
          category: CareTaskCategory.nailTrim,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Bathing dish / misting',
          category: CareTaskCategory.grooming,
          intervalDays: 3,
        ),
        CareTaskPreset(
          title: 'Toy rotation & safety check',
          category: CareTaskCategory.other,
          intervalDays: 14,
        ),
      ],
      symptomWatchOuts: [
        'Fluffed feathers or sitting low',
        'Tail bobbing or labored breathing',
        'Dropping color or consistency change',
        'Appetite change',
        'Sneezing or nasal discharge',
        'Feather plucking or behavior change',
      ],
      habitatRoutineTip:
          'Replace cage liners and water daily, keep away from drafts and kitchen fumes, and provide 10–12 hours of quiet dark sleep.',
    ),
    PetSpecies.reptile: SpeciesPreset(
      species: PetSpecies.reptile,
      typicalFeedingUnit: 'crickets',
      careTaskPresets: [
        CareTaskPreset(
          title: 'Enclosure deep clean',
          category: CareTaskCategory.habitat,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Spot clean & water bowl scrub',
          category: CareTaskCategory.habitat,
          intervalDays: 3,
        ),
        CareTaskPreset(
          title: 'UVB bulb & temp log check',
          category: CareTaskCategory.other,
          intervalDays: 14,
        ),
        CareTaskPreset(
          title: 'Nail trim / shed check',
          category: CareTaskCategory.nailTrim,
          intervalDays: 30,
        ),
      ],
      symptomWatchOuts: [
        'Shedding issue (stuck shed)',
        'Refusing food or appetite change',
        'Lethargy or hiding constantly',
        'Mouth rot or swollen jaw',
        'Wheezing or bubbles near nose',
        'Soft shell or limb weakness',
      ],
      habitatRoutineTip:
          'Verify warm/cool thermal gradient and humidity daily, and note shedding cycles and UVB bulb replacement dates.',
    ),
    PetSpecies.smallPet: SpeciesPreset(
      species: PetSpecies.smallPet,
      typicalFeedingUnit: 'pellets',
      careTaskPresets: [
        CareTaskPreset(
          title: 'Habitat bedding change',
          category: CareTaskCategory.habitat,
          intervalDays: 7,
        ),
        CareTaskPreset(
          title: 'Nail trim',
          category: CareTaskCategory.nailTrim,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Tooth & cheek check',
          category: CareTaskCategory.dental,
          intervalDays: 14,
        ),
        CareTaskPreset(
          title: 'Coat brush & skin check',
          category: CareTaskCategory.grooming,
          intervalDays: 7,
        ),
      ],
      symptomWatchOuts: [
        'Appetite change or fewer droppings',
        'Diarrhea or wet tail',
        'Drooling or dental overgrowth',
        'Sneezing or discharge',
        'Lethargy',
        'Scratching or hair loss',
      ],
      habitatRoutineTip:
          'Spot-clean soiled bedding daily, keep fresh hay or forage available as appropriate, and avoid drafts or overheating.',
    ),
    PetSpecies.fish: SpeciesPreset(
      species: PetSpecies.fish,
      typicalFeedingUnit: 'pinches',
      careTaskPresets: [
        CareTaskPreset(
          title: 'Partial water change',
          category: CareTaskCategory.habitat,
          intervalDays: 7,
        ),
        CareTaskPreset(
          title: 'Water parameter test',
          category: CareTaskCategory.habitat,
          intervalDays: 7,
        ),
        CareTaskPreset(
          title: 'Filter media rinse',
          category: CareTaskCategory.habitat,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Algae & glass wipe',
          category: CareTaskCategory.other,
          intervalDays: 14,
        ),
      ],
      symptomWatchOuts: [
        'Water change or parameter spike',
        'Clamped fins or white spots',
        'Gasping at surface',
        'Swimming sideways or lethargy',
        'Loss of appetite',
        'Frayed fins or skin film',
      ],
      habitatRoutineTip:
          'Rinse filter media in removed tank water (never chlorinated tap water), feed small amounts finished within 2 minutes, and log heater temp.',
    ),
    PetSpecies.horse: SpeciesPreset(
      species: PetSpecies.horse,
      typicalFeedingUnit: 'scoops',
      careTaskPresets: [
        CareTaskPreset(
          title: 'Farrier / hoof trim',
          category: CareTaskCategory.nailTrim,
          intervalDays: 42,
        ),
        CareTaskPreset(
          title: 'Deworming rotation',
          category: CareTaskCategory.deworming,
          intervalDays: 90,
        ),
        CareTaskPreset(
          title: 'Dental float check',
          category: CareTaskCategory.dental,
          intervalDays: 180,
        ),
        CareTaskPreset(
          title: 'Grooming & coat inspection',
          category: CareTaskCategory.grooming,
          intervalDays: 7,
        ),
        CareTaskPreset(
          title: 'Stall & water trough scrub',
          category: CareTaskCategory.habitat,
          intervalDays: 7,
        ),
      ],
      symptomWatchOuts: [
        'Limping or heat in hooves',
        'Appetite change or dropping feed',
        'Colic signs (pawing, rolling)',
        'Coughing or nasal discharge',
        'Lethargy or stiffness',
        'Skin / rash or rain rot',
      ],
      habitatRoutineTip:
          'Pick hooves daily, provide constant clean water and forage, and keep a consistent feeding schedule to lower colic risk.',
    ),
    PetSpecies.other: SpeciesPreset(
      species: PetSpecies.other,
      typicalFeedingUnit: 'cups',
      careTaskPresets: [
        CareTaskPreset(
          title: 'Habitat / bedding clean',
          category: CareTaskCategory.habitat,
          intervalDays: 7,
        ),
        CareTaskPreset(
          title: 'General wellness check',
          category: CareTaskCategory.other,
          intervalDays: 30,
        ),
        CareTaskPreset(
          title: 'Deworming / parasite check',
          category: CareTaskCategory.deworming,
          intervalDays: 90,
        ),
      ],
      symptomWatchOuts: [
        'Appetite change',
        'Lethargy',
        'Behavior change',
        'Skin / rash',
        'Vomiting or diarrhea',
        'Eye / ear issue',
      ],
      habitatRoutineTip:
          'Log daily feeding, water, weight, and enclosure conditions to build a clear baseline for your vet.',
    ),
  };

  /// Returns the preset configuration for [species], falling back to
  /// [PetSpecies.other] if needed.
  static SpeciesPreset forSpecies(PetSpecies species) =>
      bySpecies[species] ?? bySpecies[PetSpecies.other]!;
}
