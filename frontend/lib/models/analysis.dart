/// The MediLens API's answer for one prescription: one card per medicine.
class Analysis {
  const Analysis({required this.medicines, required this.disclaimer});

  final List<MedicineCard> medicines;
  final String disclaimer;

  factory Analysis.fromJson(Map<String, dynamic> json) => Analysis(
        medicines: [
          for (final m in json['medicines'] as List) MedicineCard.fromJson(m as Map<String, dynamic>),
        ],
        disclaimer: json['disclaimer'] as String,
      );
}

class MedicineCard {
  const MedicineCard({
    required this.line,
    required this.writtenName,
    required this.directions,
    required this.recognised,
    this.matchedName,
    this.genericName,
    this.info,
    this.needsReview = const [],
  });

  /// The line exactly as it was read from the prescription.
  final String line;
  final String writtenName;
  final Directions directions;
  final bool recognised;
  final String? matchedName;
  final String? genericName;
  final DrugInfo? info;

  /// Things the user should check, e.g. an unrecognised name or a spelling guess.
  final List<String> needsReview;

  factory MedicineCard.fromJson(Map<String, dynamic> json) => MedicineCard(
        line: json['line'] as String,
        writtenName: json['written_name'] as String,
        directions: Directions.fromJson(json['directions'] as Map<String, dynamic>),
        recognised: json['recognised'] as bool,
        matchedName: json['matched_name'] as String?,
        genericName: json['generic_name'] as String?,
        info: json['info'] == null ? null : DrugInfo.fromJson(json['info'] as Map<String, dynamic>),
        needsReview: [for (final n in (json['needs_review'] as List? ?? const [])) n as String],
      );
}

class Directions {
  const Directions({required this.summary, this.timesPerDay, this.durationDays, this.asNeeded = false});

  /// Plain-English sentence, e.g. "1 tablet, twice a day (morning and night), for 5 days."
  final String summary;
  final double? timesPerDay;
  final int? durationDays;
  final bool asNeeded;

  factory Directions.fromJson(Map<String, dynamic> json) => Directions(
        summary: json['summary'] as String,
        timesPerDay: (json['times_per_day'] as num?)?.toDouble(),
        durationDays: json['duration_days'] as int?,
        asNeeded: json['as_needed'] as bool? ?? false,
      );
}

class DrugInfo {
  const DrugInfo({
    this.summary,
    this.usedFor,
    this.boxedWarning,
    this.keyWarnings = const [],
    this.stopGradually,
    this.sources = const [],
  });

  final String? summary;
  final String? usedFor;
  final String? boxedWarning;
  final List<String> keyWarnings;

  /// The label's own words when the medicine must not be stopped suddenly.
  final String? stopGradually;
  final List<Source> sources;

  factory DrugInfo.fromJson(Map<String, dynamic> json) => DrugInfo(
        summary: json['summary'] as String?,
        usedFor: json['used_for'] as String?,
        boxedWarning: json['boxed_warning'] as String?,
        keyWarnings: [for (final w in (json['key_warnings'] as List? ?? const [])) w as String],
        stopGradually: json['stop_gradually'] as String?,
        sources: [
          for (final s in (json['sources'] as List? ?? const [])) Source.fromJson(s as Map<String, dynamic>),
        ],
      );
}

class Source {
  const Source({required this.name, required this.url});

  final String name;
  final String url;

  factory Source.fromJson(Map<String, dynamic> json) =>
      Source(name: json['name'] as String, url: json['url'] as String);
}
