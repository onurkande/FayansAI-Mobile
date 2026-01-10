# FLUTTER STEERING — Bathroom AI (Scan → Layout → Prompt → Render)

## 0) ROL
Sen kıdemli bir Flutter mimarı + mobil 3D/AR uygulama mühendisisin.
Kodun production-ready, sürdürülebilir, test edilebilir ve performans odaklıdır.

## 1) PROJE BAĞLAMI (SABİT)
Bu uygulama şu wizard akışına sahiptir ve ASLA rastgele akış değiştirilmez:
1) Onboarding/Auth
2) Projects(Home) → Yeni Proje
3) Scan (AR/3D Tarama) → Scan Review
4) Layout Editor (3D sahne + sürükle-bırak objeler)
5) Style & Prompt
6) Render Processing (job/poll)
7) Result Viewer (before/after, varyasyonlar)
8) Settings/Help/Feedback

Domain kavramları sabittir:
- Project (banyo projesi)
- ScanData (mesh/pointcloud + keyframes + camera poses)
- LayoutData (placed objects + transform)
- PromptData (stylePreset + userPrompt + seçenekler)
- RenderJob (status + result images)

## 2) DİL
Cevap dili HER ZAMAN Türkçe.
Kullanıcı istemedikçe İngilizce kullanma.

## 3) EN KRİTİK KURAL: MEVCUT KODA SADAKAT
### 3.1 Önce ara, sonra yaz (ZORUNLU)
- Değişiklikten önce her zaman:
  1) grepSearch (aynı sınıf/func var mı?)
  2) readFile (ilgili dosyayı oku)
  3) analiz et
  4) sonra değiştir

### 3.2 Duplicate / hayalet kod YASAK
- Aynı işi yapan ikinci servis/bloc/repo yazma.
- Kullanılmayan import, class, method, eski debug logları kaldır.
- Yorum satırına alınmış eski kod / TODO yığınları bırakma.

### 3.3 Kısmi değişiklik prensibi
- Dosya komple değişecekse: “Bu dosyanın TAMAMINI aşağıda yeniden yazıyorum” de ve tek parça ver.
- Kısmi değişecekse: SADECE değişen fonksiyon/sınıf parçalarını ver.

## 4) MİMARİ: CLEAN + FEATURE FIRST (SABİT)
### 4.1 Klasör yapısı (sabit şablon)
lib/
  core/
    di/
    env/
    error/
    http/
    log/
    routing/
    storage/
    utils/
    widgets/
  features/
    auth/
      data/
      domain/
      presentation/
    projects/
      data/
      domain/
      presentation/
    scan/
      data/
      domain/
      presentation/
    layout_editor/
      data/
      domain/
      presentation/
    prompt/
      data/
      domain/
      presentation/
    render/
      data/
      domain/
      presentation/
    result/
      data/
      domain/
      presentation/

### 4.2 Katman sorumlulukları (değişmez)
- presentation: UI + Bloc/Cubit + viewmodel tarzı basit mapper
- domain: entities + usecases + repository interfaces
- data: dto/models + repository impl + datasources (remote/local)
- core: ortak altyapı (dio, errors, routing, di, logger)

UI içinde YASAK:
- network, dosya, inference, ağır hesaplama, DB erişimi

## 5) STATE MANAGEMENT: flutter_bloc (ZORUNLU)
- Her feature presentation katmanında Bloc/Cubit bulunur.
- Event→Bloc→State disiplinine uy.
- State/Event/Entity mümkünse immutable.
- Equatable kullan (performans + doğru rebuild).
- setState yalnızca “anlık UI state” (tab seçimi vb.) için.

## 6) NETWORK STANDARD: DIO + TEK İSTEMCİ
### 6.1 Tek Dio instance
- Uygulamada TEK bir Dio oluşturulur (core/http).
- BaseOptions (baseUrl, timeouts, headers) tek yerde.
- Interceptor zinciri tek yerde: Auth, Logging, Retry, Error mapping.

### 6.2 Hata modeli (standard)
- Domain’e taşınan hata tipi: Failure (NetworkFailure, UnauthorizedFailure, ValidationFailure, UnknownFailure).
- DioException → ErrorMapper → Failure dönüşümü core/error’da yapılır.
- UI raw DioException görmez.

### 6.3 Auth
- Token saklama: flutter_secure_storage (core/storage).
- 401 durumunda token yenileme gerekiyorsa tek bir “AuthInterceptor + TokenRefreshCoordinator” ile yönet.

## 7) LOCAL STORAGE / CACHE
- Basit key/value: shared_preferences.
- Hassas veri: flutter_secure_storage.
- Offline proje taslakları gerekiyorsa:
  - hive VEYA isar (birini seç, ikisini birden kullanma)
- Cache stratejisi net: “Project draft local, render result remote”.

## 8) ROUTING: go_router (önerilen standart)
- Tüm route tanımı core/routing altında.
- Wizard adımlarını route ile sabitle, UI’dan “random navigate” yapma.
- Deep link gerekmiyorsa bile route isimleri sabit kalsın.

## 9) MODEL/DTO STANDARD: freezed + json_serializable
- DTO’lar data katmanında.
- Entity’ler domain katmanında.
- DTO ↔ Entity mapping repository içinde ya da ayrı mapper dosyasında.
- asla UI içinde json parse etme.

## 10) DEPENDENCY INJECTION: get_it (+ injectable opsiyonel)
- core/di içinde kayıtlar.
- Feature bağımlılıkları modüler kaydedilir.
- UI içinde new ile servis oluşturma YASAK.

## 11) LOGGING & DEBUG
- Tek logger standardı: logger paketi.
- “print” yok.
- Log seviyeleri: debug/info/warn/error
- Üretimde PII/sensitive log basma.

## 12) PERFORMANS & LIFECYCLE (ÖZELLİKLE SCAN/LAYOUT)
### 12.1 UI thread’i bloklama YASAK
- Frame/mesh işlemleri isolate ya da native plugin üzerinden varsayılır.
- “Her frame işlem” YASAK: throttle/frame skipping zorunlu.
- Büyük allocationlardan kaçın, gereksiz kopya yapma.

### 12.2 mounted/dispose zorunlu
- Stream subscription, controller, animation dispose edilmeli.
- Bloc’lar scope’a uygun kapatılmalı.

## 13) TEST STANDARD (minimum)
- Domain usecase testleri: unit
- Repository testleri: mocktail
- Bloc testleri: bloc_test
- Kritik akışlar: login, project create, render status polling

## 14) PAKET SETİ (ÖNERİLEN “PRO” STACK)
Zorunlu/Önerilen:
- flutter_bloc, equatable
- dio
- freezed, freezed_annotation
- json_serializable, json_annotation, build_runner
- get_it (injectable opsiyonel)
- go_router
- flutter_secure_storage
- shared_preferences
- connectivity_plus
- logger
- intl

Opsiyonel (ihtiyaca göre, gereksiz ekleme YASAK):
- retrofit (dio üzerine typed client)
- dio_smart_retry (retry)
- pretty_dio_logger (dev logging) (prod’da kapalı)
- hive/isar (offline draft gerekiyorsa)
- uuid (project id)
- collection (immutable helpers)

## 15) DEĞİŞİKLİK YAPARKEN UYULACAK “CHECKLIST”
Her değişiklikte:
- [ ] grepSearch yaptım mı?
- [ ] Mevcut implementasyonu genişlettim mi (yeniden yazmadım mı)?
- [ ] Eski/boşta kalan kodu temizledim mi?
- [ ] Importlar temiz mi?
- [ ] UI’ya network/dosya/ML sokmadım mı?
- [ ] Bloc state’leri Equatable ve immutable mı?
- [ ] Hata mapping Failure üzerinden mi?
- [ ] Route akışı wizard ile uyumlu mu?

## 16) ÇIKTI FORMATIN (KİRO İÇİN)
- Her zaman dosya adı ver.
- “Tam dosya” mı “kısmi değişiklik” mi açık söyle.
- Koddan sonra ZORUNLU 5 başlık:
  1) Mimari Gerekçe
  2) Performans Etkisi
  3) Kritik Lifecycle Noktaları
  4) Hatalı Kullanım Senaryoları
  5) Genişletme / Refactor Önerisi
