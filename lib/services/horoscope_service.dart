import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/app_logger.dart';
import '../data/horoscope_snippets.dart';
import '../models/horoscope_day.dart';
import '../services/settings_service.dart';

/// Calcule le signe du zodiaque (anglais pour l'API) à partir de la date de naissance.
String zodiacSignFromBirthDate(DateTime birth) {
  final month = birth.month;
  final day = birth.day;
  if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) return 'aries';
  if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) return 'taurus';
  if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) return 'gemini';
  if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) return 'cancer';
  if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) return 'leo';
  if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) return 'virgo';
  if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) return 'libra';
  if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) return 'scorpio';
  if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) return 'sagittarius';
  if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) return 'capricorn';
  if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) return 'aquarius';
  return 'pisces';
}

/// Libellé français du signe.
String zodiacSignLabelFr(String sign) {
  switch (sign.toLowerCase()) {
    case 'aries': return 'Bélier';
    case 'taurus': return 'Taureau';
    case 'gemini': return 'Gémeaux';
    case 'cancer': return 'Cancer';
    case 'leo': return 'Lion';
    case 'virgo': return 'Vierge';
    case 'libra': return 'Balance';
    case 'scorpio': return 'Scorpion';
    case 'sagittarius': return 'Sagittaire';
    case 'capricorn': return 'Capricorne';
    case 'aquarius': return 'Verseau';
    case 'pisces': return 'Poissons';
    default: return sign;
  }
}

/// Horoscope du jour via API gratuite (horoscope-app-api).
///
/// [fetchDailyHoroscope] prend une date de naissance ISO et retourne le texte du jour.
/// [getSignLabelFromSettings] retourne le libellé français du signe depuis les réglages.
/// Les erreurs sont loguées ; retourne null en cas d'échec.
class HoroscopeService {
  static const _base = 'https://horoscope-app-api.vercel.app/api/v1/get-horoscope/daily';

  static Future<String?> fetchDailyHoroscope(String? birthDateIso) async {
    if (birthDateIso == null || birthDateIso.isEmpty) return null;
    try {
      final birth = DateTime.tryParse(birthDateIso);
      if (birth == null) return null;
      final sign = zodiacSignFromBirthDate(birth);
      final url = '$_base?sign=$sign&day=today';
      final response = await http.get(Uri.parse(url)).timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw Exception('Timeout'),
      );
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      final text = data?['horoscope'] as String?;
      return text;
    } catch (e, st) {
      AppLogger.warning('HoroscopeService.fetchDailyHoroscope failed', e);
      AppLogger.debug('HoroscopeService stack', st);
      return null;
    }
  }

  static Future<String?> getSignLabelFromSettings() async {
    final iso = await SettingsService.getBirthDate();
    if (iso == null || iso.isEmpty) return null;
    final birth = DateTime.tryParse(iso);
    if (birth == null) return null;
    return zodiacSignLabelFr(zodiacSignFromBirthDate(birth));
  }

  /// Indice du signe (0–11) pour le calcul du seed.
  static int _signIndex(String sign) {
    const order = [
      'aries', 'taurus', 'gemini', 'cancer', 'leo', 'virgo',
      'libra', 'scorpio', 'sagittarius', 'capricorn', 'aquarius', 'pisces',
    ];
    final i = order.indexOf(sign.toLowerCase());
    return i >= 0 ? i : 0;
  }

  /// Seed astral unique par (date, signe) : aucune répétition sur au moins un an.
  /// Basé sur année, mois, jour et signe pour varier les combinaisons.
  static int _daySeed(DateTime date, String sign) {
    final y = date.year;
    final m = date.month;
    final d = date.day;
    final signIdx = _signIndex(sign);
    return (y * 372 + m * 31 + d) * 12 + signIdx;
  }

  /// Horoscope du jour « fait maison » : thème + Amour, Santé, Travail.
  /// Positions « astrales » simulées par le seed (date + signe) pour variété sans répétition.
  static HoroscopeDay? getLocalHoroscopeDay(String? birthDateIso) {
    if (birthDateIso == null || birthDateIso.isEmpty) return null;
    final birth = DateTime.tryParse(birthDateIso);
    if (birth == null) return null;
    final sign = zodiacSignFromBirthDate(birth);
    final now = DateTime.now();
    final seed = _daySeed(now, sign);
    final themes = HoroscopeSnippets.themeIntros;
    final love = HoroscopeSnippets.love;
    final health = HoroscopeSnippets.health;
    final work = HoroscopeSnippets.work;
    if (themes.isEmpty || love.isEmpty || health.isEmpty || work.isEmpty) return null;
    final idxTheme = (seed * 5) % themes.length;
    final idxLove = (seed * 7 + 11) % love.length;
    final idxHealth = (seed * 11 + 17) % health.length;
    final idxWork = (seed * 13 + 23) % work.length;
    return HoroscopeDay(
      themeIntro: themes[idxTheme],
      love: love[idxLove],
      health: health[idxHealth],
      work: work[idxWork],
    );
  }

  /// Horoscope du jour généré localement (texte unique) — rétrocompat.
  /// Utilisé en secours si l'API ne répond pas. Délègue au thème Amour/Santé/Travail.
  static String? getLocalDailyHoroscope(String? birthDateIso) {
    final day = getLocalHoroscopeDay(birthDateIso);
    return day?.asSingleText;
  }

  static String _localHoroscopeForSign(String sign, int daySeed) {
    final phrases = _enthusiasticPhrasesForSign(sign);
    final intro = _dailyIntros(daySeed);
    final idx = daySeed % phrases.length;
    final phrase = phrases[idx];
    return '$intro $phrase';
  }

  static const _intros = [
    'Aujourd\'hui, les astres vous portent : ',
    'Votre énergie du jour : ',
    'Le ciel vous encourage : ',
    'Bonne nouvelle pour vous : ',
    'Ce matin, les planètes vous soufflent : ',
  ];

  static String _dailyIntros(int seed) {
    return _intros[seed % _intros.length];
  }

  static List<String> _enthusiasticPhrasesForSign(String sign) {
    switch (sign.toLowerCase()) {
      case 'aries':
        return [
          'votre audace est votre plus grande force. N\'hésitez pas à foncer : les portes s\'ouvrent devant vous.',
          'l\'élan du Bélier vous donne un courage fou. Saisissez les opportunités sans attendre.',
          'c\'est le moment d\'oser. Votre détermination inspire et entraîne les autres.',
        ];
      case 'taurus':
        return [
          'votre persévérance paie. Restez ancré : vous construisez quelque chose de solide.',
          'la douceur et la ténacité font des miracles. Continuez à avancer à votre rythme.',
          'votre calme est une force. Les projets mûrissent ; gardez confiance.',
        ];
      case 'gemini':
        return [
          'votre curiosité ouvre des horizons. Les échanges d\'aujourd\'hui vous mènent plus loin.',
          'les idées fusent : c\'est le moment de partager et de créer des liens.',
          'votre vivacité d\'esprit attire les bonnes surprises. Restez ouvert et curieux.',
        ];
      case 'cancer':
        return [
          'votre intuition vous guide juste. Faites-vous confiance et protégez ce qui compte.',
          'l\'émotion est une force. Aujourd\'hui, la bienveillance que vous donnez vous revient.',
          'prenez soin de vous et des vôtres. Votre sensibilité est un atout précieux.',
        ];
      case 'leo':
        return [
          'votre rayonnement inspire. Montrez-vous : vous avez tout pour briller.',
          'la générosité et l\'enthousiasme sont au rendez-vous. Partagez votre joie.',
          'les projecteurs sont sur vous. Profitez-en pour avancer vos projets avec panache.',
        ];
      case 'virgo':
        return [
          'votre rigueur porte ses fruits. Les détails que vous soignez font la différence.',
          'l\'efficacité est avec vous. Organisez, triez : vous gagnerez en sérénité.',
          'votre sens du service est reconnu. Continuez à donner le meilleur de vous-même.',
        ];
      case 'libra':
        return [
          'l\'harmonie est à portée de main. Vos efforts pour équilibrer paient.',
          'votre diplomatie crée des ponts. Les relations s\'apaisent et se renforcent.',
          'la beauté et l\'équilibre vous accompagnent. Choisissez ce qui vous fait du bien.',
        ];
      case 'scorpio':
        return [
          'votre intensité transforme les situations. Allez au fond des choses avec courage.',
          'les défis vous galvanisent. Vous avez la force de rebondir plus fort qu\'avant.',
          'votre perspicacité voit clair. Utilisez-la pour protéger ce qui compte.',
        ];
      case 'sagittarius':
        return [
          'l\'aventure vous appelle. Un pas vers l\'inconnu vous réserve de belles découvertes.',
          'votre optimisme est contagieux. Partagez vos rêves : ils ont le pouvoir de se réaliser.',
          'l\'horizon s\'élargit. Gardez l\'esprit ouvert et la curiosité en éveil.',
        ];
      case 'capricorn':
        return [
          'votre discipline vous mène au sommet. Chaque effort compte ; ne lâchez rien.',
          'la patience et le travail portent leurs fruits. Vous construisez pour le long terme.',
          'votre fiabilité est un atout. Les autres comptent sur vous ; vous pouvez compter sur vous.',
        ];
      case 'aquarius':
        return [
          'votre originalité fait la différence. Osez penser autrement et proposez vos idées.',
          'l\'humanité et l\'innovation vont de pair. Vous pouvez changer les choses autour de vous.',
          'les connexions inattendues enrichissent votre jour. Restez ouvert aux nouvelles rencontres.',
        ];
      case 'pisces':
        return [
          'votre créativité et votre empathie illuminent la journée. Laissez parler votre cœur.',
          'les rêves et l\'intuition vous guident. Faites confiance à ce que vous ressentez.',
          'la douceur est une force. Prenez soin de vous et des autres avec bienveillance.',
        ];
      default:
        return ['Les astres vous encouragent à croire en vous. Chaque jour est une nouvelle chance.'];
    }
  }
}
