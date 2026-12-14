# AGENTS.md — Peridrama üzerinde çalışan yapay zekâ ajanları için kurallar

Bu dosya OpenCode, Claude ve benzeri kodlama ajanları içindir.

## Önce oku
1. `documentation/source/PERIDRAMA_DUZELTMELER.md` (çelişkilerde bu dosya geçerlidir)
2. `documentation/DECISION_LOG.md` (onaylanmış kararlar)
3. `documentation/TASKS.md` (nerede kalındı)
4. Gerekirse `documentation/source/` altındaki üç ana belge

## Değiştirilemez ilkeler (değiştirmek için kullanıcı onayı gerekir)
- Oyunun adı **Peridrama**.
- Oyuncu etkiler, karakter düşünür, karakter karar verir. Oyuncu her kararı kontrol etmez.
- Temel oyun tek oyunculu ve çevrimdışı çalışır; çok oyunculu isteğe bağlı, en fazla 2 oyuncu.
- Ücretli AI API'si, zorunlu sunucu, zorunlu reklam, gerçek parayla avantaj yok.
- Altı mod aynı simülasyon çekirdeğini kullanır; mod başına ayrı kod yazılmaz.
- Alt navigasyonda beş yaşam alanı: oturma odası, mutfak, yatak odası, banyo, bahçe.
- Standart yaşam 30 gün; yaşam süresi otomatik ölüm tarihi değildir.
- Günlük karakterindir: oyuncu okur, düzenleyemez.

## Çalışma kuralları
- Kullanıcı dosyalarını ve kayıtlarını silme. Kayıt kodu veriyi silmez, kenara alır.
- Sabit değerleri koda değil `data/configurations/*.json` içine yaz.
- Simülasyon sınıfları (`scripts/simulation`, `scripts/ai`, `scripts/memory`) autoload'a ve
  sahneye bağımlı olmamalı; böylece `tests/run_tests.gd` ile test edilebilirler.
- Her yeni sistem için `tests/run_tests.gd` içine test ekle ve çalıştır.
- Görünen her buton gerçek bir işlev taşımalı. Olmayan özelliği varmış gibi gösterme.
- Bir aşama bitince `TASKS.md`, `CHANGELOG.md` ve gerekirse `DECISION_LOG.md` güncelle.
- Raporda: yapılanlar, değişen dosyalar, geçen/başarısız testler, kalan sorunlar, sıradaki adım.

## Kod stili
- GDScript, girinti sekme (tab). Tür belirteçleri kullan (`var x: float`).
- Sınıf adları PascalCase (`class_name`), dosyalar snake_case.
- Kişilik eksenleri −1..+1, ihtiyaçlar 0..100 (100 = karşılanmış), duygular ve ilişki boyutları 0..1.
- Görünüm kodu (`scripts/ui/views`) simülasyonu yalnızca okur; simülasyon görünüme bağımlı olamaz.
- Kayıt biçimi değişirse `CharacterData.DATA_VERSION` artır, eski sürümden geçiş yaz ve test et.
