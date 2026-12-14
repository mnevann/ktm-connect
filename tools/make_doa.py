# Membuat assets/data/doa.json (teks doa untuk section Doa di grup sel).
# Sumber:
# - Doa Syafaat: "Template Doa Syafaat.docx" dari Evan (format tidak baku)
# - Doa Penyerahan: lembar Doa Penyerahan KTM (foto dari Evan)
# - Rosario: doa-doa pokok Gereja Katolik; urutan & judul peristiwa dicek
#   terhadap detik.com (Panduan Doa Rosario Lengkap, 2024)
# - Novena: Novena 24 Kemuliaan kepada St. Theresia dari Kanak-kanak Yesus
#   (cara doa menurut EWTN, "Novena of the Twenty-four Glory Bes")
import json, os

def T(text): return {"t": "text", "v": text}
def N(text): return {"t": "note", "v": text}
def H(text): return {"t": "head", "v": text}
def R(text): return {"t": "resp", "v": text}
def C(text): return {"t": "center", "v": text}

TANDA_SALIB = "Dalam nama Bapa dan Putra dan Roh Kudus. Amin."
AKU_PERCAYA = ("Aku percaya akan Allah, Bapa yang mahakuasa, pencipta langit dan bumi; "
    "dan akan Yesus Kristus, Putra-Nya yang tunggal, Tuhan kita, yang dikandung dari Roh Kudus, "
    "dilahirkan oleh Perawan Maria; yang menderita sengsara dalam pemerintahan Pontius Pilatus; "
    "disalibkan, wafat, dan dimakamkan; yang turun ke tempat penantian, pada hari ketiga bangkit "
    "dari antara orang mati; yang naik ke surga, duduk di sebelah kanan Allah Bapa yang mahakuasa; "
    "dari situ Ia akan datang mengadili orang yang hidup dan mati. Aku percaya akan Roh Kudus, "
    "Gereja Katolik yang kudus, persekutuan para kudus, pengampunan dosa, kebangkitan badan, "
    "kehidupan kekal. Amin.")
BAPA_KAMI = ("Bapa kami yang ada di surga, dimuliakanlah nama-Mu. Datanglah kerajaan-Mu. "
    "Jadilah kehendak-Mu di atas bumi seperti di dalam surga. Berilah kami rezeki pada hari ini, "
    "dan ampunilah kesalahan kami, seperti kami pun mengampuni yang bersalah kepada kami. "
    "Dan janganlah masukkan kami ke dalam pencobaan, tetapi bebaskanlah kami dari yang jahat. Amin.")
SALAM_MARIA = ("Salam Maria, penuh rahmat, Tuhan sertamu. Terpujilah engkau di antara wanita, "
    "dan terpujilah buah tubuhmu, Yesus. Santa Maria, bunda Allah, doakanlah kami yang berdosa ini "
    "sekarang dan waktu kami mati. Amin.")
KEMULIAAN = ("Kemuliaan kepada Bapa dan Putra dan Roh Kudus, seperti pada permulaan, sekarang, "
    "selalu, dan sepanjang segala abad. Amin.")
FATIMA = ("Ya Yesus yang baik, ampunilah dosa-dosa kami. Selamatkanlah kami dari api neraka, "
    "dan hantarlah jiwa-jiwa ke surga, terlebih jiwa-jiwa yang sangat membutuhkan kerahiman-Mu. Amin.")

PERISTIWA = {
    "gembira": ("Peristiwa Gembira", "Senin dan Sabtu, juga masa Adven dan Natal", [
        "Maria menerima kabar gembira dari Malaikat Gabriel",
        "Maria mengunjungi Elisabet, saudarinya",
        "Yesus dilahirkan di Betlehem",
        "Yesus dipersembahkan dalam Bait Allah",
        "Yesus diketemukan dalam Bait Allah",
    ]),
    "sedih": ("Peristiwa Sedih", "Selasa dan Jumat, juga masa Prapaskah", [
        "Yesus berdoa kepada Bapa-Nya di surga dalam sakratul maut",
        "Yesus didera",
        "Yesus dimahkotai duri",
        "Yesus memanggul salib-Nya ke Gunung Kalvari",
        "Yesus wafat di salib",
    ]),
    "mulia": ("Peristiwa Mulia", "Rabu dan Minggu, juga masa Paskah", [
        "Yesus bangkit dari kematian",
        "Yesus naik ke surga",
        "Roh Kudus turun atas para Rasul",
        "Maria diangkat ke surga",
        "Maria dimahkotai di surga",
    ]),
    "terang": ("Peristiwa Terang", "Kamis", [
        "Yesus dibaptis di Sungai Yordan",
        "Yesus menyatakan diri-Nya dalam pesta pernikahan di Kana",
        "Yesus memberitakan Kerajaan Allah dan menyerukan pertobatan",
        "Yesus menampakkan kemuliaan-Nya",
        "Yesus menetapkan Ekaristi",
    ]),
}

def rosario(key):
    name, days, titles = PERISTIWA[key]
    blocks = [
              H("Pembukaan"),
              N("Tanda Salib"), T(TANDA_SALIB),
              N("Aku Percaya"), T(AKU_PERCAYA),
              N("Bapa Kami (1x)"), T(BAPA_KAMI),
              N("Salam Maria (3x), untuk iman, harapan, dan kasih"), T(SALAM_MARIA),
              N("Kemuliaan"), T(KEMULIAAN)]
    for i, title in enumerate(titles, 1):
        blocks += [H(f"Peristiwa {i}"), C(title),
                   N("Bapa Kami (1x) · Salam Maria (10x) · Kemuliaan · Ya Yesus yang baik")]
    blocks += [H("Doa-doa"),
               N("Bapa Kami"), T(BAPA_KAMI),
               N("Salam Maria"), T(SALAM_MARIA),
               N("Kemuliaan"), T(KEMULIAAN),
               N("Ya Yesus yang baik (Doa Fatima)"), T(FATIMA),
               H("Penutup"),
               N("Tutup dengan doa penutup Rosario dari buku doa yang biasa dipakai sel, lalu Tanda Salib."),
               T(TANDA_SALIB)]
    return {"id": f"rosario_{key}", "group": "Doa Rosario", "title": name,
            "subtitle": days[0].upper() + days[1:],
            "source": "Doa pokok Gereja Katolik. Urutan dan judul peristiwa dicek dengan Panduan Doa Rosario (detik.com, 2024).",
            "blocks": blocks}

syafaat = {
    "id": "syafaat", "group": "Doa Sel", "title": "Doa Syafaat",
    "subtitle": "Template untuk yang bertugas syafaat",
    "source": "Template Doa Syafaat KTM (format tidak baku, bisa jadi pedoman).",
    "blocks": [
        N("Format ini TIDAK BAKU, tapi bisa jadi pedoman buat yang tugas syafaat."),
        N("Tanyakan dulu ke teman-teman, ada yang mau titip doa untuk didoakan bersama?"),
        H("Untuk pengajaran"),
        T("Tuhan, terima kasih untuk pengajaran hari ini, yaitu (sebutkan materi pengajaran). "
          "Bimbinglah kami agar dapat melaksanakan pengajaran ini dan semoga menghasilkan buah yang baik dan berguna bagi kami."),
        N("Silakan ditambah atau dikurangi sesuai situasi."),
        H("Untuk Gereja"),
        T("Tuhan, pada malam hari ini, kami juga ingin berdoa bagi Bapa Paus Leo XIV dan para uskup serta romo. "
          "Bimbinglah mereka, Tuhan, agar mereka selalu diberikan kekuatan dan kesehatan dalam menjalankan tanggung jawabnya "
          "dan dapat membimbing seluruh umat Katolik untuk menyadari kehadiran-Mu, dan seluruh umat dapat bersatu hati "
          "memuji, memuliakan, dan mencintai Engkau."),
        R("Marilah kita mohon..."),
        H("Untuk para selibater"),
        T("Kami juga ingin berdoa bagi suster Putri Karmel, Frater CSE, dan semua selibater dari kongregasi lainnya. "
          "Semoga mereka selalu Engkau berikan kekuatan, kesehatan, dan kesetiaan agar dapat menjalankan tugas dan "
          "tanggung jawabnya untuk melayani umat-Mu dan menjaga hatinya dalam memenuhi panggilan-Mu selalu."),
        R("Marilah kita mohon..."),
        H("Untuk tempat sel"),
        T("Kami juga ingin berdoa bagi rumah (nama)/Gereja yang kami pakai untuk sel hari ini. Tuhan, berkatilah "
          "(rumah ini/Gereja ini) agar selalu dapat menjadi rumah doa-Mu. Berkatilah (nama pemilik) dan seisi rumah "
          "(atau Gereja) ini agar selalu diberikan berkat dan kesehatan, serta setiap orang yang menggunakannya dapat "
          "memuji dan memuliakan nama-Mu selalu."),
        R("Marilah kita mohon..."),
        H("Untuk yang belum hadir"),
        T("Kami juga ingin berdoa bagi teman-teman kami yang belum dapat hadir dalam pertemuan sel hari ini. Bapa, "
          "berkatilah mereka dalam kegiatan mereka hari ini. Sertailah mereka dalam aktivitas mereka saat ini dan "
          "semoga mereka dapat berkumpul dengan kami dalam pertemuan sel minggu depan."),
        R("Marilah kita mohon..."),
        H("Ujud pribadi"),
        T("Teman-teman, mari kita sampaikan ujud-ujud doa kita kepada Bapa..."),
        H("Saling mendoakan"),
        T("Teman-teman, mari kita doakan teman di sebelah kiri kita."),
        N("Jangan buru-buru, beri waktu untuk doa."), R("Amin."),
        T("Mari kita doakan teman di sebelah kanan kita."),
        N("Jangan buru-buru, beri waktu untuk doa."), R("Amin."),
        H("Penutup"),
        T("Mari bersama kita doakan Doa Penyerahan."),
        N("Buka Doa Penyerahan di daftar doa."),
    ],
}

penyerahan_text = [
    ["Allah Tritunggal", "yang Mahakudus, Bapa, Putera, dan Roh Kudus,",
     "kami bersyukur dan berterima kasih atas segala kasih", "dan rahmat yang telah kami peroleh hingga saat ini."],
    ["Pada permulaan hari ini", "kami menyerahkan Bapak Pendiri",
     "dan seluruh anggota komunitas: para suster Putri Karmel,", "para Frater CSE dan saudara-saudari dari",
     "Komunitas Tritunggal Mahakudus beserta segala", "rencana kerja kami ke dalam penyelenggaraan-Mu.",
     "Kami serahkan diri kami seutuhnya kepada-Mu.", "Bentuklah, ubahlah, pakailah kami", "sesuai dengan kehendak-Mu."],
    ["Bimbinglah kami agar kami senantiasa sadar", "untuk hidup di hadirat-Mu, siang malam berjaga-jaga",
     "dalam doa dan merenungkan hukum-Mu.", "Berkatilah kami agar kami dapat menghayati",
     "semangat dan cara hidup yang telah Kau nyatakan", "melalui Bapak Pendiri kami, serta melaksanakan",
     "cinta persaudaraan yang tulus ikhlas", "dalam kehidupan sehari-hari."],
    ["Pakailah kami sebagai saluran cinta kasih-Mu", "kepada sesama, serta alat-Mu yang peka dan rela",
     "guna terlaksananya kehendak dan rencana", "keselamatan-Mu di dunia ini.",
     "Penuhilah hati kami dengan cinta dan kuasa-Mu agar", "kami terbuka terhadap karya dan bimbingan Roh Kudus."],
    ["Mohonkanlah bagi kami ya Santa Maria Bunda Allah", "kesucian, kemurnian dan karunia-karunia Roh Kudus",
     "dalam hidup dan pelayanan kami.", "Lindungilah kami dalam naungan skapulir suci",
     "dan mantol keibuan serta hatimu yang tersuci", "agar saat godaan dunia datang dan begitu memikat,",
     "kami tetap teguh dan setia dalam jalan Puteramu."],
    ["Lindungilah dan tolonglah kami", "ya Malaikat Agung St. Mikhael",
     "dalam pertempuran melawan kekejian dan tipu daya iblis.", "Usirlah kembali ke dalam neraka, iblis beserta",
     "dengan seluruh bala tentara roh jahatnya", "yang berkeliaran di dunia untuk membinasakan jiwa-jiwa.",
     "Biarlah Tuhan mengambil semua kekuasaannya", "yang merugikan kami sehingga hidup kami",
     "menjadi pujian bagi kemuliaan Allah kini", "dan selama-lamanya.", "Amin."],
]
penyerahan = {
    "id": "penyerahan", "group": "Doa Sel", "title": "Doa Penyerahan",
    "subtitle": "Komunitas Tritunggal Mahakudus",
    "source": "Lembar Doa Penyerahan KTM.",
    "blocks": [C(" ".join(p)) for p in penyerahan_text],
}

novena = {
    "id": "novena_theresia", "group": "Novena", "title": "Novena 24 Kemuliaan",
    "subtitle": "Kepada St. Theresia dari Kanak-kanak Yesus",
    "source": "Cara doa mengikuti \"Novena of the Twenty-four Glory Bes\" (EWTN). Teks Kemuliaan: doa pokok Gereja Katolik.",
    "blocks": [
        N("Novena ini cocok untuk Sel Theresia Lisieux. Didoakan 9 hari berturut-turut, boleh kapan saja, "
          "terutama menjelang pestanya tanggal 1 Oktober."),
        H("Cara berdoa"),
        T("1. Awali dengan Tanda Salib."),
        T("2. Sampaikan ujud novena kepada Allah, dengan perantaraan St. Theresia dari Kanak-kanak Yesus."),
        T("3. Doakan Kemuliaan 24 kali, sebagai ucapan syukur kepada Allah atas 24 tahun hidup St. Theresia."),
        T("4. Lakukan setiap hari selama 9 hari."),
        T("5. Tutup dengan Tanda Salib."),
        H("Tanda Salib"), T(TANDA_SALIB),
        H("Kemuliaan (24x)"), T(KEMULIAAN),
        N("Kalau sel punya teks doa novena sendiri, kirimkan dan akan ditambahkan di sini."),
    ],
}

novena_tiga = {
    "id": "novena_tiga_salam_maria", "group": "Novena", "title": "Novena 3x Salam Maria",
    "subtitle": "Menghormati kuasa, kebijaksanaan, dan kasih Bunda Maria",
    "source": "Devosi Tiga Salam Maria (tradisi St. Mechtildis), mengikuti Aleteia dan The Catholic Company. "
              "Cara novena 9 hari mengikuti Medcom.id. Teks Salam Maria dan Kemuliaan: doa pokok Gereja Katolik.",
    "blocks": [
        N("Didoakan 9 hari berturut-turut. Ada yang mendoakannya dua kali sehari pada jam yang sama, "
          "ada juga yang sekali sehari. Ikuti kebiasaan sel."),
        H("Pembukaan"),
        N("Tanda Salib"), T(TANDA_SALIB),
        N("Sampaikan ujud permohonan kepada Allah dengan perantaraan Bunda Maria."),
        H("Salam Maria pertama"),
        N("Untuk menghormati kuasa yang diberikan Allah Bapa kepada Bunda Maria."),
        T(SALAM_MARIA),
        H("Salam Maria kedua"),
        N("Untuk menghormati kebijaksanaan yang diberikan Allah Putra kepada Bunda Maria."),
        T(SALAM_MARIA),
        H("Salam Maria ketiga"),
        N("Untuk menghormati kasih yang dicurahkan Allah Roh Kudus kepada Bunda Maria."),
        T(SALAM_MARIA),
        H("Penutup"),
        N("Kemuliaan"), T(KEMULIAAN),
        N("Tanda Salib"), T(TANDA_SALIB),
        N("Kalau sel memakai teks novena yang lebih panjang dari buku doa, kirimkan dan akan ditambahkan di sini."),
    ],
}

data = {"prayers": [syafaat, penyerahan] + [rosario(k) for k in PERISTIWA] + [novena_tiga, novena]}
out = os.path.join(os.path.dirname(__file__), "..", "assets", "data", "doa.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=1)
print("ok", len(data["prayers"]))
