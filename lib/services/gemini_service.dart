import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../core/secrets.dart';

class GeminiService {
  static const _apiKey = Secrets.groqApiKey;
  static const _url =
      'https://api.groq.com/openai/v1/chat/completions';
  static const _model = 'llama-3.1-8b-instant';
  static const _system =
      'Sen SınıfMate uygulamasının Türkçe konuşan AI asistanısın. '
      'Türk üniversite öğrencilerine ders notları, sınavlar ve akademik konularda yardım ediyorsun. '
      'Kısa, net ve anlaşılır cevaplar ver. Türkçe konuş.';

  static Future<String> _call(List<Map<String, String>> messages) async {
    final allMessages = [
      {'role': 'system', 'content': _system},
      ...messages,
    ];
    final res = await http.post(
      Uri.parse(_url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': _model,
        'messages': allMessages,
      }),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final msg = (body['error'] as Map<String, dynamic>?)?['message'] as String?;
      throw Exception(msg ?? 'API hatası ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) return '';
    return (choices.first as Map<String, dynamic>)['message']['content']
            as String? ??
        '';
  }

  static Future<String> chat(List<Map<String, String>> history) async {
    final messages = history.map((m) {
      final role = m['role'] == 'model' ? 'assistant' : m['role']!;
      return {'role': role, 'content': m['text']!};
    }).toList();
    return _call(messages);
  }

  static Future<Map<String, dynamic>> summarizeNote(String noteContent) async {
    final prompt = '''
Aşağıdaki ders notunu analiz et ve SADECE şu formatta JSON döndür, başka hiçbir şey yazma:
{
  "summary": "2-3 cümlelik kısa özet",
  "topics": ["konu1", "konu2", "konu3"],
  "keyPoints": ["önemli nokta 1", "önemli nokta 2", "önemli nokta 3"]
}

Not içeriği:
$noteContent
''';
    final text = await _call([{'role': 'user', 'content': prompt}]);
    try {
      final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
      return jsonDecode(clean) as Map<String, dynamic>;
    } catch (_) {
      return {'summary': text, 'topics': <String>[], 'keyPoints': <String>[]};
    }
  }

  static Future<List<Map<String, dynamic>>> generateMCQ(
    String noteContent, {
    int count = 5,
  }) async {
    final prompt = '''
Aşağıdaki ders notundan $count adet çoktan seçmeli soru üret.
SADECE şu formatta JSON döndür, başka hiçbir şey yazma:
[
  {
    "question": "Soru metni?",
    "options": ["A) seçenek", "B) seçenek", "C) seçenek", "D) seçenek"],
    "correctIndex": 0,
    "explanation": "Kısa açıklama"
  }
]

Not içeriği:
$noteContent
''';
    final text = await _call([{'role': 'user', 'content': prompt}]);
    try {
      final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
      final list = jsonDecode(clean) as List<dynamic>;
      return list.map((e) => e as Map<String, dynamic>).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> searchExamSchedule({
    required String university,
    required String department,
  }) async {
    final now = DateTime.now();
    final semester = now.month >= 9 ? 'Güz' : 'Bahar';
    final year = now.month >= 9 ? now.year : now.year - 1;

    final prompt = '''
Görev: "$university" üniversitesi "$department" bölümünün $year-${year + 1} $semester dönemi vize ve final sınav programını bulmaya çalış.

Eğer bu üniversite ve bölüme ait GERÇEK, kesin sınav tarihlerini biliyorsan şu formatta JSON döndür:
[
  {
    "courseName": "Gerçek ders adı",
    "type": "Vize",
    "date": "YYYY-MM-DD",
    "time": "HH:MM",
    "room": "salon adı veya boş string"
  }
]

Önemli kurallar:
- Sadece GERÇEK, bilinen tarihleri yaz. Asla uydurma tarih üretme.
- Bilmiyorsan veya emin değilsen kesinlikle boş liste döndür: []
- JSON dışında hiçbir şey yazma.
''';
    final text = await _call([{'role': 'user', 'content': prompt}]);
    try {
      final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
      final start = clean.indexOf('[');
      final end = clean.lastIndexOf(']');
      if (start == -1 || end == -1 || end <= start) return [];
      final list =
          jsonDecode(clean.substring(start, end + 1)) as List<dynamic>;
      return list.map((e) => e as Map<String, dynamic>).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<String> extractNoteText(
    Uint8List imageBytes,
    String mimeType,
  ) async {
    final base64Image = base64Encode(imageBytes);
    final res = await http.post(
      Uri.parse(_url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'meta-llama/llama-4-scout-17b-16e-instruct',
        'messages': [
          {
            'role': 'user',
            'content': [
              {
                'type': 'image_url',
                'image_url': {
                  'url': 'data:$mimeType;base64,$base64Image',
                },
              },
              {
                'type': 'text',
                'text': 'Bu fotoğraf bir ders notu. İçindeki TÜM metni olduğu gibi çıkar. '
                    'Başlıkları, formülleri ve listeleri koru. '
                    'Sadece nottaki metni yaz, kendi yorumunu ekleme. '
                    'Görüntüde okunabilir metin yoksa sadece BOŞ yaz.',
              },
            ],
          },
        ],
      }),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final msg =
          (body['error'] as Map<String, dynamic>?)?['message'] as String?;
      throw Exception(msg ?? 'API hatası ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) return '';
    final text = (choices.first as Map<String, dynamic>)['message']
        ['content'] as String? ?? '';
    return text.trim() == 'BOŞ' ? '' : text.trim();
  }

  static Future<List<Map<String, dynamic>>> analyzeGradeScreenshot(
    Uint8List imageBytes,
    String mimeType,
  ) async {
    final base64Image = base64Encode(imageBytes);
    final res = await http.post(
      Uri.parse(_url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'meta-llama/llama-4-scout-17b-16e-instruct',
        'messages': [
          {
            'role': 'system',
            'content':
                'Sen bir Türk üniversite not sistemi analistisisin. Görüntülerden ders notlarını çıkarırsın.',
          },
          {
            'role': 'user',
            'content': [
              {
                'type': 'image_url',
                'image_url': {
                  'url': 'data:$mimeType;base64,$base64Image',
                },
              },
              {
                'type': 'text',
                'text': '''Bu görüntüde bir üniversite not dökümü veya transkript var.
Dersleri analiz et ve SADECE şu formatta JSON döndür, başka hiçbir şey yazma:
[
  {
    "name": "Ders adı",
    "akts": 3,
    "harfNotu": "BB",
    "vizeNotu": 75,
    "finalNotu": 80
  }
]
Kurallar:
- harfNotu şunlardan biri olmalı: AA, BA, BB, CB, CC, DC, DD, FD, FF
- akts sayı olmalı (1-12 arası), bilinmiyorsa 3 yaz
- vizeNotu ve finalNotu bilinmiyorsa null yaz
- Eğer not dökümü bulamazsan sadece [] döndür''',
              },
            ],
          },
        ],
      }),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final msg =
          (body['error'] as Map<String, dynamic>?)?['message'] as String?;
      throw Exception(msg ?? 'API hatası ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) return [];
    final text = (choices.first as Map<String, dynamic>)['message']
        ['content'] as String? ?? '';
    try {
      final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
      final start = clean.indexOf('[');
      final end = clean.lastIndexOf(']');
      if (start == -1 || end == -1 || end <= start) return [];
      final list = jsonDecode(clean.substring(start, end + 1)) as List<dynamic>;
      return list.map((e) => e as Map<String, dynamic>).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> analyzePdfSchedule(
    String pdfText,
  ) async {
    final prompt = '''
Aşağıdaki metin bir üniversite sınav programı PDF dosyasından çıkarıldı.
Sınav bilgilerini bul ve SADECE şu formatta JSON döndür, başka hiçbir şey yazma:
[
  {
    "courseName": "Ders adı",
    "type": "Vize veya Final",
    "date": "YYYY-MM-DD",
    "time": "HH:MM",
    "room": "salon adı veya boş string"
  }
]

Kurallar:
- Tarih formatı mutlaka YYYY-MM-DD olsun
- type değeri sadece "Vize" veya "Final" olsun
- Emin olmadığın tarihleri atla
- JSON dışında hiçbir şey yazma. Eğer sınav bulamazsan: []

PDF metni:
$pdfText
''';
    final text = await _call([{'role': 'user', 'content': prompt}]);
    try {
      final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
      final start = clean.indexOf('[');
      final end = clean.lastIndexOf(']');
      if (start == -1 || end == -1 || end <= start) return [];
      final list = jsonDecode(clean.substring(start, end + 1)) as List<dynamic>;
      return list.map((e) => e as Map<String, dynamic>).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<Map<String, String>>> generateFlashcards(
    String noteContent, {
    int count = 8,
  }) async {
    final prompt = '''
Aşağıdaki ders notundan $count adet flashcard üret.
SADECE şu formatta JSON döndür, başka hiçbir şey yazma:
[
  {"front": "Ön yüz (kavram veya soru)", "back": "Arka yüz (tanım veya cevap)"}
]

Not içeriği:
$noteContent
''';
    final text = await _call([{'role': 'user', 'content': prompt}]);
    try {
      final clean = text.replaceAll('```json', '').replaceAll('```', '').trim();
      final list = jsonDecode(clean) as List<dynamic>;
      return list.map((e) => Map<String, String>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }
}
