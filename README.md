# Sensör

Tailwind CSS tasarım token'ları ve Material 3 ile geliştirilmiş Flutter sensör araç seti: **Pusula**, **Su terazisi**, **Rakım** ve **Desibel**.

## Özellikler

- **Tasarım sistemi (`lib/theme/`)**: Tailwind açık/koyu renk paleti, 4 dp boşluk ölçeği, `Inter` tipografi (`tabularFigures`, alt sınır `12 sp`), WCAG AA kontrastlı durum rozetleri ve `shared_preferences` ile saklanan Sistem / Açık / Koyu tema geçişi (`300 ms AnimatedTheme`).
- **Pusula**: `CustomPainter` kadran (5°/30° çentikler, 30° derece sayıları, turuncu `K` vurgusu, sabit üst ibre), `359° → 0°` geri sarmasız en kısa açı dönüşü ve 2 sütunlu manyetik alan kartları.
- **Su terazisi**: Daire terazi (`5°`/`10°` halkalar, `AnimatedPositioned` kabarcık, düz olduğunda emerald nabız animasyonu), sıfırlama kalibrasyonu ve son 10 saniye iki çizgili `fl_chart` grafiği.
- **Rakım**: Barometrik rakım + GPS rakımı, 1 dakikalık değişim rozeti ve son 5 dakikanın rakım & basınç `fl_chart` grafikleri.
- **Desibel**: `0–120 dB` yarım daire yay gösterge (`emerald`/`amber`/`rose`), hızlı çıkış / yavaş iniş filtreli ibre, `AnimatedContainer` seviye çubuğu, en düşük/ortalama/en yüksek çipleri ve son 30 saniye canlı grafik.

## Geliştirme ve Derleme

```bash
flutter pub get
flutter test
flutter run
flutter build apk --release
```
