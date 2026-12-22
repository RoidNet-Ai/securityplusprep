/// Localised display form of a question's source citation.
///
/// The bank stores citations in English ("SY0-801 objective 2.6 (...);
/// original wording"). Codes and official objective titles stay as they
/// are, but the plain-English prose around them is translated so an
/// Arabic or Spanish screen never shows leftover English wording.
String localizedSource(String source, String code) {
  if (code != 'ar' && code != 'es') return source;
  var out = source;
  final fragments = code == 'ar' ? _arFragments : _esFragments;
  for (final entry in fragments.entries) {
    out = out.replaceAll(entry.key, entry.value);
  }
  if (code == 'ar') {
    out = out.replaceAllMapped(
      RegExp(r'\bdomain (\d)'),
      (m) => 'المجال ${m.group(1)}',
    );
    out = out.replaceAllMapped(
      RegExp(r'\bobjectives? ([\d.]+)'),
      (m) => 'الهدف ${m.group(1)}',
    );
  } else {
    out = out.replaceAllMapped(
      RegExp(r'\bdomain (\d)'),
      (m) => 'dominio ${m.group(1)}',
    );
    out = out.replaceAllMapped(
      RegExp(r'\bobjectives? ([\d.]+)'),
      (m) => 'objetivo ${m.group(1)}',
    );
  }
  return out;
}

const Map<String, String> _arFragments = {
  'RoidNet original practice question': 'سؤال تدريب أصلي',
  'key management practices: split knowledge, dual control':
      'ممارسات إدارة المفاتيح: تقاسم المعرفة والتحكم المزدوج',
  'formula worked out in plain Python': 'حُسبت الصيغة ببايثون',
  'worked out in plain Python': 'حُسبت ببايثون',
  'Plain arithmetic for brute-force estimates':
      'حساب بسيط لتقدير هجمات التخمين',
  'original wording': 'صياغة أصلية',
  'vendor docs': 'وثائق المورّد',
  'memorized secrets': 'الأسرار المحفوظة',
  'key length and key space': 'طول المفتاح وفضاء المفاتيح',
  'system component inventory': 'جرد مكونات النظام',
  'service name registry': 'سجل أسماء الخدمات',
  'IANA registry': 'سجل IANA',
  'FIRST CVSS specification': 'مواصفة CVSS من FIRST',
};

const Map<String, String> _esFragments = {
  'RoidNet original practice question': 'Pregunta de práctica original',
  'key management practices: split knowledge, dual control':
      'prácticas de gestión de claves: conocimiento dividido, control dual',
  'formula worked out in plain Python': 'fórmula calculada con Python',
  'worked out in plain Python': 'calculado con Python',
  'Plain arithmetic for brute-force estimates':
      'Aritmética simple para estimaciones de fuerza bruta',
  'original wording': 'redacción original',
  'vendor docs': 'documentación del fabricante',
  'memorized secrets': 'secretos memorizados',
  'key length and key space': 'longitud y espacio de la clave',
  'system component inventory': 'inventario de componentes del sistema',
  'service name registry': 'registro de nombres de servicios',
  'IANA registry': 'registro de IANA',
  'FIRST CVSS specification': 'especificación CVSS de FIRST',
};
