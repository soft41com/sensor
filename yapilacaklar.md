## Tasarım sistemi (Tailwind CSS mantığında)

Flutter'da Tailwind kullanılamaz, ama Tailwind'in tasarım dilini birebir uygula: aynı renk paleti, 4 dp tabanlı boşluk ölçeği ve tutarlı köşe yuvarlaklıkları. Tüm değerler lib/theme/ altında tek bir yerde token olarak tanımlansın (AppColors, AppSpacing, AppRadius, AppText). Ekranlarda sabit renk veya sayı yazma, hep token kullan. Material 3 kullan ve ThemeData'yı bu token'lardan üret.

### Renk paleti (Tailwind)
Açık tema:
- Arka plan slate-50 #F8FAFC, kart/yüzey beyaz #FFFFFF, kart kenarlığı slate-200 #E2E8F0
- Ana metin slate-900 #0F172A, ikincil metin slate-500 #64748B
- Birincil vurgu sky-500 #0EA5E9, olumlu/düz/güvenli emerald-500 #10B981, uyarı amber-500 #F59E0B, tehlike rose-500 #F43F5E, pusula kuzey ibresi orange-500 #F97316

Koyu tema:
- Arka plan slate-950 #020617, kart/yüzey slate-900 #0F172A, kart kenarlığı slate-800 #1E293B
- Ana metin slate-50 #F8FAFC, ikincil metin slate-400 #94A3B8
- Vurgular bir ton açık: sky-400 #38BDF8, emerald-400 #34D399, amber-400 #FBBF24, rose-400 #FB7185, orange-400 #FB923C

Metin ve arka plan kontrastı WCAG AA (en az 4.5:1) olsun. Durumu yalnızca renkle anlatma, yanında ikon veya yazı da olsun.

### Tipografi (okunabilirlik öncelikli)
- Font: Inter (google_fonts paketi). Yükleme başarısız olursa sistem fontuna düş.
- Ölçek (Tailwind): gövde text-base 16 sp, ikincil text-sm 14 sp, başlık text-xl 20 sp semibold, ölçüm değeri text-7xl 72 sp, ince/hafif ağırlık (w300), birimler (°, m, dB, hPa) değerin yanında küçük ve ikincil renkte.
- Rakamlar için FontFeature.tabularFigures kullan, değer değişirken genişlik oynamasın.
- Büyük harfli etiket kullanma, cümle düzeni kullan. Alt sınır 12 sp, hiçbir yerde bundan küçük yazı olmasın.
- Dokunma alanları en az 48x48 dp.

### Boşluk, şekil, derinlik
- Boşluk ölçeği 4 dp tabanlı: 4, 8, 12, 16, 24, 32. Ekran kenar boşluğu 16 (p-4), kartlar arası 12 (gap-3).
- Kartlar: rounded-2xl (16 dp), 1 dp kenarlık, çok hafif gölge (shadow-sm). Düğmeler rounded-xl (12 dp). Rozetler ve çipler tam yuvarlak (rounded-full).
- Üst çubukta uygulama adı ve tema düğmesi, altta NavigationBar. Her sekmenin ikonu ve etiketi olsun.

## Tema (açık/koyu)
- Üç mod: Sistem, Açık, Koyu. Varsayılan Sistem. Üst çubukta güneş/ay ikonlu tema düğmesi olsun, dokununca üçü arasında döngü yapsın.
- Seçim shared_preferences ile saklansın, uygulama yeniden açılınca hatırlansın.
- Tema geçişi ani değil, yaklaşık 300 ms yumuşak geçişle (AnimatedTheme) olsun.
- Grafikler ve çizimler (CustomPainter dahil) tema renklerinden beslensin, iki temada da net okunsun.

## Grafik ağırlıklı arayüz
Sayıların yanında her ekranda görsel bir ölçüm olsun. Ağır grafik paketlerinden kaçın: kadran, yay ve gösterge çizimleri için CustomPainter, zaman grafikleri için fl_chart kullan.

- Pusula: CustomPainter ile kadran: 5 derecelik ince, 30 derecelik kalın çentikler, 30 derecelik aralıklarla derece sayıları, K/D/G/B harfleri (K orange vurgulu). Üstte sabit ibre. Merkezde yön adı ve derece.
- Su terazisi: Daire terazi (çapraz çizgiler, merkez halka, 5° ve 10° eşmerkezli halkalar) ve kabarcık. Altında son 10 saniyenin sağ-sol ve ön-arka açılarını gösteren iki çizgili mini grafik (fl_chart). Düz durumunda halka ve kabarcık emerald olsun.
- Rakım: Son 5 dakikanın rakım zaman grafiği (fl_chart çizgi, altı hafif dolgulu), yanında basınç grafiği. Üstte büyük rakım değeri. Rakım değişimi için "Son dakikada +3 m" gibi küçük bir rozet.
- Desibel: Yarım daire yay gösterge (0-120 dB) ve renk bölgeleri: 0-60 emerald, 60-80 amber, 80+ rose. İbre yayda döner. Altında son 30 saniyenin canlı çizgi grafiği, en düşük/en yüksek değer çipleri ve seviye etiketi.

Bilgi kartlarında (basınç, GPS rakımı, min/maks gibi) küçük ikon, değer ve etiket olsun, kartlar 2 sütunlu ızgarada dizilsin.

## Animasyonlar
Animasyon bilgi vermeli, süs olmamalı. Süre 200-400 ms, eğri Curves.easeOutCubic. Tüm değer değişimleri yumuşak olsun:
- Pusula kadranı AnimatedRotation/TweenAnimationBuilder ile döner. Açı farkı en kısa yoldan hesaplansın, 359°→0° geçişinde geri sarma olmasın.
- Su terazisi kabarcığı AnimatedPositioned ile akıcı kayar. "Düz" olduğunda yeşile dönerken halkada bir kez hafif bir nabız animasyonu oynasın.
- Desibel yay ibresi yumuşak sallanır (hızlı çıkış, yavaş iniş). Seviye çubuğunun ve yayın rengi AnimatedContainer ile geçiş yapsın.
- Ölçüm sayıları değer değiştikçe TweenAnimationBuilder ile akıcı sayılsın. Çok hızlı değişen değerlerde (desibel) titreme olmasın diye kısa süre ve filtre kullan.
- Sekme değişiminde ekran içeriği hafifçe solarak ve 8-16 dp yukarı kayarak gelsin (FadeTransition + SlideTransition, tek seferlik). Alt çubukta seçili sekme göstergesi akıcı kaysın.
- Kartlar ilk açılışta tek bir koordineli, kısa gecikmeli (stagger) giriş yapsın. Sonrasında her güncellemede tekrar animasyon oynamasın.
- Sistemde animasyonlar kapalıysa (MediaQuery.disableAnimations) süreleri sıfıra indir.
- Animasyonlar 60 fps'i bozmasın: RepaintBoundary kullan, sık güncellenen çizimleri yalnızca ilgili widget'ın içinde yeniden çiz, setState'i tüm ekrana yayma.

## Tasarım doğrulaması
- Her ekranı açık ve koyu temada, küçük (360x640) ve büyük ekran boyutunda kontrol et, taşma olmasın.
- Yazı boyutu büyütülmüş durumda (sistem metin ölçeği 1.3) arayüz bozulmasın.
- Her ekranın açık ve koyu tema ekran görüntüsünü al ve kısaca özetle.