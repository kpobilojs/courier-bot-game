// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'Susun program robotnya. Antarkan paketnya.';

  @override
  String get offlineFooter =>
      'Progres disimpan di perangkat ini. Game ini bisa dimainkan tanpa internet.';

  @override
  String get language => 'Bahasa';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'Terpecahkan';

  @override
  String get tagNotSolved => 'Belum terpecahkan';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slot',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'Terbuka besok';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Terbuka dalam $days hari',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'Level $number, $title. Terpecahkan.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'Level $number, $title. Belum terpecahkan.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'Level $number, $title. Terkunci. $opens.';
  }

  @override
  String get consentTitle => 'Bantu temukan level yang kurang jelas?';

  @override
  String get consentBody =>
      'Game ini ingin mengirim sedikit statistik anonim: level mana yang dimulai, diselesaikan, atau gagal, dan berapa level yang terbuka. Statistik ini membantu menemukan level yang kurang jelas. Tidak ada isinya yang menunjukkan siapa Anda, dan tidak ada yang dikirim kecuali Anda mengizinkannya.';

  @override
  String get consentAllow => 'Izinkan';

  @override
  String get consentDecline => 'Tidak, terima kasih';

  @override
  String get about => 'Tentang';

  @override
  String aboutVersion(String version) {
    return 'Versi $version';
  }

  @override
  String get aboutPrivacy => 'Privasi';

  @override
  String get aboutPrivacyCounts =>
      'Game ini mengirim sedikit statistik anonim untuk membantu menemukan level yang kurang jelas.';

  @override
  String get aboutCountsOn => 'Statistik anonim: Aktif';

  @override
  String get aboutCountsOff => 'Statistik anonim: Nonaktif';

  @override
  String get aboutCountsOffDetail =>
      'Game ini tidak mengirim apa pun. Aktifkan untuk mengirim sedikit statistik anonim yang membantu menemukan level yang kurang jelas.';

  @override
  String get aboutContact => 'Pertanyaan, masalah, atau ide';

  @override
  String get aboutLicences => 'Lisensi';

  @override
  String aboutPublisher(String publisher) {
    return 'Diterbitkan oleh ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'Terbuka di tab baru.';

  @override
  String get aboutOpensMail => 'Membuka aplikasi email Anda.';

  @override
  String get backToList => 'Kembali ke daftar level';

  @override
  String levelOfCount(int number, int count) {
    return 'Level $number dari $count';
  }

  @override
  String get sectionMainShort => 'UTAMA';

  @override
  String get sectionMain => 'Utama';

  @override
  String get sectionProcedure1 => 'Prosedur 1';

  @override
  String slotOfSection(int index, String section) {
    return 'Slot $index di $section';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'Slot $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — berhenti di sini';
  }

  @override
  String slotEmpty(int index) {
    return 'Slot $index, kosong';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'Slot $index kosong';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, sedang berjalan';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, gagal di sini';
  }

  @override
  String get replaceWith => 'Ganti dengan';

  @override
  String get insertBefore => 'Sisipkan sebelum ini';

  @override
  String get insertAfter => 'Sisipkan sesudah ini';

  @override
  String get deleteThisCommand => 'Hapus perintah ini';

  @override
  String sectionFull(String section) {
    return '$section sudah penuh — ubah salah satu slot atau kosongkan satu.';
  }

  @override
  String get callP1Explainer =>
      'Panggil P1 menjalankan seluruh baris P1, setiap kali dipanggil.';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: '$used dari $limit slot terisi',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return 'Tambahkan $command';
  }

  @override
  String clearSection(String section) {
    return 'Kosongkan $section';
  }

  @override
  String objective(String instruction) {
    return 'Tujuan: $instruction';
  }

  @override
  String get hintHidden => 'Petunjuk, tersembunyi. Aktifkan untuk membacanya.';

  @override
  String get hint => 'Petunjuk';

  @override
  String get stuckSemantics => 'Bingung? Ada petunjuk di bawah.';

  @override
  String get stuckText => 'Bingung? Ada petunjuk untuk level ini.';

  @override
  String get deliveryComplete => 'Pengantaran selesai';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Pengantaran selesai. $count perintah, program terpendek yang mungkin.',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perintah — tidak ada yang lebih pendek.',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'Menyimpan progres…';

  @override
  String get saveFailed => 'Progres tidak bisa disimpan di perangkat ini.';

  @override
  String get reviewInvite =>
      'Suka Courier Bot? Rating membantu pemain lain menemukan game ini.';

  @override
  String get reviewInviteRate => 'Beri rating';

  @override
  String get reviewInviteRateHint => 'Membuka halaman toko di tab baru.';

  @override
  String get reviewInviteDismiss => 'Tidak, terima kasih';

  @override
  String get run => 'Jalankan';

  @override
  String get runAgain => 'Jalankan lagi';

  @override
  String get resume => 'Lanjutkan';

  @override
  String get stop => 'Berhenti';

  @override
  String get next => 'Berikutnya';

  @override
  String get done => 'Selesai';

  @override
  String get stepBack => 'Mundur satu perintah';

  @override
  String get stepForward => 'Maju satu perintah';

  @override
  String playbackSpeed(String speed) {
    return 'Kecepatan: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'Kecepatan $speed, ketuk untuk mengubah';
  }

  @override
  String get speedSlow => 'Lambat';

  @override
  String get speedNormal => 'Normal';

  @override
  String get speedFast => 'Cepat';

  @override
  String get commandForward => 'Maju';

  @override
  String get commandLeft => 'Kiri';

  @override
  String get commandRight => 'Kanan';

  @override
  String get commandAction => 'Ambil / Taruh';

  @override
  String get commandProcedure1 => 'Panggil P1';

  @override
  String get statusDemo =>
      'Tonton satu pengantaran. Sentuh layar untuk mengambil alih.';

  @override
  String get statusRunning => 'Berjalan…';

  @override
  String get statusPausedStopped =>
      'Dijeda. Telusuri langkah demi langkah, ubah programnya, atau jalankan lagi.';

  @override
  String get statusNeedsProcedure =>
      'Tambahkan setidaknya satu perintah ke Prosedur 1.';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'Dijeda di langkah $step dari $total.';
  }

  @override
  String get statusEmpty =>
      'Ketuk perintah di bawah untuk mulai menyusun program.';

  @override
  String get statusReady => 'Tekan Jalankan untuk menjalankan program.';

  @override
  String get outcomeCompleted => 'Pengantaran selesai!';

  @override
  String get outcomeBlocked =>
      'Terhalang: ada tembok atau tepi papan di depan.';

  @override
  String get outcomeInvalidAction =>
      'Tidak ada yang bisa diambil atau ditaruh di petak ini.';

  @override
  String get outcomeObjectiveNotMet =>
      'Program berakhir sebelum paketnya terantar.';

  @override
  String get outcomeCarriedInLoop =>
      'Robot terbawa berputar-putar dan tidak pernah diturunkan.';

  @override
  String get levelTitleStarter014 => 'Semua yang kamu punya';

  @override
  String get levelLineStarter014 =>
      'Blok empat langkah yang sama menempuh tiga ruas jalan — beloklah di antara panggilan untuk mengarahkannya.';

  @override
  String get levelTitleStarter015 => 'Lantai licin';

  @override
  String get levelLineStarter015 =>
      'Petak pucat itu es. Begitu menginjaknya, robot terus meluncur sampai esnya habis.';

  @override
  String get levelTitleStarter016 => 'Berhenti lebih awal';

  @override
  String get levelLineStarter016 =>
      'Luncuran hanya berhenti di ujung es, atau di depan tembok. Perhitungkan di mana kamu mendarat.';

  @override
  String get levelTitleStarter017 => 'Dua arah';

  @override
  String get levelLineStarter017 =>
      'Es mempertahankan arah yang kamu bawa masuk. Pakai satu hamparan es yang membujur ke bawah dan satu yang melintang.';

  @override
  String get levelTitleStarter018 => 'Pilih jalurmu';

  @override
  String get levelLineStarter018 =>
      'Dua jalur es berdampingan. Hanya satu yang menaruh robot di tempat yang dibutuhkan.';

  @override
  String get levelTitleStarter019 => 'Keliling lintasan';

  @override
  String get levelLineStarter019 =>
      'Satu luncuran dan satu belokan sudah satu putaran penuh. Es membuat panjang tiap ruas berbeda-beda.';

  @override
  String get levelTitleStarter020 => 'Es zigzag';

  @override
  String get levelLineStarter020 =>
      'Cari langkah yang menyeberangi satu hamparan es dan pas mengarah ke hamparan berikutnya, lalu pakai ulang.';

  @override
  String get levelTitleStarter021 => 'Lintasan panjang';

  @override
  String get levelLineStarter021 =>
      'Tiga putaran membawamu mengelilingi lapangan. Dari situ, sampai ke tujuan butuh satu perintah lagi.';

  @override
  String get levelTitleStarter022 => 'Jalur yang keliru';

  @override
  String get levelLineStarter022 =>
      'Salah satu hamparan es ini menurunkanmu tepat di tempat yang kamu mau. Yang satunya tidak.';

  @override
  String get levelTitleStarter023 => 'Jarak pengereman';

  @override
  String get levelLineStarter023 =>
      'Luncuran berakhir di tembok. Pilih tembok yang mana.';

  @override
  String get levelTitleStarter024 => 'Luncur dan ulangi';

  @override
  String get levelLineStarter024 =>
      'Satu langkah yang menyeberangi satu hamparan es dan langsung mengarah ke hamparan berikutnya.';

  @override
  String get levelTitleStarter025 => 'Ban berjalan';

  @override
  String get levelLineStarter025 =>
      'Ban berjalan membawa robot menurut arahnya sendiri. Ban tidak memutar robot: robot ikut terbawa sambil tetap menghadap arah saat naik.';

  @override
  String get levelTitleStarter026 => 'Ban menikung';

  @override
  String get levelLineStarter026 =>
      'Ban bisa menikung. Robotnya tidak: di ujung sana ia diturunkan sambil tetap menghadap persis arah saat naik.';

  @override
  String get levelTitleStarter027 => 'Depo';

  @override
  String get levelLineStarter027 =>
      'Es di dua sisi, ban berjalan di sisi ketiga, dan satu langkah yang cocok untuk ketiganya.';

  @override
  String get levelTitleStarter028 => 'Sisi panjang';

  @override
  String get levelLineStarter028 =>
      'Ban berjalan menyusuri satu sisi lapangan. Menempuh sisi itu dengan berjalan sendiri memakan perintah lebih banyak daripada yang kamu punya.';

  @override
  String get levelTitleStarter029 => 'Persimpangan';

  @override
  String get levelLineStarter029 =>
      'Dua ban berjalan berangkat dari sini. Naiklah sambil menghadap arah yang tepat, maka kamu tak perlu belok di ujung sana.';

  @override
  String get levelTitleStarter030 => 'Tumpangan gratis';

  @override
  String get levelLineStarter030 =>
      'Satu sisi lapangan berupa ban berjalan. Langkah yang kamu ulang cukup menempuh sisi-sisi lainnya.';

  @override
  String get levelTitleStarter031 => 'Dua tahap';

  @override
  String get levelLineStarter031 =>
      'Ban yang satu mengantar ke ban berikutnya. Naiklah di tempat yang tepat, maka keduanya bekerja untukmu.';

  @override
  String get levelTitleStarter032 => 'Serah terima';

  @override
  String get levelLineStarter032 =>
      'Luncuran berakhir di atas ban berjalan, dan kamu naik dalam posisi menyamping. Turunnya pun tetap menghadap arah itu.';

  @override
  String get levelTitleStarter033 => 'Penyeberangan';

  @override
  String get levelLineStarter033 =>
      'Tembok membentang selebar lapangan. Ban berjalan satu-satunya jalan untuk menyeberang.';

  @override
  String get levelTitleStarter034 => 'Pindah lapangan';

  @override
  String get levelLineStarter034 =>
      'Ban berjalan di satu sisi, lintasan es di sisi lain, dan satu langkah yang cocok untuk keduanya.';

  @override
  String get levelTitleStarter035 => 'Dor';

  @override
  String get levelLineStarter035 =>
      'Balon bukan tembok. Tabrak dan balon itu pecah; langkah berikutnya bisa lewat.';

  @override
  String get levelTitleStarter036 => 'Lewat belakang';

  @override
  String get levelLineStarter036 =>
      'Memecahkannya baru separuh urusan. Landasannya tidak ada di lorong itu.';

  @override
  String get levelTitleStarter037 => 'Dua balon';

  @override
  String get levelLineStarter037 =>
      'Tiap balon memakan satu perintah sebelum memakan jarak sedikit pun.';

  @override
  String get levelTitleStarter038 => 'Pecahkan lewat es';

  @override
  String get levelLineStarter038 =>
      'Es membawa robot ke balon lalu melemparnya kembali. Cukup terjadi sekali saja.';

  @override
  String get levelTitleStarter039 => 'Bongkar muat';

  @override
  String get levelLineStarter039 =>
      'Ada ban berjalan di seberang sana. Arahnya searah denganmu.';

  @override
  String get levelTitleStarter040 => 'Dor, dor';

  @override
  String get levelLineStarter040 =>
      'Tabrak, lalu lewat. Dua perintah yang sama membuka balon mana pun.';

  @override
  String get levelTitleStarter041 => 'Memutar dan menembus';

  @override
  String get levelLineStarter041 =>
      'Dua balon, satu sudut di antaranya, dan satu langkah yang hanya menempuh sebagian jalan.';

  @override
  String get levelTitleStarter042 => 'Menyeberangi lapangan';

  @override
  String get levelLineStarter042 =>
      'Ada es, ban berjalan, dan balon di antara robot dan landasan.';

  @override
  String get levelTitleStarter043 => 'Rem';

  @override
  String get levelLineStarter043 =>
      'Ban berjalan berhenti di tempat balon berada. Hanya itu rem yang dia punya, dan cuma bisa sekali.';

  @override
  String get levelTitleStarter044 => 'Dua kali berturut-turut';

  @override
  String get levelLineStarter044 =>
      'Belok, pecahkan, jalan. Tiga perintah yang sama menempuh satu petak di sini dan lima petak di atas es.';

  @override
  String get levelTitleStarter045 => 'Pelat putar';

  @override
  String get levelLineStarter045 =>
      'Pelat di ujung jalur memutar robot begitu ia tiba. Jangan buang perintah belok sendiri.';

  @override
  String get levelTitleStarter046 => 'Satu belokan tetap kamu bayar';

  @override
  String get levelLineStarter046 =>
      'Belok sendiri memakan satu perintah. Sudut kedua dikerjakan pelat putar secara gratis.';

  @override
  String get levelTitleStarter047 => 'Zig, lalu zag';

  @override
  String get levelLineStarter047 =>
      'Satu pelat memutar ke kanan dan pelat berikutnya ke kiri, jadi seluruh kelokan itu cukup dilalui dengan maju.';

  @override
  String get levelTitleStarter048 => 'Pelat yang sama dua kali';

  @override
  String get levelLineStarter048 =>
      'Satu pelat itu satu-satunya jalan masuk dan keluar bagian tengah, dan ia memutar arah hadap apa pun yang kamu bawa ke sana.';

  @override
  String get levelTitleStarter049 => 'Luncuran yang memutar';

  @override
  String get levelLineStarter049 =>
      'Es mempertahankan arah hadap yang kamu bawa masuk. Hanya lintasan yang berakhir di pelat putar yang memutarmu.';

  @override
  String get levelTitleStarter050 => 'Mengelilingi cincin';

  @override
  String get levelLineStarter050 =>
      'Pelat di sudut mengembalikan blok dalam keadaan sudah terputar, jadi isi prosedur yang sama menyusuri sisi yang berbeda tiap panggilan.';

  @override
  String get levelTitleStarter001 => 'Antaran pertama';

  @override
  String get levelLineStarter001 =>
      'Jalan ke paket oranye. Ambil / Taruh mengambil paketnya, lalu menurunkannya di landasan hijau.';

  @override
  String get levelTitleStarter002 => 'Belok di tikungan';

  @override
  String get levelLineStarter002 =>
      'Ambil paket oranye. Belok kanan di tikungan, lalu taruh paketnya di landasan hijau.';

  @override
  String get levelTitleStarter003 => 'Jalan memutar';

  @override
  String get levelLineStarter003 =>
      'Setiap belokan memakan satu perintah. Rute yang tampak terpendek belum tentu jadi program terpendek.';

  @override
  String get levelTitleStarter004 => 'Hitung perintahmu';

  @override
  String get levelLineStarter004 =>
      'Hanya sekian perintah yang muat. Pakai di tempat yang membawamu paling jauh.';

  @override
  String get levelTitleStarter005 => 'Putari temboknya';

  @override
  String get levelLineStarter005 =>
      'Jalur lurus terhalang. Pakai belokan untuk membawa paket memutari tembok.';

  @override
  String get levelTitleStarter006 => 'Dua pintu';

  @override
  String get levelLineStarter006 =>
      'Ada dua celah di tembok, dan hanya satu yang searah jalanmu.';

  @override
  String get levelTitleStarter007 => 'Rute pakai ulang';

  @override
  String get levelLineStarter007 =>
      'Utama hanya punya 5 slot. Taruh dua perintah Maju di Prosedur 1, lalu panggil P1 tiga kali.';

  @override
  String get levelTitleStarter008 => 'Dua jalan';

  @override
  String get levelLineStarter008 =>
      'Pakai ulang prosedur dua langkah yang sama, sebelum dan sesudah belokan.';

  @override
  String get levelTitleStarter009 => 'Mengelilingi blok';

  @override
  String get levelLineStarter009 =>
      'Satu penggal rute yang dipakai ulang bisa membawa paket menyusuri tiga sisi blok.';

  @override
  String get levelTitleStarter010 => 'Anak tangga';

  @override
  String get levelLineStarter010 =>
      'Cari langkah empat perintah yang berakhir menghadap arah semula, lalu pakai ulang tiga kali.';

  @override
  String get levelTitleStarter011 => 'Lorong sama panjang';

  @override
  String get levelLineStarter011 =>
      'Setiap lorong terbuka sama panjang. Pakai ulang satu prosedur menembus belokan-belokannya.';

  @override
  String get levelTitleStarter012 => 'Jalan berkelok';

  @override
  String get levelLineStarter012 =>
      'Setiap lorong panjang hanya dua petak. Padatkan rute yang melewati kelokan-kelokan itu.';

  @override
  String get levelTitleStarter013 => 'Sudut ke sudut';

  @override
  String get levelLineStarter013 =>
      'Langkah yang membawamu melewati satu sudut akan membawamu melewati semuanya.';
}
