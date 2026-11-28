typedef NeedIntent = ({String? category, int? workers, DateTime? date});

const otherCategory = 'Other';

final _serviceTerms = {
  'Agricultural Workers': RegExp('పొలం|పొలంలో|పొలానికి|వ్యవసాయ|పంట|నాట్లు|కోత'),
  'Painting': RegExp('పెయింటర్|పెయింటింగ్|రంగులు వేయ'),
  'Plumbing': RegExp('ప్లంబర్|ప్లంబింగ్|పైపు లీక్'),
  'Electrical': RegExp('ఎలక్ట్రీషియన్|ఎలక్ట్రిషియన్|వైరింగ్|విద్యుత్ పని'),
  'Carpentry': RegExp('కార్పెంటర్|కార్పెంట్రీ|వడ్రంగి|చెక్క పని'),
};

final serviceCategories = List<String>.unmodifiable([
  ..._serviceTerms.keys,
  otherCategory,
]);

String? detectServiceCategory(String text) {
  final matches = _serviceTerms.entries.where(
    (entry) => entry.value.hasMatch(text),
  );
  return matches.length == 1 ? matches.single.key : null;
}

NeedIntent extractIntent(String text, DateTime now) {
  const numbers = {
    'ఒక': 1,
    'ఒక్కరు': 1,
    'ఇద్దరు': 2,
    'ముగ్గురు': 3,
    'నలుగురు': 4,
    'ఐదుగురు': 5,
    'అయిదుగురు': 5,
    'ఆరుగురు': 6,
    'ఏడుగురు': 7,
    'ఎనిమిది': 8,
    'ఎనిమిది మంది': 8,
    'తొమ్మిది': 9,
    'తొమ్మిది మంది': 9,
    'పది': 10,
    'పది మంది': 10,
  };
  const digits = '౦౧౨౩౪౫౬౭౮౯';
  final normalized = text.replaceAllMapped(
    RegExp('[౦-౯]'),
    (m) => digits.indexOf(m[0]!).toString(),
  );
  final numeric = RegExp(r'(\d{1,3})\s*(?:మంది|కూలీ|కూలీలు|వ్యక్తులు)')
      .firstMatch(normalized);
  final words = RegExp('(?:^|\\s)(${numbers.keys.join('|')})(?=\\s|[.,!?]|\$)')
      .firstMatch(normalized);
  final workers = numeric == null
      ? numbers[words?[1]]
      : int.tryParse(numeric[1]!);
  final offset = text.contains('ఎల్లుండి')
      ? 2
      : text.contains('రేపు')
      ? 1
      : text.contains('ఈ రోజు') ||
            text.contains('ఈరోజు') ||
            text.contains('నేడు')
      ? 0
      : null;
  return (
    category: detectServiceCategory(text),
    workers: workers,
    date: offset == null
        ? null
        : DateTime(now.year, now.month, now.day + offset),
  );
}
