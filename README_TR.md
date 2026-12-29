# AVS YÖNETİM — güncel başlangıç paketi

Bu paket önceki ZIP'ten farklı olarak Android/iOS klasörlerini GitHub Actions üzerinde otomatik oluşturan iş akışını içerir. Böylece telefondan eksik Android Gradle dosyalarını tek tek yüklemek gerekmez.

## 1) GitHub'a yükleme
1. ZIP'i telefona indirip Dosyalar uygulamasından çıkarın.
2. GitHub'da mevcut AVS projenizin deposunu açın.
3. Add file > Upload files seçin.
4. ZIP'in içindeki dosya ve klasörleri (özellikle `lib`, `firebase`, `.github`, `pubspec.yaml`) yükleme alanına ekleyin. ZIP'in kendisini kaynak kod yerine yüklemeyin.
5. Commit changes ile kaydedin.

## 2) APK oluşturma
Actions sekmesine girin. `AVS Yonetim Android APK` iş akışını açıp Run workflow seçin. İşlem bitince Artifacts bölümünden `AVS-Yonetim-Android-APK` dosyasını indirin.

## 3) Firebase bağlantısı — çevrimiçi çok kullanıcılık için gerekli
Firebase Console'da proje oluşturun:
- Authentication > Sign-in method > Email/Password etkinleştirin.
- Firestore Database oluşturun.
- Project settings > General bölümünden Web App ekleyip şu değerleri alın: apiKey, appId, messagingSenderId, projectId.
- GitHub depo > Settings > Secrets and variables > Actions bölümünde aynı adlarla 4 repository secret oluşturun:
  FIREBASE_API_KEY
  FIREBASE_APP_ID
  FIREBASE_MESSAGING_SENDER_ID
  FIREBASE_PROJECT_ID
- `firebase/firestore.rules` dosyasındaki kuralları Firestore Rules alanına yayımlayın.

Secret'lar tanımlanmadan APK derlenebilir; ancak uygulama kurulum bağlantı ekranını gösterir ve çevrimiçi oturum açmaz.

## 4) İlk yönetici
Uygulamada önce yönetici e-postasıyla kayıt oluşturun. Firebase Authentication'dan bu kullanıcının UID değerini kopyalayın. Firestore'da `users` koleksiyonunda belge kimliği UID olacak şekilde şu alanları oluşturun:
- email: yönetici e-postası (string)
- role: admin (string)
- active: true (boolean)

Bunu yalnızca işletme sahibi/proje yöneticisi yapmalıdır. Sonrasında uygulamadan giriş yapıp personel kayıtlarını onaylayabilirsiniz.

## Mevcut kapsam
- E-posta/şifre kayıt ve giriş
- Yönetici onayı bekleyen personel hesapları
- Yönetici/personel rolü, yönetici erişim açma-kapama
- Depo ekleme/listeleme/silme
- Ürün adı, barkod metin alanı, miktar, depo ve SKT
- Yaklaşan ve geçmiş SKT özeti
- Firestore üzerinden anlık ortak veri

## Henüz tamamlanmayanlar
Kamera ile barkod tarama, otomatik push bildirim, Excel/PDF rapor, ürün düzenleme, depo bazlı personel kısıtlaması, kapsamlı testler ve iOS imzalı yayın henüz bu pakette yoktur. iOS derlemesi için macOS/Xcode ve Apple geliştirici yayın ayarları gerekir.

## Test notu
Bu ortamda Flutter SDK bulunmadığı için burada gerçek Android derlemesi çalıştırılamadı. GitHub Actions iş akışı Android klasörlerini üretip APK derlemek üzere eklendi; ilk çalıştırmada Actions logu kontrol edilmelidir.
