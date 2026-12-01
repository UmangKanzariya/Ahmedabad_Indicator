import '../core/constants.dart';
import '../models/stop_model.dart';

/// Normalizes Ahmedabad transit stop queries, handles common spelling/landmark aliases
/// (e.g. "Ghatlodia" -> "Ghatlodiya", "SG Highway", "Iscon"), and ranks relevant results.
class StopSearchHelper {
  StopSearchHelper._();

  static final RegExp _punctuationRegex = RegExp(r'[.\-_/(),]+');
  static final RegExp _multiSpaceRegex = RegExp(r'\s+');

  /// Curated Ahmedabad commuter aliases & common phonetic spelling differences.
  static const Map<String, List<String>> _aliasTerms = {
    'ghatlodia': ['ghatlodiya'],
    'ghatlodiya': ['ghatlodia'],
    'khokhra': ['khokhara'],
    'khokhara': ['khokhra'],
    'iscon': ['iskcon'],
    'iskcon': ['iscon'],
    'gita mandir': ['geeta mandir'],
    'gitamandir': ['geeta mandir'],
    'wadaj': ['vadaj'],
    'kakaria': ['kankaria'],
    'pdeu': ['pdpu'],
    'pdpu': ['pdeu'],
    'sbr': ['sindhu bhavan', 'sindhubhavan'],
    'sindhu bhavan': ['sindhubhavan', 'sindhu bhavan'],
    'cg road': ['c g road', 'navrangpura', 'law garden', 'panchvati'],
    'sg highway': [
      'highway',
      'iskcon',
      'pakwan',
      'sola',
      'thaltej',
      'vaishnodevi',
      'gota',
      'sarkhej',
      'gurudwara',
    ],
    'railway station': ['kalupur', 'sabarmati', 'maninagar', 'railway station'],
    'airport': ['airport', 'aerodrome'],
    'bus stand': ['geeta mandir', 'lal darwaja', 'ranip', 'nehrunagar'],
    'civil hospital': ['civil hospital', 'asarwa'],
    'ld college': ['ld engg', 'l d engineering', 'gujarat university'],
    'iim': ['iim', 'panjrapol', 'atal bridge'],
    'riverfront': ['riverfront', 'sabarmati riverfront'],
  };

  /// Strips punctuation and collapses whitespace for tolerant matching (`S.G. Highway` == `sg highway`).
  static String normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(_punctuationRegex, ' ')
        .replaceAll(_multiSpaceRegex, ' ')
        .trim();
  }

  /// Expands a query into normalized search terms including known Ahmedabad aliases.
  static List<String> expandedTerms(String rawQuery) {
    final norm = normalize(rawQuery);
    if (norm.isEmpty) return const [];

    final terms = <String>{norm};
    final compact = norm.replaceAll(' ', '');
    if (compact != norm && compact.length >= 3) {
      terms.add(compact);
    }

    _aliasTerms.forEach((key, expansions) {
      final keyCompact = key.replaceAll(' ', '');
      if (norm.contains(key) ||
          compact.contains(keyCompact) ||
          (norm.length >= 3 && key.startsWith(norm))) {
        terms.addAll(expansions);
      }
    });

    return terms.toList();
  }

  /// Filters and relevance-sorts [stops] by exact match, prefix match, interchange status, and alias match.
  static List<StopModel> search(
    List<StopModel> stops,
    String query, {
    TransitType transitType = TransitType.all,
  }) {
    final normQuery = normalize(query);
    if (normQuery.isEmpty) {
      return stops
          .where((s) => transitType == TransitType.all || s.transitType == transitType)
          .toList();
    }

    final compactQuery = normQuery.replaceAll(' ', '');
    final terms = expandedTerms(query);
    final scored = <_ScoredStop>[];

    for (final stop in stops) {
      if (transitType != TransitType.all && stop.transitType != transitType) {
        continue;
      }

      final nameNorm = normalize(stop.name);
      final nameCompact = nameNorm.replaceAll(' ', '');
      final guNorm = stop.gujaratiName != null ? normalize(stop.gujaratiName!) : '';

      int? score;
      if (nameNorm == normQuery || nameCompact == compactQuery || (guNorm.isNotEmpty && guNorm == normQuery)) {
        score = 0;
      } else if (nameNorm.startsWith(normQuery) ||
          nameCompact.startsWith(compactQuery) ||
          (guNorm.isNotEmpty && guNorm.startsWith(normQuery))) {
        score = 10;
      } else if (nameNorm.contains(normQuery) ||
          nameCompact.contains(compactQuery) ||
          (guNorm.isNotEmpty && guNorm.contains(normQuery))) {
        score = 20;
      } else {
        for (final term in terms) {
          if (term == normQuery) continue;
          final termCompact = term.replaceAll(' ', '');
          if (nameNorm.contains(term) ||
              nameCompact.contains(termCompact) ||
              (guNorm.isNotEmpty && guNorm.contains(term))) {
            score = 35;
            break;
          }
        }
      }

      if (score != null) {
        // Slightly prioritize interchange stations and rapid transit inside equal match tiers.
        final hubBonus = stop.isInterchange ? -3 : 0;
        final modeBonus = stop.transitType == TransitType.metro
            ? -2
            : (stop.transitType == TransitType.brts ? -1 : 0);
        scored.add(_ScoredStop(stop, score + hubBonus + modeBonus));
      }
    }

    scored.sort((a, b) {
      if (a.score != b.score) return a.score.compareTo(b.score);
      return a.stop.name.compareTo(b.stop.name);
    });

    return scored.map((e) => e.stop).toList();
  }
}

class _ScoredStop {
  final StopModel stop;
  final int score;

  const _ScoredStop(this.stop, this.score);
}
