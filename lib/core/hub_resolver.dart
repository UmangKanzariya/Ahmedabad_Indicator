import '../models/stop_model.dart';

class HubResolver {
  HubResolver._();

  static const List<Map<String, dynamic>> _hubRules = [
    {'pattern': 'old high court', 'key': 'old_high_court'},
    {'pattern': 'town hall', 'key': 'old_high_court'},
    {'pattern': 'kalupur', 'key': 'kalupur'},
    {'pattern': 'shivranjani', 'key': 'shivranjani'},
    {'pattern': 'iskcon', 'key': 'iskcon'},
    {'pattern': 'iscon', 'key': 'iskcon'},
    {'pattern': 'r.t.o', 'key': 'rto'},
    {'pattern': 'rto circle', 'key': 'rto'},
    {'pattern': 'rto extension', 'key': 'rto'},
    {'pattern': 'ranip', 'exclude': 'ranipur', 'key': 'ranip'},
    {'pattern': 'sabarmati', 'key': 'sabarmati'},
    {'pattern': 'paldi', 'exclude': 'paldi-kankaj', 'key': 'paldi'},
    {'pattern': 'nehrunagar', 'key': 'nehrunagar'},
    {'pattern': 'geeta mandir', 'key': 'geeta_mandir'},
    {'pattern': 'gita mandir', 'key': 'geeta_mandir'},
    {'pattern': 'maninagar', 'exclude': 'brahmaninagar', 'key': 'maninagar'},
    {'pattern': 'vadaj', 'key': 'vadaj'},
    {'pattern': 'wadaj', 'key': 'vadaj'},
    {'pattern': 'lal darwaja', 'key': 'lal_darwaja'},
    {'pattern': 'naroda', 'key': 'naroda'},
    {'pattern': 'bopal', 'key': 'bopal'},
    {'pattern': 'ghuma', 'key': 'ghuma'},
    {'pattern': 'sarangpur', 'key': 'sarangpur'},
    {'pattern': 'danilimda', 'key': 'danilimda'},
    {'pattern': 'anjali', 'key': 'vasna_anjali'},
    {'pattern': 'vasna', 'key': 'vasna_anjali'},
    {'pattern': 'motera', 'key': 'motera'},
    {'pattern': 'thaltej', 'key': 'thaltej'},
    {'pattern': 'vastral', 'key': 'vastral'},
    {'pattern': 'pdpu', 'key': 'pdpu'},
    {'pattern': 'pdeu', 'key': 'pdpu'},
    {'pattern': 'gnlu', 'key': 'gnlu'},
    {'pattern': 'gujarat university', 'key': 'gujarat_university'},
    {'pattern': 'nirma university', 'key': 'nirma_university'},
    {'pattern': 'chandkheda', 'key': 'chandkheda'},
    {'pattern': 'kankaria', 'key': 'kankaria'},
    {'pattern': 'odhav', 'key': 'odhav'},
    {'pattern': 'ctm', 'key': 'ctm'},
    {'pattern': 'rabari colony', 'key': 'rabari_colony'},
    {'pattern': 'soni ni chali', 'key': 'soni_chali'},
    {'pattern': 'soni chali', 'key': 'soni_chali'},
    {'pattern': 'sarkhej', 'key': 'sarkhej'},
    {'pattern': 'zundal', 'key': 'zundal'},
    {'pattern': 'vastrapur', 'key': 'vastrapur'},
    {'pattern': 'law garden', 'key': 'law_garden'},
    {'pattern': 'cg road', 'key': 'cg_road'},
    {'pattern': 'c.g. road', 'key': 'cg_road'},
    {'pattern': 'income tax', 'key': 'income_tax'},
    {'pattern': 'science city', 'key': 'science_city'},
    {'pattern': 'vatva', 'key': 'vatva'},
    {'pattern': 'narol', 'key': 'narol'},
    {'pattern': 'memnagar', 'key': 'memnagar'},
    {'pattern': 'akhbarnagar', 'key': 'akhbarnagar'},
    {'pattern': 'gota', 'key': 'gota'},
    {'pattern': 'naranpura', 'key': 'naranpura'},
    {'pattern': 'navrangpura', 'key': 'navrangpura'},
    {'pattern': 'usmanpura', 'key': 'usmanpura'},
    {'pattern': 'shahpur', 'key': 'shahpur'},
    {'pattern': 'gheekanta', 'key': 'gheekanta'},
    {'pattern': 'koteshwar', 'key': 'koteshwar'},
    {'pattern': 'tapovan', 'key': 'tapovan'},
    {'pattern': 'juna koba', 'key': 'juna_koba'},
    {'pattern': 'koba gam', 'key': 'koba_gam'},
    {'pattern': 'koba circle', 'key': 'koba_circle'},
    {'pattern': 'koba', 'key': 'koba_circle'},
    {'pattern': 'infocity', 'key': 'infocity'},
    {'pattern': 'akshardham', 'exclude': 'society', 'key': 'akshardham'},
    {'pattern': 'mahatma mandir', 'key': 'mahatma_mandir'},
    {'pattern': 'gift city', 'key': 'gift_city'},
    {'pattern': 'airport', 'key': 'airport'},
    {'pattern': 'aerodrome', 'key': 'airport'},
    {'pattern': 'apmc', 'key': 'apmc'},
  ];

  static final Map<String, String> _hubCache = {};

  static void clearCache() => _hubCache.clear();

  static String resolveHubKey(StopModel stop) {
    final cached = _hubCache[stop.id];
    if (cached != null) return cached;

    final lower = stop.name.toLowerCase();

    for (var rule in _hubRules) {
      final pattern = rule['pattern'] as String;
      if (lower.contains(pattern)) {
        final exclude = rule['exclude'] as String?;
        if (exclude != null && lower.contains(exclude)) {
          continue;
        }
        final key = rule['key'] as String;
        _hubCache[stop.id] = key;
        return key;
      }
    }

    final clean = lower
        .replaceAll('(brts)', '')
        .replaceAll('(amts)', '')
        .replaceAll('(metro)', '')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (clean.isNotEmpty && stop.latitude != null && stop.longitude != null) {
      // Spatial grid key (~1km) prevents identical temple/chowk names from colliding across distant parts of the city!
      final latGrid = stop.latitude!.toStringAsFixed(2);
      final lonGrid = stop.longitude!.toStringAsFixed(2);
      final key = '${clean}_${latGrid}_$lonGrid';
      _hubCache[stop.id] = key;
      return key;
    }
    final key = clean.isNotEmpty ? clean : stop.id;
    _hubCache[stop.id] = key;
    return key;
  }
}
