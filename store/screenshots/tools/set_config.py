# -*- coding: utf-8 -*-
"""Copy lifted from store/make_store_graphics.py so the gates can read it.

Extracted by AST from the repo's own compositor, not retyped. The frames are
drawn by store/make_store_graphics.py. This file is the copy side only, so the gates run without a renderer.
"""

T = {'en': {'h': [('Pass your', 'Security+ exam'),
              ('Every answer', 'explained'),
              ('Practice like', 'exam day'),
              ('Track your', 'readiness'),
              ('Real sources.', 'Real prep.')],
        'c1': [('2,300+', 'original questions'),
               ('Five domains', 'all covered')],
        'c2': [('SY0-801 V8', 'objectives cited')],
        'c3': [('750/900', 'the real pass mark')],
        'c4': [('74%', 'accuracy'), ('75/90', 'full mock passed')],
        't5': [('2,300+', 'original practice questions'),
               ('SY0-801', 'a source for every answer'),
               ('Works offline', 'no account needed'),
               ('Arabic and Spanish', 'interface languages')],
        'note': 'Original practice questions. Not official exam questions. '
                'Questions are in English.',
        'fg1': 'Pass your Security+ exam',
        'fg2': '2,300+ original questions'},
 'ar': {'h': [('اجتز اختبار', 'Security+ بثقة'),
              ('كل إجابة', 'مع شرحها'),
              ('تدرّب كأنه', 'يوم الامتحان'),
              ('تابع', 'جاهزيتك'),
              ('مصادر حقيقية.', 'تحضير حقيقي.')],
        'c1': [('٢٣٠٠+', 'سؤال تدريب أصلي'),
               ('المجالات الخمسة', 'كلها مغطاة')],
        'c2': [('SY0-801 V8', 'أهداف الاختبار مذكورة')],
        'c3': [('٧٥٠/٩٠٠', 'درجة النجاح الحقيقية')],
        'c4': [('٧٤٪', 'نسبة الدقة'), ('٧٥/٩٠', 'محاكاة كاملة ناجحة')],
        't5': [('٢٣٠٠+', 'سؤال تدريب أصلي'),
               ('SY0-801', 'مصدر لكل إجابة'),
               ('بدون إنترنت', 'ولا حاجة لحساب'),
               ('العربية والإسبانية', 'لغتا الواجهة')],
        'note': 'أسئلة تدريب أصلية وليست أسئلة الامتحان الرسمية. والأسئلة '
                'بالإنجليزية.',
        'fg1': 'اجتز اختبار Security+',
        'fg2': 'أكثر من ٢٣٠٠ سؤال تدريب أصلي'},
 'es': {'h': [('Pasa tu', 'examen Security+'),
              ('Cada respuesta', 'explicada'),
              ('Practica como', 'el día del examen'),
              ('Sigue tu', 'preparación'),
              ('Fuentes reales.', 'Preparación real.')],
        'c1': [('2,300+', 'preguntas originales'),
               ('Cinco dominios', 'todos cubiertos')],
        'c2': [('SY0-801 V8', 'objetivos citados')],
        'c3': [('750/900', 'la nota real de aprobado')],
        'c4': [('74%', 'de acierto'), ('75/90', 'simulacro aprobado')],
        't5': [('2,300+', 'preguntas originales'),
               ('SY0-801', 'una fuente por respuesta'),
               ('Sin conexión', 'sin cuenta')],
        'note': 'Preguntas originales. No son preguntas oficiales. Las '
                'preguntas están en inglés.',
        'fg1': 'Pasa tu examen Security+',
        'fg2': '2,300+ preguntas originales'}}



def _flat(x):
    if isinstance(x, str):
        return [x]
    if isinstance(x, dict):
        out = []
        for y in x.values():
            out += _flat(y)
        return out
    if isinstance(x, (list, tuple)):
        out = []
        for y in x:
            out += _flat(y)
        return out
    return []


def as_frames():
    frames = []
    for name, val in list(globals().items()):
        if name.startswith("_") or not isinstance(val, (dict, list)) or not val:
            continue
        pairs = val.items() if isinstance(val, dict) else [("", val)]
        for lang, rows in pairs:
            if isinstance(rows, dict):
                texts = _flat(rows)
                if texts:
                    frames.append({"lang": str(lang), "pill": texts[0], "sub": " ".join(texts[1:]),
                                   "lines": [[(t, True)] for t in texts[1:]]})
                continue
            if not isinstance(rows, (list, tuple)):
                continue
            for row in rows:
                t = _flat(row)
                if not t:
                    continue
                frames.append({"lang": str(lang), "pill": t[0], "sub": " ".join(t[1:]),
                               "lines": [[(x, True)] for x in t[1:]]})
    return frames


def as_brand():
    return {"brand": {}}
