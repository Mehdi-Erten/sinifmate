class DersModel {
  final String id;
  final String name;
  final String harfNotu;
  final double harfPuani;
  final int akts;
  final int? vizeNotu;
  final int? finalNotu;

  const DersModel({
    required this.id,
    required this.name,
    required this.harfNotu,
    required this.harfPuani,
    required this.akts,
    this.vizeNotu,
    this.finalNotu,
  });

  double get contribution => harfPuani * akts;

  int? get donemNotu {
    if (vizeNotu == null || finalNotu == null) return null;
    return ((vizeNotu! * 0.4) + (finalNotu! * 0.6)).round();
  }

  int minFinalForPass() {
    if (vizeNotu == null) return 50;
    // DD = 1.0 puan → dönem notu min 44 olmalı
    // dönem = vize*0.4 + final*0.6
    // 44 = vize*0.4 + final*0.6 → final = (44 - vize*0.4) / 0.6
    final minDonem = 44;
    final result = (minDonem - vizeNotu! * 0.4) / 0.6;
    return result.ceil().clamp(0, 100);
  }
}
