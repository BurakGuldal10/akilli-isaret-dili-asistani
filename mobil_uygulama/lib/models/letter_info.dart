/// 23 harflik Türk İşaret Dili (Türkçe özel karakterler hariç) veri modeli
class LetterInfo {
  final String letter;
  final int handCount; // 1 veya 2 el
  final String tip;
  final String? assetPath;

  const LetterInfo({
    required this.letter,
    required this.handCount,
    required this.tip,
    this.assetPath,
  });

  /// Türkçe özel karakterler (Ç, Ğ, İ, Ö, Ş, Ü) hariç 23 harf
  static const List<String> alphabets = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H',
    'I', 'J', 'K', 'L', 'M', 'N', 'O', 'P',
    'R', 'S', 'T', 'U', 'V', 'Y', 'Z',
  ];

  static const Map<String, LetterInfo> guides = {
    'A': LetterInfo(
      letter: 'A',
      handCount: 2,
      tip: 'İki elin işaret parmakları çatı gibi birleştirilir, başparmaklar yatay tutulur.',
      assetPath: 'assets/letters/A.jpg',
    ),
    'B': LetterInfo(
      letter: 'B',
      handCount: 2,
      tip: 'İki elin parmakları daire yaparak gözlük gibi birleştirilir.',
      assetPath: 'assets/letters/B.jpg',
    ),
    'C': LetterInfo(
      letter: 'C',
      handCount: 1,
      tip: 'Parmaklar bitişik tutularak el yarım ay şeklinde bükülür.',
      assetPath: 'assets/letters/C.jpg',
    ),
    'D': LetterInfo(
      letter: 'D',
      handCount: 2,
      tip: 'Bir elin işaret parmağı dik tutulur, diğer elin iki parmağıyla yarım daire yapılır.',
      assetPath: 'assets/letters/D.jpg',
    ),
    'E': LetterInfo(
      letter: 'E',
      handCount: 2,
      tip: 'Bir elin üç parmağı yatay uzatılır, diğer el dikey olarak kenarına yaslanır.',
      assetPath: 'assets/letters/E.jpg',
    ),
    'F': LetterInfo(
      letter: 'F',
      handCount: 2,
      tip: 'Bir elin işaret parmağı dik, diğer elin iki parmağı yatay olarak üst kısmına konur.',
      assetPath: 'assets/letters/F.jpg',
    ),
    'G': LetterInfo(
      letter: 'G',
      handCount: 2,
      tip: 'Yumruk yapılan iki el üst üste gelecek şekilde konumlandırılır.',
      assetPath: 'assets/letters/G.jpg',
    ),
    'H': LetterInfo(
      letter: 'H',
      handCount: 2,
      tip: 'İki elin işaret parmakları dik, başparmaklar ortada birbirine değecek şekilde tutulur.',
      assetPath: 'assets/letters/H.jpg',
    ),
    'I': LetterInfo(
      letter: 'I',
      handCount: 1,
      tip: 'İşaret parmağı yukarı doğru dik olarak uzatılır, diğer parmaklar kapatılır.',
      assetPath: 'assets/letters/I.jpg',
    ),
    'J': LetterInfo(
      letter: 'J',
      handCount: 1,
      tip: 'İşaret veya serçe parmakla havada J kavisi çizilir.',
      assetPath: 'assets/letters/J.jpg',
    ),
    'K': LetterInfo(
      letter: 'K',
      handCount: 2,
      tip: 'Bir elin işaret parmağı dik tutulur, diğer elin iki parmağı açılı olarak ortasına değdirilir.',
      assetPath: 'assets/letters/K.jpg',
    ),
    'L': LetterInfo(
      letter: 'L',
      handCount: 1,
      tip: 'Başparmak ve işaret parmağı 90 derece açıyla L şekli oluşturur.',
      assetPath: 'assets/letters/L.jpg',
    ),
    'M': LetterInfo(
      letter: 'M',
      handCount: 2,
      tip: 'İki elin üçer parmağı aşağı veya karşıya bakacak şekilde yan yana getirilir.',
      assetPath: 'assets/letters/M.jpg',
    ),
    'N': LetterInfo(
      letter: 'N',
      handCount: 2,
      tip: 'İki elin ikişer parmağı yan yana getirilerek N formu oluşturulur.',
      assetPath: 'assets/letters/N.jpg',
    ),
    'O': LetterInfo(
      letter: 'O',
      handCount: 1,
      tip: 'Parmak uçları başparmakla birleştirilerek tam bir daire (O) yapılır.',
      assetPath: 'assets/letters/O.jpg',
    ),
    'P': LetterInfo(
      letter: 'P',
      handCount: 2,
      tip: 'Bir elin işaret parmağı dik tutulur, diğer elin parmaklarıyla üst kısmında halka yapılır.',
    ),
    'R': LetterInfo(
      letter: 'R',
      handCount: 2,
      tip: 'P harfine benzer şekilde ikinci elin parmağı aşağı doğru uzatılır.',
      assetPath: 'assets/letters/R.jpg',
    ),
    'S': LetterInfo(
      letter: 'S',
      handCount: 2,
      tip: 'İki el C şeklinde kıvrılarak ters yönlü S kıvrımı oluşturacak şekilde üst üste tutulur.',
    ),
    'T': LetterInfo(
      letter: 'T',
      handCount: 2,
      tip: 'Bir elin işaret parmağı dikey, diğer elin işaret parmağı onun üstüne yatay konarak T yapılır.',
    ),
    'U': LetterInfo(
      letter: 'U',
      handCount: 1,
      tip: 'Başparmak ve işaret parmağı yukarı bakacak şekilde U açıklığı oluşturur.',
    ),
    'V': LetterInfo(
      letter: 'V',
      handCount: 1,
      tip: 'İşaret ve orta parmak açılarak V işareti yapılır.',
    ),
    'Y': LetterInfo(
      letter: 'Y',
      handCount: 2,
      tip: 'Bir el V şeklinde açılır, diğer elin işaret parmağı alt birleşim noktasına konur.',
    ),
    'Z': LetterInfo(
      letter: 'Z',
      handCount: 2,
      tip: 'Ellerle Z harfinin köşeli zikzak formu oluşturulur.',
    ),
  };
}
