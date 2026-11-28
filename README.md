# RetroVT · Retro Oyun ve Emülasyon Yönetim Sistemi

Bilgisayar Mühendisliği veritabanı dersi için geliştirilen RetroVT, retro oyun kataloğunu, ROM bilgilerini, emülatör uyumluluğunu ve oyuncu arşivlerini yönetir. Yönetim paneli, SQL Server’daki ilişkisel tasarımı ve SQL programlama özelliklerini gerçek kayıtlar üzerinden gösterir.

## Teknolojiler ve mimari

SQL Server 2025 Express veri bütünlüğünü ve iş kurallarını uygular. Python 3.14 üzerinde çalışan FastAPI, Pydantic ile istekleri doğrular ve pyodbc ile parametreli SQL sorguları gönderir. Uvicorn, REST API’yi, Swagger belgelerini ve HTML5, CSS3, Vanilla JavaScript ile yazılan paneli tek adreste sunar. Panel verileri Fetch API ile alır.

| Konum | İçerik |
| --- | --- |
| `database/` | Şema, kısıtlar, görünümler, fonksiyonlar, prosedürler, trigger’lar, transaction’lar, seed verileri, sorgular ve SQL bütünlük testleri |
| `backend/main.py` | FastAPI uygulaması, statik dosyalar, doğrulama ve hata yanıtları |
| `backend/database.py` | ODBC bağlantısı, SQL çalıştırma ve hata eşlemesi |
| `backend/routers/` | Katalog, ilişkiler, raporlar ve eski oyun API rotaları |
| `backend/schemas/` | Katalog, oyun ve ilişki girdilerinin Pydantic modelleri |
| `frontend/` | Türkçe yönetim paneli |
| `backend/smoke_check.py` | Yerel HTTP ve SQL Server entegrasyon sınaması |
| Proje kökü | [E-R diyagramı](retroe-rdiagram.png) ve [ilişkisel şema](retroiliskidiagram.png) |

## Kurulum ve çalıştırma

Windows’ta çalışan bir SQL Server Express örneği, ODBC Driver 18 for SQL Server ve Python 3.14 gerekir. Windows hesabının mevcut `retro` veritabanında okuma, yazma ve ilgili prosedürleri çalıştırma yetkisi olmalıdır.

```powershell
Set-Location E:\retrovt\backend
# venv mevcutsa ilk komut atlanabilir.
py -3.14 -m venv venv
.\venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python -m uvicorn main:app --reload
```

PowerShell sanal ortamın etkinleştirme betiğini çalıştırmıyorsa doğrudan `.\venv\Scripts\python.exe -m uvicorn main:app --reload` komutunu kullanabilirsiniz.

| Adres | Ekran |
| --- | --- |
| `http://127.0.0.1:8000/` | Yönetim paneli |
| `http://127.0.0.1:8000/docs` | Swagger |
| `http://127.0.0.1:8000/health` | SQL Server bağlantı durumu |

### SQL Server bağlantısı

Uygulama varsayılan olarak `SERHAT\SQLEXPRESS` örneğindeki `retro` veritabanına Windows Authentication ile bağlanır. Bağlantı şifrelidir. Yerel SQL Server sertifikası için `TrustServerCertificate=yes` kullanılır. Güvenilen bir sertifikayla doğrulama için `RETRO_SQL_TRUST_CERT=no` ayarlanabilir.

Başka bir mevcut SQL Server örneğine bağlanacaksanız Uvicorn’u başlatmadan önce PowerShell oturumunda şu değişkenleri ayarlayabilirsiniz.

```powershell
$env:RETRO_SQL_SERVER = 'MAKINE\SQLEXPRESS'
$env:RETRO_SQL_DATABASE = 'retro'
```

Uygulama mevcut şemayla başlar. Normal kurulum akışında veritabanı oluşturma, silme ve seed betiklerine gerek yoktur.

## Yönetim paneli

- **Ana Sayfa** yedi kayıt toplamını, toplam ROM boyutunu, konsollara ve oyunculara göre oyun sayılarını ve en büyük on ROM’u gösterir.
- Her katalog ekranında arama, ilgili alanlarda filtreleme, kayıt ekleme, detay, düzenleme ve onaylı silme bulunur. Yabancı anahtar seçimleri API’den gelen listelerle yapılır.
- **Detay** ekranında ilgili kayıtlar ve varsa SQL görünümü yer alır. Ara tablo ilişkilerini buradan ekleyebilir veya kaldırabilirsiniz. Bir kayıt başka verilerce kullanılıyorsa SQL Server işlemi engeller ve panel ilgili hatayı gösterir.
- Oyun eklerken geliştirici, başlangıç türü ve başlangıç konsolu seçilir. ROM ve kayıt dosyası eklerken ilk emülatör, koleksiyon eklerken ilk oyun isteğe bağlıdır. Bu ilk ilişkiler seçildiğinde kayıt ve ilişki tek transaction içinde eklenir.
- Oyuncu detayında kütüphane, koleksiyonlar ve kayıt dosyaları birlikte görüntülenir. Koleksiyona oyun eklemeden önce oyun sahibinin kütüphanesinde bulunmalıdır. Bir kayıt için emülatör ilişkisinden önce emülatörün ilgili ROM ile uyumlu olması gerekir.
- **Raporlar ve İstatistikler** ekranı 11 SQL raporu sunar. Raporda kullanılan SQL özelliği sonuç tablosunun üstünde gösterilir.

## REST API

| Yol | Yöntem ve işlem |
| --- | --- |
| `/api/{kaynak}` | `GET` liste, `POST` oluşturma |
| `/api/{kaynak}/{record_id}` | `GET` detay, `PUT` düzenleme, `DELETE` silme |
| `/api/oyunlar/iliski-olmadan` | `POST` ile başlangıç ilişkisi olmadan oyun oluşturma |
| `/api/iliskiler/{ilişki}` | `GET` liste, `POST` ilişki oluşturma. Liste `sol_id` ve `sag_id` ile filtrelenebilir |
| `/api/iliskiler/{ilişki}/{sol_id}/{sag_id}` | `DELETE` ilişki kaldırma |
| `/api/{kaynak}/{record_id}/gorunum` | `GET` ile oyun, ROM, koleksiyon ve kayıt dosyası için ilişkili SQL görünümü |
| `/api/oyuncular/{oyuncu_id}/kutuphane` | `GET` ile oyuncunun oyunları, koleksiyonları ve kayıt dosyaları |
| `/api/istatistikler/ozet` | `GET` ile ana sayfa verileri |
| `/api/raporlar` ve `/api/raporlar/{kod}` | `GET` ile rapor listesi veya seçilen raporun sonuçları |
| `/oyunlar/` ve `/oyunlar/{oyun_id}` | Mevcut oyun API adresleri. Eski liste `VW_OYUN_DETAY` çıktısını sunar |

Katalog kaynakları `oyunlar`, `gelistiriciler`, `turler`, `konsollar`, `emulatorler`, `romlar`, `oyuncular`, `koleksiyonlar` ve `kayit-dosyalari` yollarında bulunur. İlişki kodları `oyun-tur`, `oyun-konsol`, `emulator-konsol`, `emulator-rom`, `emulator-kayit`, `oyuncu-oyun` ve `koleksiyon-oyun` şeklindedir. İstek gövdeleri ve ilişki anahtarlarının sırası Swagger’da gösterilir.

Başarılı oluşturmalar HTTP 201 döndürür. Bulunamayan kaynaklar için 404, ilişkisel kısıt ve iş kuralı çakışmaları için 409, doğrulama ve CHECK ihlalleri için 422, bağlantı hataları için 503 kullanılır. Yeni parolalar rastgele salt ile 600.000 yinelemeli PBKDF2-HMAC-SHA256 kullanılarak özetlenir. Oyuncu yanıtlarında parola özeti bulunmaz. JavaScript’in tam sayı kesinlik sınırını aşan BIGINT değerleri, hassasiyeti korumak için ondalık metin olarak döner.

## Veritabanı özellikleri

| Özellik | Uygulamadaki karşılığı |
| --- | --- |
| E-R tasarımı ve normalizasyon | Dokuz ana varlık ve yedi bileşik anahtarlı ara tablo. Geliştirici, tür, konsol ve oyuncu bilgileri kendi tablolarında tutulur. `EMULATOR.os` ve kayıt dosyasının konsola doğrudan bağlantısı mevcut tasarımın parçasıdır. Kayıt dosyasının konsolu, ROM’un konsoluyla SQL trigger’ları tarafından karşılaştırılır. |
| CREATE, INSERT, UPDATE, DELETE, SELECT | CREATE betikleri `database/` dizinindedir. Veri işlemleri katalog ve ilişki API’lerinden çalıştırılır. |
| Kısıtlar ve indeksler | PK, FK, UNIQUE, CHECK ve DEFAULT kuralları SQL Server’da çalışır. Şemadaki ad, dosya adı ve ilişki sütunu indeksleri SQL Server sorgu planlayıcısına sunulur. Panelin araması tarayıcıdaki mevcut liste üzerinde çalışır. |
| View | Oyun listesi `VW_OYUN_GELISTIRICI`, oyun detayı `VW_OYUN_DETAY`, ROM detayı `VW_ROM_EMULATOR`, koleksiyon detayı `VW_KOLEKSIYON_DETAY`, kayıt detayı ve kütüphane `VW_OYUNCU_KAYIT` kullanır. `VW_OYUNCU_KUTUPHANE` oyuncunun oyun tablosu fonksiyonunun temelidir. |
| Function | `FN_BOYUT_FORMATLA`, `FN_KONSOL_OYUN_SAYISI`, `FN_OYUNCU_OYUN_SAYISI` ve `FN_OYUNCU_KAYIT_BOYUTU` özet ve rapor verilerini üretir. `FN_KOLEKSIYON_OYUN_SAYISI` ve `FN_OYUNCU_OYUNLARI` koleksiyon ve kütüphane ekranlarını besler. |
| Stored Procedure ve transaction | Oyun, oyuncu, ROM, koleksiyon, kayıt ve ilgili kitaplık işlemlerinde mevcut prosedürler kullanılır. `SP_OYUN_TAM_EKLE`, `SP_ROM_EMULATOR_EKLE`, `SP_KOLEKSIYON_TAM_EKLE` ve `SP_KAYIT_EMULATOR_EKLE` kendi transaction’larını yönetir. Bu dört çağrı ODBC autocommit bağlantısıyla çalışır. |
| Trigger | `50101`–`50115` kodları uyumsuz konsol, ROM ve emülatör, oyun sahipliği veya bağlı kayıt koruması gibi durumlarda Türkçe HTTP 409 mesajlarına çevrilir. Bağlı kayıtlar otomatik silinmez. |
| Gelişmiş sorgular | `9_queries.sql` örnekleri üzerine kurulan raporlarda JOIN, GROUP BY, HAVING, alt sorgu, EXISTS, NOT EXISTS, CTE ve DENSE_RANK bulunur. |

## Test sonuçları

- Yerel SQL Server Express bağlantısı, Uvicorn başlangıcı, Swagger HTTP yanıtı ve 42 OpenAPI yolu doğrulandı.
- HTTP entegrasyon sınamasında 152 kontrol geçti. Kapsamda dokuz ana tablonun CRUD işlemleri, yedi ara tablo, altı view, altı function, dört transaction prosedürünün başarı ve geri alma yolları, 11 rapor ve ana sayfa özeti yer aldı.
- Yabancı anahtar, benzersiz değer, veri doğrulama, CHECK, trigger ve parola özeti kontrolleri yapıldı. Test için oluşturulan benzersiz kayıtların silindiği doğrulandı. Testler SQL Server’ın IDENTITY sıralarında boşluk bırakabilir.
- HTML, CSS ve JavaScript dosyalarının HTTP üzerinden sunulduğu ve JavaScript’in sözdizimi doğrulandı. Tarayıcı otomasyonu Opera’da adres doğrulamasında durduğu için tıklama, form ve görsel kontroller tamamlanamadı.
- SQL betikleri ve diyagramların SHA-256 değerleri çalışmadan önceki değerlerle eşleşti.

Entegrasyon sınamasını yeniden çalıştırmak için backend dizininde etkin sanal ortamla `python smoke_check.py` komutunu kullanın. Test ayrı bir yerel Uvicorn örneği açar ve kendi kayıtlarını oluşturup kaldırır.

## Bilinen sınırlamalar

Panel yerel ders gösterimi için tasarlanmıştır. Oyuncu kayıtları giriş veya yetkilendirme sağlamaz. Listeleme ve filtreleme küçük kataloglara göre tasarlanmıştır ve sunucu tarafı sayfalama içermez. Swagger arayüzünün varlıkları FastAPI’nin varsayılan CDN yapılandırmasını kullanır. ROM ve kayıt dosyaları veritabanında meta veri olarak tutulur. Kayıtta görünen dosya yolu yerel dosyayı açmaz veya taşımaz.
