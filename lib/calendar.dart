// Un jour civil est représenté par un minuit UTC, indépendamment du téléphone.
// Pour les dates du planning, Alger utilise UTC+1 toute l'année.
const _offset = Duration(hours: 1);
const _months = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
const _weekdays = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];

DateTime civilDay(DateTime date) => DateTime.utc(date.year, date.month, date.day);
DateTime algerDay(DateTime instant) => civilDay(instant.toUtc().add(_offset));
DateTime startOfWeek(DateTime civil) => civilDay(civil).subtract(Duration(days: civil.weekday - 1));
DateTime weekNow() => startOfWeek(algerDay(DateTime.now()));
DateTime startInstant(DateTime civil) => civilDay(civil).subtract(_offset);
DateTime dueInstant(DateTime civil) => startInstant(civil).add(const Duration(hours: 22));
String dayKey(DateTime civil) => civilDay(civil).toIso8601String().substring(0, 10);
DateTime dueDay(String raw) => algerDay(DateTime.parse(raw));
String dateLabel(DateTime civil, {bool year = false}) => '${civil.day} ${_months[civil.month - 1]}${year ? ' ${civil.year}' : ''}';
String weekdayLabel(DateTime civil) => '${_weekdays[civil.weekday - 1]} ${dateLabel(civil)}';
String weekLabel(DateTime monday) {
  final sunday = monday.add(const Duration(days: 6));
  final first = monday.month == sunday.month && monday.year == sunday.year
      ? '${monday.day}' : dateLabel(monday, year: monday.year != sunday.year);
  return '$first – ${dateLabel(sunday, year: true)}';
}
