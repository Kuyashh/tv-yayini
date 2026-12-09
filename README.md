# TV Yayını

**English:** Stream your Mac's screen and sound to an old or underpowered smart TV through the
TV's own built-in web browser — no AirPlay, Chromecast, DLNA or extra hardware needed. Built for
a budget TV whose 2012-era browser (QtWebKit) can still play HLS video in hardware. Start the
desktop app, open the shown address on the TV, press OK for fullscreen. Latency is about 7 seconds,
so it suits watching videos, not gaming. Requires macOS with Homebrew; UI text is in Turkish.

---

Mac ekranını ve sesini, eski ya da güçsüz bir akıllı TV'nin kendi tarayıcısına yerel ağ üzerinden
yayınlar. TV'de AirPlay, Chromecast ya da DLNA yoksa ama bir web tarayıcısı varsa işe yarar.
Axen (Atmaca AT-16023A) bir TV'de yazıldı ve denendi.

## Kurulum

```bash
brew install ffmpeg sox switchaudio-osx
brew install --cask blackhole-2ch
```

BlackHole kurulumu Mac şifresini ister ve "yeniden başlatın" der. Yeniden başlatmak yerine şu da
yeter:

```bash
sudo killall coreaudiod
```

Sonra bu klasörde masaüstü uygulamasını üret:

```bash
./uygulama-yap.sh
```

Klasörü taşırsan bu komutu yeniden çalıştır.

## Kullanım

1. Masaüstündeki **TV Yayını** uygulamasını aç. Önce görünümü seç (Enter = Kırp), sonra pencerede
   TV'ye yazılacak adres çıkar.
2. TV'nin tarayıcısında o adrese gir. Görüntü gelince kumandada **OK** ile tam ekrana al.
3. Bitince **Yayını Kapat**. Ses Mac'in hoparlörüne geri döner.

İlk açılışta macOS ekran kaydı ve mikrofon izni ister (BlackHole bir ses girişi sayılır).
İzin verdikten sonra uygulamayı bir kez kapatıp açmak gerekebilir.

`./uygulama-yap.sh` ile uygulamayı yeniden ürettikten sonra eski izinler geçersiz kalabilir: ayarlarda açık
görünür ama TV'ye görüntü gelmez. O zaman izinleri sıfırla ve uygulamayı yeniden aç, macOS tekrar sorar:

```bash
tccutil reset ScreenCapture local.tv-yayini
tccutil reset Microphone local.tv-yayini
```

Uygulama olmadan:

```bash
./baslat.sh          # yayını açar (Kırp), adresi yazar
./baslat.sh sigdir   # ya da: kirp, ger
./durdur.sh   # yayını kapatır, sesi geri verir
```

Sorun olursa kayıt dosyası: `yayin.log`.

## Nasıl çalışır

- **Görüntü:** ffmpeg Mac ekranını alır, 1280×720 H.264'e çevirir. Mac'in ekranı 16:10'a yakın,
  TV 16:9; açılışta seçilir:
  - **Kırp** (varsayılan): ortadaki 16:9 şerit. Tam ekran bir 16:9 video tam bu şeritte durur, TV'de
    bozulmadan ve kenarsız görünür. Menü çubuğu ve Dock kesilir.
  - **Sığdır:** bütün ekran, TV'de yanlarda siyah kenar.
  - **Ger:** bütün ekran TV'yi doldurur, görüntü dikeyde ~%13 basık.
- **Ses:** Mac'in ses çıkışı BlackHole'a alınır, sox oradan okur, ffmpeg MP2 olarak yayına ekler.
- **Yayın:** HLS, 2 saniyelik parçalar, 8000 portu. TV'nin tarayıcısı bunu donanımla çözer.
- Yayın açıkken Mac uyumaz; ekran uyursa kayıt durur.

## Bilinen tuzaklar

- ffmpeg'in avfoundation ses girişi tampon atlar, seste tıkırtı yapar; sesi bu yüzden sox okuyor.
- avfoundation ilk ekran karesine sahte zaman damgası koyar; HLS/MP4 bunu sonsuz kopya kareyle
  doldurur. Wallclock zaman damgası + `setpts` bunu önler.
- Aynı anda iki ekran kaydı birbirini kilitler; tek kayıt çalışır, bütün izleyiciler aynı HLS'i alır.
- Bu TV'nin tarayıcısında MSE görüntü çizmez; düz `<video src>` ile HLS kullanılır.
- TV sayfası ES3 JavaScript ile yazıldı; eski tarayıcı `let`, ok fonksiyonu, `fetch` tanımıyor.

## Lisans

MIT
