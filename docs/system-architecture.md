# Proje Tanımı – Bu Proje Ne Yapıyor?

Bu proje, kullanıcıların mevcut banyolarını veya inşaat halindeki banyolarını telefon kamerası ile tarayarak, banyonun 3D dijital bir kopyasını oluşturmasını, ardından bu dijital ortamda duşakabin, lavabo, klozet, dolap gibi banyo elemanlarını sürükle-bırak yöntemiyle yerleştirmesini ve son adımda yapay zeka destekli modern bir banyo tasarımı oluşturmasını sağlayan bir mobil uygulamadır.

Uygulamanın temel amacı, banyo yenileme sürecini herkes için görsel, anlaşılır ve risksiz hale getirmektir. Kullanıcılar herhangi bir tadilata başlamadan önce, banyolarının yenilenmiş halini gerçekçi ve yüksek kaliteli render görüntüsü olarak görebilir.

Bu sistem:
- "Acaba nasıl durur?" sorusunu ortadan kaldırır
- Yanlış ürün, yanlış renk, yanlış yerleşim riskini azaltır
- Mimarlık veya iç mimarlık bilgisi olmayan kullanıcıların bile profesyonel görünümlü banyo tasarımları elde etmesini sağlar

Bu proje, bu süreci:
- Mobil
- Otomatik
- Yapay zeka destekli
- Görsel ve interaktif

hale getirir.

## Proje Nasıl Çalışır? (Yüksek Seviye İş Akışı)

1. Kullanıcı banyosunu telefonuyla tarar
2. Uygulama banyoyu 3D dijital bir ortama dönüştürür
3. Kullanıcı bu 3D ortamda banyo elemanlarını yerleştirir
4. Kullanıcı tasarım stilini seçer ve isterse serbest metinle tarif eder
5. Yapay zeka, bu verileri kullanarak modern ve gerçekçi bir banyo tasarımı üretir
6. Kullanıcı sonucu 2D yüksek kaliteli render olarak görür

## Kullanılan Teknolojiler (Genel Mimari)

### Mobil Uygulama

- **Flutter**
  - Tek kod tabanı ile Android ve iOS desteği
  - Yüksek performanslı ve modern UI

- **AR Teknolojileri**
  - Android: ARCore
  - iOS: ARKit

- **3D Görselleştirme**
  - Unity veya 3D render motoru entegrasyonu
  - Oda tarama, mesh oluşturma ve yerleşim editörü

### Backend (Sunucu Katmanı)

- **Laravel**
  - Kullanıcı ve proje yönetimi
  - Tarama ve yerleşim verilerinin saklanması
  - Yapay zeka işlemlerinin orkestrasyonu
  - Dosya yönetimi ve API servisleri

### Yapay Zeka Katmanı

- **Stable Diffusion XL (SDXL)**
  - Ana görsel üretim modeli

- **ControlNet**
  - Derinlik (Depth) kontrolü
  - Nesne ve alan sabitleme (Semantic Segmentation)

- **LoRA (Fine-tuning)**
  - "Modern ve şık banyo tasarımı" stiline özel eğitilmiş model

- **Python / FastAPI**
  - Yapay zeka servisleri için ayrı bir GPU tabanlı servis

## Yapay Zeka Bu Projede Ne Yapar?

Yapay zeka bu projede:
- Kullanıcının taradığı gerçek banyoyu baz alır
- Kullanıcının yerleştirdiği objelerin konumlarını sabit tutar
- Seçilen tasarım stiline uygun olarak:
  - Fayansları
  - Mobilyaları
  - Renkleri
  - Aydınlatma hissini
  - Genel atmosferi
  yeniden tasarlar

Sonuç olarak:
- "Aynı banyo, farklı bir tasarım" elde edilir
- Rastgele bir oda değil, kullanıcının kendi banyosu yenilenmiş gibi görünür

## Flutter Mobil Uygulamada Bulunacak Sayfalar (Net Liste)

Aşağıda olması gereken sayfalar ve ekstra önerilen sayfalar birlikte listelenmiştir.

### 1. Onboarding & Giriş

#### 1.1. Splash Screen
- Uygulama logosu
- Kısa yükleme ekranı

#### 1.2. Onboarding (Tanıtım)
- "Banyonuzu tarayın"
- "Yerleştirin"
- "Yapay zeka ile tasarlayın"
- 2–3 ekranlık kısa anlatım

#### 1.3. Login
- E-posta / şifre
- Google / Apple ile giriş (opsiyonel)

#### 1.4. Register
- Yeni kullanıcı kaydı

### 2. Ana Uygulama Akışı

#### 2.1. Home / Projeler
- "Yeni Proje Oluştur"
- Önceki projeler listesi
- Proje durumları (tarandı / yerleşim yapıldı / render alındı)

#### 2.2. Yeni Proje Oluştur
- Proje adı
- (Opsiyonel) Banyo türü seçimi

### 3. Tarama & 3D İşlemler

#### 3.1. Banyo Tarama (AR Scan)
- Kamera + AR overlay
- Tarama yönlendirmeleri
- Tarama yüzdesi göstergesi

#### 3.2. Tarama Önizleme
- 3D görünüm
- "Tarama yeterli mi?" onayı
- Yeniden tara seçeneği

### 4. Yerleşim Editörü

#### 4.1. 3D Yerleşim Editörü
- 3D banyo görünümü
- Sürükle-bırak objeler:
  - Duşakabin
  - Lavabo
  - Klozet
  - Dolap
  - Ayna
- Obje düzenleme:
  - Taşı
  - Döndür
  - Sil

### 5. Tasarım & Prompt

#### 5.1. Stil Seçimi
- Modern
- Minimal
- Scandinavian
- Luxury

#### 5.2. Prompt Ekranı
- Serbest metin alanı
- Örnek prompt önerileri
- Renk / atmosfer seçimleri (opsiyonel)

### 6. Sonuç & Çıktı

#### 6.1. Render Yükleniyor
- Yükleniyor animasyonu
- Durum bilgisi

#### 6.2. Sonuç Görüntüleme
- Önce / Sonra karşılaştırma
- Farklı varyasyonlar
- Tam ekran inceleme

#### 6.3. Proje Özeti
- Kullanılan stil
- Yerleşim özeti
- (İleride) Ürün listesi

#### 6.4. Ayarlar
- Hesap bilgileri
- Dil seçimi
- Tema (dark/light)
- Bildirim ayarları

#### 6.5. Yardım & Rehber
- "Nasıl taramalıyım?"
- "En iyi sonuç için ipuçları"
- SSS

#### 6.6. Geri Bildirim
- Kullanıcı yorumları
- Hata bildirimi

## Kısa Özet (Tek Paragraf)

Bu proje, kullanıcıların banyolarını mobil cihazlarıyla tarayıp 3D ortama aktarmasını, banyo elemanlarını interaktif şekilde yerleştirmesini ve yapay zeka destekli modern tasarımlar üretmesini sağlayan yenilikçi bir mobil uygulamadır. Flutter ile geliştirilen mobil uygulama, AR teknolojileri ve özel olarak eğitilmiş generative AI modelleriyle birleşerek, kullanıcıya gerçekçi ve kişiselleştirilmiş banyo tasarımları sunar. Proje, banyo yenileme sürecini daha hızlı, daha güvenli ve görsel olarak öngörülebilir hale getirmeyi hedefler.

## Teknik Mimari Detayları

### Mobilde 3 Ana Modül

1. **Scan Module (3D Tarama)**
2. **Layout Editor (3D Yerleşim / bbox)**
3. **Prompt & Export (Prompt + Proje çıktısını paketleme)**

Bunların etrafında "Proje Yönetimi (Projects)" katmanı var.

### A) Uygulama Akışı (Kullanıcı Açısından)

#### Ekran 0 — Onboarding / İzinler
- Kamera izni
- Hareket sensörü/AR izni (platforma göre)
- "Banyoyu nasıl taramalısın" mini tutorial:
  - yavaş hareket
  - iyi ışık
  - tüm köşeleri gez
  - parlama azalt
- **Neden?** Tarama kalitesi direkt 3D model kalitesi.

#### Ekran 1 — Projeler (Home)
- "Yeni Banyo Projesi"
- Eski projeler listesi (thumbnail + tarih)
- Proje içine girince "Scan / Layout / Prompt" adımları görünür.

#### Ekran 2 — Scan (3D Tarama)
- Fullscreen kamera + AR overlay
- Ekranda "coverage meter" gibi bir gösterge:
  - % kaç tarandı
  - "Keyframe yakala" otomatik veya manuel (buton)
  - "Taramayı bitir" butonu
- **Çıktı:**
  - Odanın 3D mesh/point cloud benzeri verisi (format seçimi aşağıda)
  - Kamera pozları + keyframe fotoğrafları
- Ölçü şart değil dedin: bu ekranda ölçü UI'si koymayız.

#### Ekran 3 — Scan Review
- Basit bir 3D viewer:
  - pinch zoom
  - rotate
- "Tarama yeterli mi?"
  - Evet → Layout'a geç
  - Hayır → Yeniden tara

#### Ekran 4 — Layout Editor (Sürükle-Bırak)
- Ekran ikiye bölünür:
  - Üst: 3D sahne (mesh)
  - Alt: "Objeler" paneli (Duşakabin, Lavabo, Klozet, Dolap, Ayna…)
- Kullanıcı objeyi seçer → sahneye bırakır
- Objeyi seçince:
  - "Move / Rotate / Scale" kontrolleri
  - "Snap to wall / Snap to floor" (çok önemli)
- Objeler "bbox" olarak görünür (kutu + ikon)
- **Çıktı:**
  - Objeler listesi + transform (pozisyon/rotasyon/ölçek) + class etiketi

#### Ekran 5 — Prompt (Tarz seçimi + metin)
- Hazır "stil kartları":
  - Modern
  - Minimal
  - Scandinavian
  - Luxury
- Renk paleti seçimi (opsiyonel)
- Malzeme seçenekleri (opsiyonel):
  - mermer, beton, ahşap, seramik
- Serbest prompt text alanı:
  - "Modern, şık, sıcak ışık, antrasit detaylar…"
- **Çıktı:**
  - stylePreset + userPrompt + opsiyonel seçimler

#### Ekran 6 — Proje Özeti / Export
- "Tarama tamam"
- "Yerleşim tamam"
- "Prompt hazır"
- "Proje dosyasını dışa aktar / paylaş"
- JSON + referans medya dosyaları
- ileride backend'e upload edeceğin paket

### B) Tasarım/UI Fikirleri (Uygulama Nasıl Görünmeli?)

#### Ana Tasarım Dili
- Minimal, beyaz arka plan + siyah yazı (Apple/Google tasarım dili)
- "Adım adım wizard":
  - Scan
  - Layout
  - Style & Prompt
  - Summary
- **Neden wizard?** Çünkü kullanıcıya "şimdi ne yapacağım?" hissini verir. AR tarama gibi zor bir işte bu şart.

#### Kritik UX Detayları

**Scan ekranında:**
- "Işık iyi mi?" uyarısı
- "Yavaş hareket et" guidance
- "Eksik taranan alan" heatmap benzeri gösterim (Unity kolaylaştırır)

**Layout ekranında:**
- Objeler için "snap" şart:
  - Lavabo duvara snap
  - Klozet zemine snap
  - Duşakabin köşeye snap
- "Collision/overlap" uyarısı:
  - Objeler üst üste binerse kırmızı

**Prompt ekranında:**
- Kullanıcının yazacağı prompt'u yalnız bırakma:
  - hazır seçenekler + sliderlar (ışık sıcaklığı, renk tonu)
  - sonra serbest metin
