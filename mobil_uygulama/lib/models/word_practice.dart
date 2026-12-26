/// Ardışık kamera pratiği için tek bir kısa kelime görevi
class WordChallenge {
  final String word;
  final String hint;
  final String level;

  const WordChallenge({
    required this.word,
    required this.hint,
    required this.level,
  });

  List<String> get letters => word.split('');
}

/// 23 harflik TİD alfabesiyle (Türkçe özel karakterler hariç) uyumlu kelime seti
class WordPracticeCatalog {
  static const List<WordChallenge> challenges = [
    WordChallenge(word: 'EL', hint: '2 harf · Başlangıç', level: 'Kolay'),
    WordChallenge(word: 'SU', hint: '2 harf · Günlük', level: 'Kolay'),
    WordChallenge(word: 'AY', hint: '2 harf · Doğa', level: 'Kolay'),
    WordChallenge(word: 'EV', hint: '2 harf · Günlük', level: 'Kolay'),
    WordChallenge(word: 'AL', hint: '2 harf · Fiil', level: 'Kolay'),
    WordChallenge(word: 'OK', hint: '2 harf · Nesne', level: 'Kolay'),
    WordChallenge(word: 'YOL', hint: '3 harf · Ulaşım', level: 'Orta'),
    WordChallenge(word: 'KAR', hint: '3 harf · Doğa', level: 'Orta'),
    WordChallenge(word: 'CAN', hint: '3 harf · Temel', level: 'Orta'),
    WordChallenge(word: 'YAZ', hint: '3 harf · Mevsim', level: 'Orta'),
    WordChallenge(word: 'KALE', hint: '4 harf · Yapı', level: 'İleri'),
    WordChallenge(word: 'MASA', hint: '4 harf · Eşya', level: 'İleri'),
    WordChallenge(word: 'ORDU', hint: '4 harf · Şehir', level: 'İleri'),
    WordChallenge(word: 'YUVA', hint: '4 harf · Yaşam', level: 'İleri'),
  ];
}
