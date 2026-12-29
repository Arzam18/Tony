sabit AZAMİ_İZ = 4096;
sabit AZAMİ_KAT = 128;
sabit MAT = 30000;
sabit SONSUZ = 31000;
sabit YARIM = 1;
sabit GEÇERKEN = 2;
sabit ROK = 3;

yapı Konum {
    tahta: u8[64];
    bit_tahtası: u64[13];
    renkler: u64[2];
    şah: i64[2];
    sıra: i64;
    rok: i64;
    rok_kalesi: i64[4];
    geçer: i64;
    elli: i64;
    tam: i64;
    anahtar: u64;
    iz_sayısı: i64;
    dönüşsüz: i64;
    yol: u64;
    ağ_etkin: i64;
    geçmiş: u64[AZAMİ_İZ];
    öz: i16[6144];
}

yapı İz {
    kare: u8[4];
    taş: u8[4];
    yeni: u8[4];
    adet: i64;
    rok: i64;
    geçer: i64;
    elli: i64;
    tam: i64;
    anahtar: u64;
    yol: u64;
    dönüşsüz: i64;
    dolu: u64;
    şah: u8[2];
}

yapı ŞahSorgusu {
    hedef: u64[7];
    açan: u64;
    şah: i64;
    hazır: i64;
    özel: i64;
}

yapı Hamleler {
    hamle: i64[512];
    adet: i64;
    tehdit: i64;
    denenen: u16[64];
    alışlar: u16[64];
    şs_alan: u64[11];
    ara_dolgu: u8[24];
    değer: i32[512];
    alış: i8[512];
}

işlev liste_şs(l: Hamleler): ŞahSorgusu {
    dön gör(ŞahSorgusu, adres(l.şs_alan));
}
genel oyun: Konum;
genel taş_anahtarı: u64[832];
genel sıra_anahtarı: u64;
genel rok_anahtarı: u64[256];
genel geçer_anahtarı: u64[8];
genel döngü_fark: u64[8192];
genel döngü_geçiş: u16[8192];
genel satranç960: i64 = 0;
genel ağ: adres = 0;
genel ağ_eşli: i64 = 0;
genel ayar_ilanı: i64 = 0;

işlev ağı_bırak() {
    eğer ağ != 0 {
        eğer ağ_eşli > 0 {
            dosya_eşlemeyi_bırak(ağ, ağ_eşli);
        } yoksa {
            hizalı_bırak(ağ);
        }
    }
    ağ = 0;
    ağ_türü = 0;
    ağ_eşli = 0;
    s8_netv5_hızlı = 0;
    s8_netv5_değer = 0;
    s8_att_etkin = 0;
}

işlev büyük_ayır(n: i64): adres {
    eğer n < 1048576 {
        dön hizalı_ayır(n, 64);
    }
    m := (n + 2097151) / 2097152 * 2097152;
    p := hizalı_ayır(m, 2097152);
    eğer p == 0 {
        dön hizalı_ayır(n, 64);
    }
    büyük_sayfa_öner(p, m);
    dön p;
}
genel ağ_türü: i64 = 0;
genel çıktı_kilidi: i64 = 0;
genel çıktı: dosya = 0;
genel at_alanı: u64[64];
genel şah_alanı: u64[64];
genel piyon_alanı: u64[128];
genel kale_ışını: u64[64];
genel fil_ışını: u64[64];
genel düz_komşu: u64[64];
genel çapraz_komşu: u64[64];
genel aradaki_kareler: u64[4096];
genel aynı_hat: u64[4096];

işlev yaz(m: adres) {
    dosya_yaz(m, metin_uzunluğu(m), çıktı);
}

işlev harf_yaz(c: i64) {
    b := dizi(8);
    bayt_yaz(b, 0, c);
    dosya_yaz(b, 1, çıktı);
}

işlev metin_satırı(m: adres) {
    yaz(m);
    harf_yaz(10);
}

işlev rakam(n: i64) {
    b := dizi(32);
    sayı_metin(b, n);
    yaz(b);
}

işlev satır_sonu() {
    harf_yaz(10);
    dosya_boşalt(çıktı);
}

işlev hata(m: adres) {
    kilit_al(&çıktı_kilidi);
    yaz("info string hata: ");
    metin_satırı(m);
    dosya_boşalt(çıktı);
    kilit_bırak(&çıktı_kilidi);
}

işlev renk(t: i64): i64 {
    dön t > 6;
}

işlev tür(t: i64): i64 {
    dön seç(t > 6, t - 6, t);
}

işlev bit(k: i64): u64 {
    dön u64(1) << u64(k);
}

işlev hamle_yapısı(a: i64, b: i64, t: i64): i64 {
    dön a | (b << 6) | (t << 12);
}

işlev kaynak(h: i64): i64 {
    dön h & 63;
}

işlev hedef(h: i64): i64 {
    dön (h >> 6) & 63;
}

işlev hamle_türü(h: i64): i64 {
    dön h >> 12;
}

işlev dolu(k: Konum): u64 {
    dön k.renkler[0] | k.renkler[1];
}

işlev döngü_y0(x: u64): i64 {
    dön i64(x & u64(8191));
}

işlev döngü_y1(x: u64): i64 {
    dön i64((x >> u64(29)) & u64(8191));
}

işlev döngü_kur() {
    bellek_sıfırla(adres(döngü_fark), 8192 * 8);
    bellek_sıfırla(adres(döngü_geçiş), 8192 * 2);
    yinele(r := 0; r < 2; r += 1) {
        yinele(c := 2; c <= 6; c += 1) {
            t := r * 6 + c;
            yinele(a := 0; a < 64; a += 1) {
                alan := saldırı(c, a, u64(0), r);
                yinele(b := a + 1; b < 64; b += 1) {
                    eğer (alan & bit(b)) == u64(0) {
                        sürdür;
                    }
                    fark: u64 := taş_anahtarı[t * 64 + a] ^ taş_anahtarı[t * 64 + b] ^ sıra_anahtarı;
                    kod: u16 := u16(hamle_yapısı(a, b, 0));
                    y := döngü_y0(fark);
                    1 iken {
                        eski_f := döngü_fark[y];
                        eski_k := döngü_geçiş[y];
                        döngü_fark[y] = fark;
                        döngü_geçiş[y] = kod;
                        eğer eski_f == u64(0) {
                            kır;
                        }
                        fark = eski_f;
                        kod = eski_k;
                        y = seç(y == döngü_y0(fark), döngü_y1(fark), döngü_y0(fark));
                    }
                }
            }
        }
    }
}

işlev anahtarları_kur() {
    geometriyi_kur();
    tohum: u64 := u64(0x544f4e59554b554b);
    yinele(i := 0; i < 832; i += 1) {
        taş_anahtarı[i] = rastgele64(&tohum);
    }
    sıra_anahtarı = rastgele64(&tohum);
    yinele(i := 0; i < 256; i += 1) {
        rok_anahtarı[i] = rastgele64(&tohum);
    }
    yinele(i := 0; i < 8; i += 1) {
        geçer_anahtarı[i] = rastgele64(&tohum);
    }
    döngü_kur();
    ayar_tablolarını_kur();
}

işlev geometriyi_kur() {
    saldırı_çizgilerini_kur();
    sihir_kur();
    yinele(a := 0; a < 64; a += 1) {
        at_alanı[a] = satranç_at(a);
        şah_alanı[a] = satranç_şah(a);
        piyon_alanı[a] = satranç_piyon(a, 0);
        piyon_alanı[64 + a] = satranç_piyon(a, 1);
        kale_ışını[a] = kale_saldırısı(a, u64(0));
        fil_ışını[a] = fil_saldırısı(a, u64(0));
        düz_komşu[a] = şah_alanı[a] & kale_ışını[a];
        çapraz_komşu[a] = şah_alanı[a] & fil_ışını[a];
        yinele(b := 0; b < 64; b += 1) {
            dx := b % 8 - a % 8;
            dy := b / 8 - a / 8;
            i := a * 64 + b;
            aradaki_kareler[i] = u64(0);
            aynı_hat[i] = u64(0);
            eğer a == b || !(dx == 0 || dy == 0 || dx == dy || dx == -dy) {
                sürdür;
            }
            sx := seç(dx > 0, 1, seç(dx < 0, -1, 0));
            sy := seç(dy > 0, 1, seç(dy < 0, -1, 0));
            x := a % 8 + sx;
            y := a / 8 + sy;
            x != b % 8 || y != b / 8 iken {
                aradaki_kareler[i] |= bit(y * 8 + x);
                x += sx;
                y += sy;
            }
            x = a % 8;
            y = a / 8;
            x - sx >= 0 && x - sx < 8 && y - sy >= 0 && y - sy < 8 iken {
                x -= sx;
                y -= sy;
            }
            x >= 0 && x < 8 && y >= 0 && y < 8 iken {
                aynı_hat[i] |= bit(y * 8 + x);
                x += sx;
                y += sy;
            }
        }
    }
}

yapı SaldırıÇizgisi {
    çift: u64;
    ters_çift: u64;
    dikey: u64;
    çapraz: u64;
    ters: u64;
}
genel saldırı_çizgisi: SaldırıÇizgisi[64];
genel sıra_saldırısı: u8[2048];

işlev saldırı_çizgilerini_kur() {
    yinele(a := 0; a < 64; a += 1) {
        g := saldırı_çizgisi[a];
        b := bit(a);
        g.çift = b << u64(1);
        g.ters_çift = bayt_ters(b) << u64(1);
        g.dikey = u64(0);
        g.çapraz = u64(0);
        g.ters = u64(0);
        yinele(c := 0; c < 64; c += 1) {
            eğer c % 8 == a % 8 {
                g.dikey |= bit(c);
            }
            eğer c / 8 - c % 8 == a / 8 - a % 8 {
                g.çapraz |= bit(c);
            }
            eğer c / 8 + c % 8 == a / 8 + a % 8 {
                g.ters |= bit(c);
            }
        }
    }
    yinele(f := 0; f < 8; f += 1) {
        yinele(o := 0; o < 256; o += 1) {
            alan := 0;
            yinele(x := f - 1; x >= 0; x -= 1) {
                alan |= 1 << x;
                eğer (o &(1 << x)) != 0 {
                    kır;
                }
            }
            yinele(x := f + 1; x < 8; x += 1) {
                alan |= 1 << x;
                eğer (o &(1 << x)) != 0 {
                    kır;
                }
            }
            sıra_saldırısı[f * 256 + o] = u8(alan);
        }
    }
}

işlev çizgi_saldırısı(d: u64, m: u64, b: u64, t: u64): u64 {
    o := d & m;
    dön ((o - b) ^ bayt_ters(bayt_ters(o) - t)) & m;
}

işlev kale_çizgi(a: i64, d: u64): u64 {
    g := saldırı_çizgisi[a];
    m := g.dikey;
    b := g.çift;
    t := g.ters_çift;
    y := a & 56;
    sıra := u64(sıra_saldırısı[(a & 7) * 256 + i64((d >> u64(y)) & u64(255))]) << u64(y);
    dön sıra | çizgi_saldırısı(d, m, b, t);
}

işlev fil_çizgi(a: i64, d: u64): u64 {
    g := saldırı_çizgisi[a];
    m := g.çapraz;
    n := g.ters;
    b := g.çift;
    t := g.ters_çift;
    dön çizgi_saldırısı(d, m, b, t) | çizgi_saldırısı(d, n, b, t);
}

yapı Sihir {
    maske: u64;
    çarpan: u64;
    tablo: adres;
    kaydır: u64;
}
genel sihir: Sihir[128];
genel sihir_saldırı: u64[107648];
tablo kale_çarpan: u64[64] = {
    0x09800110400080a0, 0xc940001008402000, 0x0200220080100841, 0x4100100004210009, 0x0280020400080080,
    0x0300120400090008, 0x0480020000800100, 0x8180104420800100, 0x2a00802040008000, 0x011300400100a180,
    0x0240801000200080, 0x000200200a001040, 0x8000808008000400, 0x849e001005720028, 0x2005002401000200,
    0x0001000041000082, 0x3040888000304001, 0x0400808040002000, 0x40c3888020001000, 0x0020808008001002,
    0x8012020010040820, 0x0200808002000400, 0x0008040010028841, 0x502802000410a041, 0x0000410100208000,
    0x0050850100204000, 0x8042004200182080, 0x8000100080800800, 0x0a04008080080006, 0x4020020080800400,
    0x1205620400083001, 0x0004024200049403, 0x1400804002800023, 0x0400401002402002, 0x04a2820046002012,
    0x2400204202000810, 0xa080100501000800, 0x0002000400808002, 0x0b02820824007001, 0x0048908c02002041,
    0x0480004020014009, 0x01a0008040008020, 0x8200200010008080, 0x1000100101090020, 0x5000080100910004,
    0x2002000204008080, 0x9215020148140010, 0x0880240040820001, 0x1801008040220200, 0x0001004626058200,
    0x2029200040150100, 0x0408204810030300, 0x0020080004008080, 0x0044001008200401, 0x0806c11002080400,
    0x4001000271820500, 0x0809028000205441, 0x8047020082102442, 0x1000120040800822, 0x0025441000210009,
    0x408a000820100402, 0x0242008801441002, 0x0900080241100084, 0x0002008100204402
};
tablo fil_çarpan: u64[64] = {
    0x7004480200421200, 0x2402300102208060, 0x0048083100200040, 0x041c10d206090060, 0x040424200040a091,
    0x0002080444004000, 0x480a011002110014, 0x208810880108202a, 0x9430420419140300, 0x2201220444440141,
    0x0000105102003004, 0x0010044408840000, 0x0500445040081204, 0x0000220802083008, 0x8009028804026204,
    0x0800008221100204, 0x2010008404304400, 0x80c8206022040040, 0x0002000104040280, 0x0208020082004000,
    0x4004200202010003, 0x008a002108112401, 0x0080400212300410, 0x0000420200621808, 0x2168040822208200,
    0x0204200031810300, 0x080c101001044080, 0x086c040000410200, 0x0021010001904004, 0x1002810002806001,
    0x5100840306013400, 0x650081000a111080, 0x104410080004202c, 0x0001041015823048, 0x1001840108100840,
    0x0000400808408200, 0x8101020400220102, 0x4048120088041002, 0x0808022080104800, 0x0288020032004104,
    0x0004522050000404, 0x0662081c020c0408, 0x0000c86190001800, 0x0040002018001100, 0x8000210202000420,
    0xc0300510010000a4, 0x0020420401000040, 0x0048010050800200, 0x24a2020144422004, 0x1000808088204001,
    0x0002104402210902, 0x0210001020880410, 0x2801008410440002, 0x0001200902082444, 0x20400302040100c2,
    0x0005240c004208c0, 0x1004208210a0202a, 0x0040008084012008, 0x0090838452009000, 0x018228114c20a800,
    0x1021086a44208220, 0x0082424a10102081, 0x1800102441184600, 0x04400244240c2040
};

işlev kale_saldırısı(a: i64, d: u64): u64 {
    m := sihir[a];
    dön u64_oku(m.tablo, i64(((d & m.maske) * m.çarpan) >> m.kaydır));
}

işlev fil_saldırısı(a: i64, d: u64): u64 {
    m := sihir[64 + a];
    dön u64_oku(m.tablo, i64(((d & m.maske) * m.çarpan) >> m.kaydır));
}

işlev sihir_kur() {
    baş := 0;
    yinele(k := 0; k < 2; k += 1) {
        yinele(a := 0; a < 64; a += 1) {
            m := sihir[k * 64 + a];
            mask := u64(0);
            yinele(b := 0; b < 64; b += 1) {
                dx := b % 8 - a % 8;
                dy := b / 8 - a / 8;
                uygun := seç(k == 0, (dx == 0) != (dy == 0), (dx == dy || dx == -dy) && dx != 0);
                sx := seç(dx > 0, 1, seç(dx < 0, -1, 0));
                sy := seç(dy > 0, 1, seç(dy < 0, -1, 0));
                x := b % 8 + sx;
                y := b / 8 + sy;
                eğer uygun && x >= 0 && x < 8 && y >= 0 && y < 8 {
                    mask |= bit(b);
                }
            }
            m.maske = mask;
            m.çarpan = seç(k == 0, kale_çarpan[a], fil_çarpan[a]);
            m.kaydır = u64(64 - bit_say(i64(mask)));
            m.tablo = adres_ekle(adres(sihir_saldırı), baş * 8);
            baş += 1 << bit_say(i64(mask));
            b := u64(0);
            1 iken {
                v := seç(k == 0, kale_çizgi(a, b), fil_çizgi(a, b));
                i := i64((b * m.çarpan) >> m.kaydır);
                u64_yaz(m.tablo, i, v);
                b = (b - mask) & mask;
                eğer b == u64(0) {
                    kır;
                }
            }
        }
    }
}

işlev saldırı(t: i64, s: i64, d: u64, r: i64): u64 {
    eğer t == 1 {
        dön piyon_alanı[r * 64 + s];
    }
    eğer t == 2 {
        dön at_alanı[s];
    }
    eğer t == 3 {
        dön fil_saldırısı(s, d);
    }
    eğer t == 4 {
        dön kale_saldırısı(s, d);
    }
    eğer t == 5 {
        dön fil_saldırısı(s, d) | kale_saldırısı(s, d);
    }
    dön şah_alanı[s];
}

işlev saldıranlar(k: Konum, s: i64, r: i64, d: u64): u64 {
    a := r * 6;
    dön (piyon_alanı[(1 - r) * 64 + s] & k.bit_tahtası[a + 1]) | (at_alanı[s] & k.bit_tahtası[a + 2]) | (fil_saldırısı(s, d) &(k.bit_tahtası[a + 3] | k.bit_tahtası[a + 5])) | (kale_saldırısı(s, d) &(k.bit_tahtası[a + 4] | k.bit_tahtası[a + 5])) | (şah_alanı[s] & k.bit_tahtası[a + 6]);
}

işlev saldırıda(k: Konum, s: i64, r: i64, d: u64): i64 {
    a := r * 6;
    eğer ((piyon_alanı[(1 - r) * 64 + s] & k.bit_tahtası[a + 1]) | (at_alanı[s] & k.bit_tahtası[a + 2]) | (şah_alanı[s] & k.bit_tahtası[a + 6])) != u64(0) {
        dön 1;
    }
    dq := k.bit_tahtası[a + 3] | k.bit_tahtası[a + 5];
    eğer (fil_ışını[s] & dq) != u64(0) && (fil_saldırısı(s, d) & dq) != u64(0) {
        dön 1;
    }
    rq := k.bit_tahtası[a + 4] | k.bit_tahtası[a + 5];
    dön (kale_ışını[s] & rq) != u64(0) && (kale_saldırısı(s, d) & rq) != u64(0);
}

işlev saldırıda_hariç(k: Konum, s: i64, r: i64, d: u64, hariç: u64): i64 {
    a := r * 6;
    eğer (((piyon_alanı[(1 - r) * 64 + s] & k.bit_tahtası[a + 1]) | (at_alanı[s] & k.bit_tahtası[a + 2]) | (şah_alanı[s] & k.bit_tahtası[a + 6])) & hariç) != u64(0) {
        dön 1;
    }
    dq := (k.bit_tahtası[a + 3] | k.bit_tahtası[a + 5]) & hariç;
    eğer (fil_ışını[s] & dq) != u64(0) && (fil_saldırısı(s, d) & dq) != u64(0) {
        dön 1;
    }
    rq := (k.bit_tahtası[a + 4] | k.bit_tahtası[a + 5]) & hariç;
    dön (kale_ışını[s] & rq) != u64(0) && (kale_saldırısı(s, d) & rq) != u64(0);
}

işlev şah_tehditte(k: Konum): i64 {
    dön saldırıda(k, k.şah[k.sıra], 1 - k.sıra, dolu(k));
}

işlev taş_koy(k: Konum, s: i64, t: i64) {
    eski := i64(k.tahta[s]);
    b := bit(s);
    eğer eski != 0 {
        k.bit_tahtası[eski] ^= b;
        k.renkler[renk(eski)] ^= b;
        k.anahtar ^= taş_anahtarı[eski * 64 + s];
        eğer tür(eski) == 6 {
            k.şah[renk(eski)] = -1;
        }
    }
    k.tahta[s] = u8(t);
    eğer t != 0 {
        k.bit_tahtası[t] |= b;
        k.renkler[renk(t)] |= b;
        k.anahtar ^= taş_anahtarı[t * 64 + s];
        eğer tür(t) == 6 {
            k.şah[renk(t)] = s;
        }
    }
}

işlev iz_kare(k: Konum, g: İz, s: i64) {
    yinele(i := 0; i < g.adet; i += 1) {
        eğer i64(g.kare[i]) == s {
            dön 0;
        }
    }
    g.kare[g.adet] = u8(s);
    g.taş[g.adet] = k.tahta[s];
    g.adet += 1;
}

işlev hak_anahtarı(k: Konum): u64 {
    h: u64 := 0;
    yinele(i := 0; i < 4; i += 1) {
        eğer (k.rok &(1 << i)) != 0 {
            h ^= rok_anahtarı[i * 64 + k.rok_kalesi[i]];
        }
    }
    dön h;
}

işlev geçer_yasal(k: Konum): i64 {
    eğer k.geçer < 0 {
        dön 0;
    }
    r := k.sıra;
    alınan := k.geçer + seç(r == 0, -8, 8);
    aday := satranç_piyon(k.geçer, 1 - r) & k.bit_tahtası[r * 6 + 1];
    aday != u64(0) iken {
        a := ilk_bit(i64(aday));
        aday &= aday - u64(1);
        p := (1 - r) * 6 + 1;
        k.bit_tahtası[p] ^= bit(alınan);
        d := (dolu(k) & ~(bit(a) | bit(alınan))) | bit(k.geçer);
        yasak := saldırıda(k, k.şah[r], 1 - r, d);
        k.bit_tahtası[p] ^= bit(alınan);
        eğer !yasak {
            dön 1;
        }
    }
    dön 0;
}

işlev konum_anahtarı(k: Konum): u64 {
    h := hak_anahtarı(k);
    eğer k.sıra != 0 {
        h ^= sıra_anahtarı;
    }
    yinele(s := 0; s < 64; s += 1) {
        eğer k.tahta[s] != u8(0) {
            h ^= taş_anahtarı[i64(k.tahta[s]) * 64 + s];
        }
    }
    eğer geçer_yasal(k) {
        h ^= geçer_anahtarı[k.geçer % 8];
    }
    dön h;
}

işlev taş_geri_koy(k: Konum, s: i64, t: i64) {
    eski := i64(k.tahta[s]);
    b := bit(s);
    eğer eski != 0 {
        k.bit_tahtası[eski] ^= b;
        k.renkler[renk(eski)] ^= b;
        eğer tür(eski) == 6 {
            k.şah[renk(eski)] = -1;
        }
    }
    k.tahta[s] = u8(t);
    eğer t != 0 {
        k.bit_tahtası[t] |= b;
        k.renkler[renk(t)] |= b;
        eğer tür(t) == 6 {
            k.şah[renk(t)] = s;
        }
    }
}

işlev ilerle(k: Konum, h: i64, g: İz) {
    g.rok = k.rok;
    g.geçer = k.geçer;
    g.elli = k.elli;
    g.tam = k.tam;
    g.anahtar = k.anahtar;
    g.yol = k.yol;
    g.dönüşsüz = k.dönüşsüz;
    a := kaynak(h);
    b := hedef(h);
    ht := hamle_türü(h);
    t := i64(k.tahta[a]);
    r := k.sıra;
    eğer k.geçer >= 0 && geçer_yasal(k) {
        k.anahtar ^= geçer_anahtarı[k.geçer % 8];
    }
    k.geçer = -1;
    k.elli += 1;
    ba := bit(a);
    bb := bit(b);
    ab := ba | bb;
    eğer ht == 0 {
        eski_b := i64(k.tahta[b]);
        ana := k.anahtar ^ sıra_anahtarı ^ taş_anahtarı[t * 64 + a] ^ taş_anahtarı[t * 64 + b];
        eğer eski_b != 0 {
            ana ^= taş_anahtarı[eski_b * 64 + b];
        }
        tt_öngetir(ana);
        g.kare[0] = u8(a);
        g.taş[0] = u8(t);
        g.yeni[0] = u8(0);
        g.kare[1] = u8(b);
        g.taş[1] = u8(eski_b);
        g.yeni[1] = u8(t);
        g.adet = 2;
        k.tahta[a] = u8(0);
        k.tahta[b] = u8(t);
        k.bit_tahtası[t] ^= ab;
        k.renkler[r] ^= ab;
        k.anahtar = ana;
        eğer eski_b != 0 {
            k.elli = 0;
            k.bit_tahtası[eski_b] ^= bb;
            k.renkler[renk(eski_b)] ^= bb;
            eğer tür(eski_b) == 6 {
                k.şah[renk(eski_b)] = -1;
            }
        }
        eğer tür(t) == 1 {
            k.elli = 0;
        } yoksa eğer tür(t) == 6 {
            k.şah[r] = b;
        }
    } yoksa {
        g.adet = 0;
        eğer tür(t) == 1 || (ht != ROK && k.tahta[b] != u8(0)) {
            k.elli = 0;
        }
        eğer ht == ROK {
            son := r * 56 + seç(b > a, 6, 2);
            kale_son := r * 56 + seç(b > a, 5, 3);
            iz_kare(k, g, a);
            iz_kare(k, g, b);
            iz_kare(k, g, son);
            iz_kare(k, g, kale_son);
            taş_koy(k, a, 0);
            taş_koy(k, b, 0);
            taş_koy(k, son, t);
            taş_koy(k, kale_son, r * 6 + 4);
            yinele(i := 0; i < g.adet; i += 1) {
                g.yeni[i] = k.tahta[i64(g.kare[i])];
            }
        } yoksa {
            g.kare[0] = u8(a);
            g.taş[0] = u8(t);
            g.yeni[0] = u8(0);
            g.kare[1] = u8(b);
            g.taş[1] = k.tahta[b];
            taş_koy(k, a, 0);
            eğer ht == GEÇERKEN {
                s := b + seç(r == 0, -8, 8);
                g.kare[2] = u8(s);
                g.taş[2] = k.tahta[s];
                g.yeni[2] = u8(0);
                g.adet = 3;
                taş_koy(k, s, 0);
            } yoksa {
                g.adet = 2;
            }
            yeni_t := seç(ht >= 4, r * 6 + ht - 2, t);
            taş_koy(k, b, yeni_t);
            g.yeni[1] = u8(yeni_t);
            eğer ht == YARIM {
                k.geçer = (a + b) / 2;
            }
        }
        k.anahtar ^= sıra_anahtarı;
    }
    eğer k.rok != 0 && (satranç960 || (ab & u64(0x9100000000000091)) != u64(0)) {
        yinele(i := 0; i < 4; i += 1) {
            eğer (k.rok &(1 << i)) != 0 && ((tür(t) == 6 && i / 2 == r) || a == k.rok_kalesi[i] || b == k.rok_kalesi[i]) {
                k.rok &= ~(1 << i);
                k.anahtar ^= rok_anahtarı[i * 64 + k.rok_kalesi[i]];
            }
        }
    }
    k.sıra = 1 - r;
    k.tam += r;
    eğer ht == YARIM && geçer_yasal(k) {
        k.anahtar ^= geçer_anahtarı[k.geçer % 8];
    }
    eğer ht != 0 || k.rok != g.rok {
        tt_öngetir(k.anahtar);
    }
    eğer k.elli == 0 || k.rok != g.rok {
        k.dönüşsüz = k.iz_sayısı;
        k.yol = u64(0);
    }
    k.yol = döndür_sola(k.yol, 7) ^ k.anahtar;
    k.geçmiş[k.iz_sayısı] = k.anahtar;
    k.iz_sayısı += 1;
    g.dolu = dolu(k);
    g.şah[0] = u8(k.şah[0]);
    g.şah[1] = u8(k.şah[1]);
    eğer k.ağ_etkin {
        ağ_tazele(k);
    }
}

işlev geri(k: Konum, g: İz) {
    eğer g.adet == 2 && g.yeni[0] == u8(0) && g.yeni[1] == g.taş[0] {
        a := i64(g.kare[0]);
        b := i64(g.kare[1]);
        t := i64(g.taş[0]);
        eb := i64(g.taş[1]);
        bb := bit(b);
        ab := bit(a) | bb;
        rt := renk(t);
        k.tahta[a] = u8(t);
        k.tahta[b] = u8(eb);
        k.bit_tahtası[t] ^= ab;
        k.renkler[rt] ^= ab;
        eğer eb != 0 {
            k.bit_tahtası[eb] |= bb;
            k.renkler[renk(eb)] |= bb;
            eğer tür(eb) == 6 {
                k.şah[renk(eb)] = b;
            }
        }
        eğer tür(t) == 6 {
            k.şah[rt] = a;
        }
    } yoksa {
        yinele(i := g.adet - 1; i >= 0; i -= 1) {
            taş_geri_koy(k, i64(g.kare[i]), i64(g.taş[i]));
        }
    }
    k.sıra = 1 - k.sıra;
    k.rok = g.rok;
    k.geçer = g.geçer;
    k.elli = g.elli;
    k.tam = g.tam;
    k.anahtar = g.anahtar;
    k.yol = g.yol;
    k.dönüşsüz = g.dönüşsüz;
    k.iz_sayısı -= 1;
    eğer k.ağ_etkin {
        ağ_tazele(k);
    }
}

işlev ekle_hamle(l: Hamleler, a: i64, b: i64, t: i64) {
    l.hamle[l.adet] = hamle_yapısı(a, b, t);
    l.adet += 1;
}

işlev piyon_hedefi(l: Hamleler, a: i64, b: i64, t: i64) {
    eğer b < 8 || b >= 56 {
        yinele(i := 4; i <= 7; i += 1) {
            ekle_hamle(l, a, b, i);
        }
    } yoksa {
        ekle_hamle(l, a, b, t);
    }
}

işlev rok_yasal(k: Konum, i: i64): i64 {
    eğer (k.rok &(1 << i)) == 0 {
        dön 0;
    }
    r := k.sıra;
    a := k.şah[r];
    b := k.rok_kalesi[i];
    c := r * 56 + seç(i % 2 == 0, 6, 2);
    d := r * 56 + seç(i % 2 == 0, 5, 3);
    doluluk := dolu(k);
    arındırılmış := doluluk & ~(bit(a) | bit(b));
    yinele(s := enaz(a, c); s <= ençok(a, c); s += 1) {
        eğer (arındırılmış & bit(s)) != u64(0) {
            dön 0;
        }
    }
    yinele(s := enaz(b, d); s <= ençok(b, d); s += 1) {
        eğer (arındırılmış & bit(s)) != u64(0) {
            dön 0;
        }
    }
    eğer saldırıda(k, a, 1 - r, doluluk) {
        dön 0;
    }
    adım := seç(c > a, 1, -1);
    s := a;
    s != c iken {
        s += adım;
        eğer s != c && saldırıda(k, s, 1 - r, doluluk & ~bit(a)) {
            dön 0;
        }
    }
    dön !saldırıda(k, c, 1 - r, arındırılmış | bit(d));
}

işlev tek_hamle_yasal(k: Konum, h: i64, tehdit: i64): i64 {
    eğer h <= 0 || h >= 32768 {
        dön 0;
    }
    a := kaynak(h);
    b := hedef(h);
    ht := hamle_türü(h);
    r := k.sıra;
    t := i64(k.tahta[a]) - r * 6;
    eğer a == b || t < 1 || t > 6 {
        dön 0;
    }
    eğer ht == ROK {
        eğer t != 6 || k.tahta[b] != u8(r * 6 + 4) {
            dön 0;
        }
        yinele(i := r * 2; i < r * 2 + 2; i += 1) {
            eğer k.rok_kalesi[i] == b {
                dön rok_yasal(k, i);
            }
        }
        dön 0;
    }
    eğer (k.renkler[r] & bit(b)) != u64(0) || k.tahta[b] == u8((1 - r) * 6 + 6) {
        dön 0;
    }
    d := dolu(k);
    alınan := b;
    eğer t == 1 {
        adım := seç(r == 0, 8, -8);
        son := b / 8 == seç(r == 0, 7, 0);
        eğer ht == YARIM {
            eğer a / 8 != seç(r == 0, 1, 6) || b != a + 2 * adım || k.tahta[b] != u8(0) || k.tahta[a + adım] != u8(0) {
                dön 0;
            }
        } yoksa eğer ht == GEÇERKEN {
            alınan = b - adım;
            eğer b != k.geçer || b / 8 != seç(r == 0, 5, 2) || k.tahta[b] != u8(0) || (piyon_alanı[r * 64 + a] & bit(b)) == u64(0) || k.tahta[alınan] != u8((1 - r) * 6 + 1) {
                dön 0;
            }
        } yoksa {
            eğer (son && ht < 4) || (!son && ht != 0) {
                dön 0;
            }
            eğer b == a + adım {
                eğer k.tahta[b] != u8(0) {
                    dön 0;
                }
            } yoksa eğer (piyon_alanı[r * 64 + a] & bit(b)) == u64(0) || k.tahta[b] == u8(0) {
                dön 0;
            }
        }
    } yoksa eğer ht != 0 || (saldırı(t, a, d, r) & bit(b)) == u64(0) {
        dön 0;
    }
    yeni_d := (d & ~(bit(a) | bit(alınan))) | bit(b);
    şah := seç(t == 6, b, k.şah[r]);
    eğer !tehdit && t != 6 && ht != GEÇERKEN {
        eğer ((kale_ışını[şah] | fil_ışını[şah]) & bit(a)) == u64(0) || (aynı_hat[şah * 64 + a] & bit(b)) != u64(0) {
            dön 1;
        }
        düşman := (1 - r) * 6;
        eğer (kale_ışını[şah] & bit(a)) != u64(0) {
            rq := (k.bit_tahtası[düşman + 4] | k.bit_tahtası[düşman + 5]) & ~bit(alınan);
            dön (kale_ışını[şah] & rq) == u64(0) || (kale_saldırısı(şah, yeni_d) & rq) == u64(0);
        }
        dq := (k.bit_tahtası[düşman + 3] | k.bit_tahtası[düşman + 5]) & ~bit(alınan);
        dön (fil_ışını[şah] & dq) == u64(0) || (fil_saldırısı(şah, yeni_d) & dq) == u64(0);
    }
    dön !saldırıda_hariç(k, şah, 1 - r, yeni_d, ~bit(alınan));
}

işlev piyon_hedefi_n(l: Hamleler, n: i64, a: i64, b: i64, t: i64): i64 {
    eğer b < 8 || b >= 56 {
        yinele(i := 4; i <= 7; i += 1) {
            l.hamle[n] = hamle_yapısı(a, b, i);
            n += 1;
        }
    } yoksa {
        l.hamle[n] = hamle_yapısı(a, b, t);
        n += 1;
    }
    dön n;
}

işlev taslak_hamleler(k: Konum, l: Hamleler) {
    n := 0;
    r := k.sıra;
    d := dolu(k);
    dost := k.renkler[r];
    düşman := k.renkler[1 - r] & ~k.bit_tahtası[(1 - r) * 6 + 6];
    hedef_maske := ~dost & ~k.bit_tahtası[(1 - r) * 6 + 6];
    taşlar := dost;
    taşlar != u64(0) iken {
        a := ilk_bit(i64(taşlar));
        taşlar &= taşlar - u64(1);
        t := i64(k.tahta[a]) - r * 6;
        eğer t == 1 {
            adım := seç(r == 0, 8, -8);
            b := a + adım;
            eğer b >= 0 && b < 64 && k.tahta[b] == u8(0) {
                n = piyon_hedefi_n(l, n, a, b, 0);
                eğer a / 8 == seç(r == 0, 1, 6) && k.tahta[a + 2 * adım] == u8(0) {
                    l.hamle[n] = hamle_yapısı(a, a + 2 * adım, YARIM);
                    n += 1;
                }
            }
            av := piyon_alanı[r * 64 + a] & düşman;
            av != u64(0) iken {
                b = ilk_bit(i64(av));
                av &= av - u64(1);
                n = piyon_hedefi_n(l, n, a, b, 0);
            }
            eğer k.geçer >= 0 && (piyon_alanı[r * 64 + a] & bit(k.geçer)) != u64(0) {
                l.hamle[n] = hamle_yapısı(a, k.geçer, GEÇERKEN);
                n += 1;
            }
        } yoksa {
            alan := saldırı(t, a, d, r) & hedef_maske;
            alan != u64(0) iken {
                b := ilk_bit(i64(alan));
                alan &= alan - u64(1);
                l.hamle[n] = hamle_yapısı(a, b, 0);
                n += 1;
            }
        }
    }
    yinele(i := r * 2; i < r * 2 + 2; i += 1) {
        eğer rok_yasal(k, i) {
            l.hamle[n] = hamle_yapısı(k.şah[r], k.rok_kalesi[i], ROK);
            n += 1;
        }
    }
    l.adet = n;
}

işlev taslak_alışlar_aralık(k: Konum, l: Hamleler, ilk: i64) {
    n := ilk;
    r := k.sıra;
    d := dolu(k);
    dost := k.renkler[r];
    düşman := k.renkler[1 - r] & ~k.bit_tahtası[(1 - r) * 6 + 6];
    pw := k.bit_tahtası[r * 6 + 1];
    hedef_p := düşman | seç(k.geçer >= 0, bit(k.geçer), u64(0));
    aktif_p := u64(0);
    eğer r == 0 {
        aktif_p = (pw & u64(0x00ff000000000000) &((~d) >> u64(8))) | (pw &(((hedef_p & u64(0x7f7f7f7f7f7f7f7f)) >> u64(7)) | ((hedef_p & u64(0xfefefefefefefefe)) >> u64(9))));
    } yoksa {
        aktif_p = (pw & u64(0x000000000000ff00) &((~d) << u64(8))) | (pw &(((hedef_p & u64(0x7f7f7f7f7f7f7f7f)) << u64(9)) | ((hedef_p & u64(0xfefefefefefefefe)) << u64(7))));
    }
    taşlar := (dost & ~pw) | aktif_p;
    eğer (şah_alanı[k.şah[r]] & düşman) == u64(0) {
        taşlar &= ~bit(k.şah[r]);
    }
    taşlar != u64(0) iken {
        a := ilk_bit(i64(taşlar));
        taşlar &= taşlar - u64(1);
        t := i64(k.tahta[a]) - r * 6;
        eğer t == 1 {
            adım := seç(r == 0, 8, -8);
            b := a + adım;
            eğer (b < 8 || b >= 56) && k.tahta[b] == u8(0) {
                n = piyon_hedefi_n(l, n, a, b, 0);
            }
            av := piyon_alanı[r * 64 + a] & düşman;
            av != u64(0) iken {
                b = ilk_bit(i64(av));
                av &= av - u64(1);
                n = piyon_hedefi_n(l, n, a, b, 0);
            }
            eğer k.geçer >= 0 && (piyon_alanı[r * 64 + a] & bit(k.geçer)) != u64(0) {
                l.hamle[n] = hamle_yapısı(a, k.geçer, GEÇERKEN);
                n += 1;
            }
        } yoksa {
            alan := u64(0);
            eğer t == 2 {
                alan = at_alanı[a] & düşman;
            } yoksa eğer t == 3 {
                eğer (fil_ışını[a] & düşman) != u64(0) {
                    alan = fil_saldırısı(a, d) & düşman;
                }
            } yoksa eğer t == 4 {
                eğer (kale_ışını[a] & düşman) != u64(0) {
                    alan = kale_saldırısı(a, d) & düşman;
                }
            } yoksa eğer t == 5 {
                eğer (fil_ışını[a] & düşman) != u64(0) {
                    alan = fil_saldırısı(a, d) & düşman;
                }
                eğer (kale_ışını[a] & düşman) != u64(0) {
                    alan |= kale_saldırısı(a, d) & düşman;
                }
            } yoksa {
                alan = şah_alanı[a] & düşman;
            }
            alan != u64(0) iken {
                b := ilk_bit(i64(alan));
                alan &= alan - u64(1);
                l.hamle[n] = hamle_yapısı(a, b, 0);
                n += 1;
            }
        }
    }
    l.adet = n;
}

işlev taslak_alışlar(k: Konum, l: Hamleler) {
    taslak_alışlar_aralık(k, l, 0);
}

işlev taslak_sessizler_aralık(k: Konum, l: Hamleler, ilk: i64) {
    n := ilk;
    r := k.sıra;
    d := dolu(k);
    dost := k.renkler[r];
    boş := ~d;
    pw := k.bit_tahtası[r * 6 + 1];
    aktif_p := seç(r == 0, pw & u64(0x0000ffffffffff00) &(boş >> u64(8)), pw & u64(0x00ffffffffff0000) &(boş << u64(8)));
    taşlar := (dost & ~pw) | aktif_p;
    eğer (şah_alanı[k.şah[r]] & boş) == u64(0) {
        taşlar &= ~bit(k.şah[r]);
    }
    taşlar != u64(0) iken {
        a := ilk_bit(i64(taşlar));
        taşlar &= taşlar - u64(1);
        t := i64(k.tahta[a]) - r * 6;
        eğer t == 1 {
            adım := seç(r == 0, 8, -8);
            b := a + adım;
            l.hamle[n] = hamle_yapısı(a, b, 0);
            n += 1;
            eğer a / 8 == seç(r == 0, 1, 6) && k.tahta[a + 2 * adım] == u8(0) {
                l.hamle[n] = hamle_yapısı(a, a + 2 * adım, YARIM);
                n += 1;
            }
        } yoksa {
            alan := u64(0);
            eğer t == 2 {
                alan = at_alanı[a] & boş;
            } yoksa eğer t == 3 {
                eğer (çapraz_komşu[a] & boş) != u64(0) {
                    alan = fil_saldırısı(a, d) & boş;
                }
            } yoksa eğer t == 4 {
                eğer (düz_komşu[a] & boş) != u64(0) {
                    alan = kale_saldırısı(a, d) & boş;
                }
            } yoksa eğer t == 5 {
                eğer (çapraz_komşu[a] & boş) != u64(0) {
                    alan = fil_saldırısı(a, d) & boş;
                }
                eğer (düz_komşu[a] & boş) != u64(0) {
                    alan |= kale_saldırısı(a, d) & boş;
                }
            } yoksa {
                alan = şah_alanı[a] & boş;
            }
            alan != u64(0) iken {
                b := ilk_bit(i64(alan));
                alan &= alan - u64(1);
                l.hamle[n] = hamle_yapısı(a, b, 0);
                n += 1;
            }
        }
    }
    yinele(i := r * 2; i < r * 2 + 2; i += 1) {
        eğer rok_yasal(k, i) {
            l.hamle[n] = hamle_yapısı(k.şah[r], k.rok_kalesi[i], ROK);
            n += 1;
        }
    }
    l.adet = n;
}

işlev taslak_alışlar_aralık_att(k: Konum, l: Hamleler, ilk: i64, att: adres) {
    n := ilk;
    r := k.sıra;
    d := dolu(k);
    dost := k.renkler[r];
    düşman := k.renkler[1 - r] & ~k.bit_tahtası[(1 - r) * 6 + 6];
    pw := k.bit_tahtası[r * 6 + 1];
    hedef_p := düşman | seç(k.geçer >= 0, bit(k.geçer), u64(0));
    aktif_p := u64(0);
    eğer r == 0 {
        aktif_p = (pw & u64(0x00ff000000000000) &((~d) >> u64(8))) | (pw &(((hedef_p & u64(0x7f7f7f7f7f7f7f7f)) >> u64(7)) | ((hedef_p & u64(0xfefefefefefefefe)) >> u64(9))));
    } yoksa {
        aktif_p = (pw & u64(0x000000000000ff00) &((~d) << u64(8))) | (pw &(((hedef_p & u64(0x7f7f7f7f7f7f7f7f)) << u64(9)) | ((hedef_p & u64(0xfefefefefefefefe)) << u64(7))));
    }
    taşlar := (dost & ~pw) | aktif_p;
    eğer (şah_alanı[k.şah[r]] & düşman) == u64(0) {
        taşlar &= ~bit(k.şah[r]);
    }
    taşlar != u64(0) iken {
        a := ilk_bit(i64(taşlar));
        taşlar &= taşlar - u64(1);
        eğer (pw & bit(a)) != u64(0) {
            adım := seç(r == 0, 8, -8);
            b := a + adım;
            eğer (b < 8 || b >= 56) && k.tahta[b] == u8(0) {
                n = piyon_hedefi_n(l, n, a, b, 0);
            }
            pa := u64_oku(att, a);
            av := pa & düşman;
            av != u64(0) iken {
                b = ilk_bit(i64(av));
                av &= av - u64(1);
                n = piyon_hedefi_n(l, n, a, b, 0);
            }
            eğer k.geçer >= 0 && (pa & bit(k.geçer)) != u64(0) {
                l.hamle[n] = hamle_yapısı(a, k.geçer, GEÇERKEN);
                n += 1;
            }
        } yoksa {
            alan := u64_oku(att, a) & düşman;
            alan != u64(0) iken {
                b := ilk_bit(i64(alan));
                alan &= alan - u64(1);
                l.hamle[n] = hamle_yapısı(a, b, 0);
                n += 1;
            }
        }
    }
    l.adet = n;
}

işlev taslak_sessizler_aralık_att(k: Konum, l: Hamleler, ilk: i64, att: adres) {
    n := ilk;
    r := k.sıra;
    d := dolu(k);
    dost := k.renkler[r];
    boş := ~d;
    pw := k.bit_tahtası[r * 6 + 1];
    aktif_p := seç(r == 0, pw & u64(0x0000ffffffffff00) &(boş >> u64(8)), pw & u64(0x00ffffffffff0000) &(boş << u64(8)));
    taşlar := (dost & ~pw) | aktif_p;
    eğer (şah_alanı[k.şah[r]] & boş) == u64(0) {
        taşlar &= ~bit(k.şah[r]);
    }
    taşlar != u64(0) iken {
        a := ilk_bit(i64(taşlar));
        taşlar &= taşlar - u64(1);
        eğer (pw & bit(a)) != u64(0) {
            adım := seç(r == 0, 8, -8);
            b := a + adım;
            l.hamle[n] = hamle_yapısı(a, b, 0);
            n += 1;
            eğer a / 8 == seç(r == 0, 1, 6) && k.tahta[a + 2 * adım] == u8(0) {
                l.hamle[n] = hamle_yapısı(a, a + 2 * adım, YARIM);
                n += 1;
            }
        } yoksa {
            alan := u64_oku(att, a) & boş;
            alan != u64(0) iken {
                b := ilk_bit(i64(alan));
                alan &= alan - u64(1);
                l.hamle[n] = hamle_yapısı(a, b, 0);
                n += 1;
            }
        }
    }
    yinele(i := r * 2; i < r * 2 + 2; i += 1) {
        eğer rok_yasal(k, i) {
            l.hamle[n] = hamle_yapısı(k.şah[r], k.rok_kalesi[i], ROK);
            n += 1;
        }
    }
    l.adet = n;
}

işlev şahsız_çivililer(k: Konum): u64 {
    r := k.sıra;
    şah := k.şah[r];
    d := dolu(k);
    düşman := (1 - r) * 6;
    çivililer: u64 := 0;
    ışıncılar := (kale_ışını[şah] &(k.bit_tahtası[düşman + 4] | k.bit_tahtası[düşman + 5])) | (fil_ışını[şah] &(k.bit_tahtası[düşman + 3] | k.bit_tahtası[düşman + 5]));
    ışıncılar != u64(0) iken {
        s := ilk_bit(i64(ışıncılar));
        ışıncılar &= ışıncılar - u64(1);
        arada := aradaki_kareler[şah * 64 + s] & d;
        eğer (arada &(arada - u64(1))) == u64(0) {
            çivililer |= arada & k.renkler[r];
        }
    }
    dön çivililer;
}

işlev yasallaştır_şahsız_aralık(k: Konum, l: Hamleler, ilk: i64, atla: i64, çivililer: u64, tm_var: i64, tm: u64) {
    l.tehdit = 0;
    eğer l.adet <= ilk {
        dön 0;
    }
    n := ilk;
    r := k.sıra;
    şah := k.şah[r];
    eğer çivililer == u64(0) && k.geçer < 0 && atla == 0 {
        eğer tm_var {
            eğer (şah_alanı[şah] & ~k.renkler[r] & tm) == u64(0) {
                dön 0;
            }
            yinele(i := ilk; i < l.adet; i += 1) {
                h := i64(l.hamle[i]);
                eğer kaynak(h) == şah && hamle_türü(h) != ROK && (tm & bit(hedef(h))) != u64(0) {
                    sürdür;
                }
                l.hamle[n] = h;
                n += 1;
            }
            l.adet = n;
            dön 0;
        }
        d := dolu(k);
        yinele(i := ilk; i < l.adet; i += 1) {
            h := i64(l.hamle[i]);
            uygun := 1;
            eğer kaynak(h) == şah && hamle_türü(h) != ROK {
                b := hedef(h);
                yeni_d := (d & ~bit(şah)) | bit(b);
                uygun = !saldırıda_hariç(k, b, 1 - r, yeni_d, ~bit(b));
            }
            eğer uygun {
                l.hamle[n] = h;
                n += 1;
            }
        }
        l.adet = n;
        dön 0;
    }
    d := dolu(k);
    yinele(i := ilk; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        eğer h == atla {
            sürdür;
        }
        a := kaynak(h);
        b := hedef(h);
        ht := hamle_türü(h);
        uygun := 1;
        eğer ht == ROK {
            uygun = 1;
        } yoksa eğer a == şah {
            eğer tm_var {
                uygun = (tm & bit(b)) == u64(0);
            } yoksa {
                yeni_d := (d & ~bit(a)) | bit(b);
                uygun = !saldırıda_hariç(k, b, 1 - r, yeni_d, ~bit(b));
            }
        } yoksa eğer ht == GEÇERKEN {
            alınan := b + seç(r == 0, -8, 8);
            yeni_d := (d & ~(bit(a) | bit(alınan))) | bit(b);
            uygun = !saldırıda_hariç(k, şah, 1 - r, yeni_d, ~bit(alınan));
        } yoksa eğer (çivililer & bit(a)) != u64(0) {
            uygun = (aynı_hat[şah * 64 + a] & bit(b)) != u64(0);
        }
        eğer uygun {
            l.hamle[n] = h;
            n += 1;
        }
    }
    l.adet = n;
}

işlev yasal_hamleler(k: Konum, l: Hamleler) {
    taslak_hamleler(k, l);
    yasallaştır(k, l);
}

işlev yasal_alışlar(k: Konum, l: Hamleler) {
    taslak_alışlar(k, l);
    yasallaştır(k, l);
}

işlev yasallaştır(k: Konum, l: Hamleler) {
    n := 0;
    r := k.sıra;
    şah := k.şah[r];
    d := dolu(k);
    tehdit := saldıranlar(k, şah, 1 - r, d);
    çift := (tehdit &(tehdit - u64(1))) != u64(0);
    l.tehdit = tehdit != u64(0);
    kaçış: u64 := ~u64(0);
    eğer tehdit != u64(0) {
        s := ilk_bit(i64(tehdit));
        kaçış = tehdit | aradaki_kareler[şah * 64 + s];
    }
    düşman := (1 - r) * 6;
    çivililer: u64 := 0;
    ışıncılar := (kale_ışını[şah] &(k.bit_tahtası[düşman + 4] | k.bit_tahtası[düşman + 5])) | (fil_ışını[şah] &(k.bit_tahtası[düşman + 3] | k.bit_tahtası[düşman + 5]));
    ışıncılar != u64(0) iken {
        s := ilk_bit(i64(ışıncılar));
        ışıncılar &= ışıncılar - u64(1);
        arada := aradaki_kareler[şah * 64 + s] & d;
        eğer (arada &(arada - u64(1))) == u64(0) {
            çivililer |= arada & k.renkler[r];
        }
    }
    eğer tehdit == u64(0) && çivililer == u64(0) && k.geçer < 0 {
        yinele(i := 0; i < l.adet; i += 1) {
            h := i64(l.hamle[i]);
            uygun := 1;
            eğer kaynak(h) == şah && hamle_türü(h) != ROK {
                b := hedef(h);
                yeni_d := (d & ~bit(şah)) | bit(b);
                uygun = !saldırıda_hariç(k, b, 1 - r, yeni_d, ~bit(b));
            }
            eğer uygun {
                l.hamle[n] = h;
                n += 1;
            }
        }
        l.adet = n;
        dön 0;
    }
    yinele(i := 0; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        a := kaynak(h);
        b := hedef(h);
        ht := hamle_türü(h);
        uygun := 0;
        eğer ht == ROK {
            uygun = 1;
        } yoksa eğer a == şah {
            yeni_d := (d & ~bit(a)) | bit(b);
            uygun = !saldırıda_hariç(k, b, 1 - r, yeni_d, ~bit(b));
        } yoksa eğer ht == GEÇERKEN {
            alınan := b + seç(r == 0, -8, 8);
            yeni_d := (d & ~(bit(a) | bit(alınan))) | bit(b);
            uygun = !saldırıda_hariç(k, şah, 1 - r, yeni_d, ~bit(alınan));
        } yoksa {
            uygun = !çift && (kaçış & bit(b)) != u64(0) && ((çivililer & bit(a)) == u64(0) || (aynı_hat[şah * 64 + a] & bit(b)) != u64(0));
        }
        eğer uygun {
            l.hamle[n] = h;
            n += 1;
        }
    }
    l.adet = n;
}

işlev şahsız_yasal_var(k: Konum): i64 {
    r := k.sıra;
    şah := k.şah[r];
    d := dolu(k);
    dost := k.renkler[r];
    düşman := (1 - r) * 6;
    serbest := ~(kale_ışını[şah] | fil_ışını[şah]);
    boş := ~d;
    avlar := k.renkler[1 - r] & ~k.bit_tahtası[düşman + 6];
    hedef_m := ~dost & ~k.bit_tahtası[düşman + 6];
    sp := k.bit_tahtası[r * 6 + 1] & serbest;
    sürüş := seç(r == 0, sp << u64(8), sp >> u64(8));
    eğer (sürüş & boş) != u64(0) {
        dön 1;
    }
    eğer sp != u64(0) {
        pa := seç(r == 0, ((sp << u64(7)) & u64(0x7f7f7f7f7f7f7f7f)) | ((sp << u64(9)) & u64(0xfefefefefefefefe)), ((sp >> u64(9)) & u64(0x7f7f7f7f7f7f7f7f)) | ((sp >> u64(7)) & u64(0xfefefefefefefefe)));
        eğer (pa & avlar) != u64(0) {
            dön 1;
        }
    }
    sn := k.bit_tahtası[r * 6 + 2] & serbest;
    sn != u64(0) iken {
        eğer (at_alanı[ilk_bit(i64(sn))] & hedef_m) != u64(0) {
            dön 1;
        }
        sn &= sn - u64(1);
    }
    sb := (k.bit_tahtası[r * 6 + 3] | k.bit_tahtası[r * 6 + 5]) & serbest;
    sb != u64(0) iken {
        eğer (çapraz_komşu[ilk_bit(i64(sb))] & hedef_m) != u64(0) {
            dön 1;
        }
        sb &= sb - u64(1);
    }
    sr := (k.bit_tahtası[r * 6 + 4] | k.bit_tahtası[r * 6 + 5]) & serbest;
    sr != u64(0) iken {
        eğer (düz_komşu[ilk_bit(i64(sr))] & hedef_m) != u64(0) {
            dön 1;
        }
        sr &= sr - u64(1);
    }
    çivililer: u64 := 0;
    ışıncılar := (kale_ışını[şah] &(k.bit_tahtası[düşman + 4] | k.bit_tahtası[düşman + 5])) | (fil_ışını[şah] &(k.bit_tahtası[düşman + 3] | k.bit_tahtası[düşman + 5]));
    ışıncılar != u64(0) iken {
        s := ilk_bit(i64(ışıncılar));
        ışıncılar &= ışıncılar - u64(1);
        arada := aradaki_kareler[şah * 64 + s] & d;
        eğer (arada &(arada - u64(1))) == u64(0) {
            çivililer |= arada & dost;
        }
    }
    taşlar := dost;
    taşlar != u64(0) iken {
        a := ilk_bit(i64(taşlar));
        taşlar &= taşlar - u64(1);
        t := i64(k.tahta[a]) - r * 6;
        hat := seç((çivililer & bit(a)) != u64(0), aynı_hat[şah * 64 + a], ~u64(0));
        eğer t == 1 {
            adım := seç(r == 0, 8, -8);
            b := a + adım;
            eğer b >= 0 && b < 64 && k.tahta[b] == u8(0) {
                eğer (hat & bit(b)) != u64(0) {
                    dön 1;
                }
                eğer a / 8 == seç(r == 0, 1, 6) && k.tahta[a + 2 * adım] == u8(0) && (hat & bit(a + 2 * adım)) != u64(0) {
                    dön 1;
                }
            }
            eğer (piyon_alanı[r * 64 + a] & avlar & hat) != u64(0) {
                dön 1;
            }
        } yoksa {
            alan := saldırı(t, a, d, r) & hedef_m & hat;
            eğer t != 6 {
                eğer alan != u64(0) {
                    dön 1;
                }
            } yoksa {
                alan != u64(0) iken {
                    b := ilk_bit(i64(alan));
                    alan &= alan - u64(1);
                    yeni_d := (d & ~bit(a)) | bit(b);
                    eğer !saldırıda_hariç(k, b, 1 - r, yeni_d, ~bit(b)) {
                        dön 1;
                    }
                }
            }
        }
    }
    eğer geçer_yasal(k) {
        dön 1;
    }
    yinele(i := r * 2; i < r * 2 + 2; i += 1) {
        eğer rok_yasal(k, i) {
            dön 1;
        }
    }
    dön 0;
}

işlev perft(k: Konum, derinlik: i64): i64 {
    eğer derinlik == 0 {
        dön 1;
    }
    l := yerel(Hamleler);
    yasal_hamleler(k, l);
    eğer derinlik == 1 {
        dön l.adet;
    }
    toplam := 0;
    g := yerel(İz);
    yinele(i := 0; i < l.adet; i += 1) {
        ilerle(k, i64(l.hamle[i]), g);
        toplam += perft(k, derinlik - 1);
        geri(k, g);
    }
    dön toplam;
}

işlev kare_oku(m: adres): i64 {
    a := bayt_oku(m, 0);
    b := bayt_oku(m, 1);
    eğer a < 97 || a > 104 || b < 49 || b > 56 {
        dön - 1;
    }
    dön a - 97 + (b - 49) * 8;
}

işlev hamle_metni(h: i64, k: Konum, b: adres) {
    a := kaynak(h);
    s := hedef(h);
    t := hamle_türü(h);
    eğer t == ROK && !satranç960 {
        s = (a / 8) * 8 + seç(s > a, 6, 2);
    }
    bayt_yaz(b, 0, 97 + a % 8);
    bayt_yaz(b, 1, 49 + a / 8);
    bayt_yaz(b, 2, 97 + s % 8);
    bayt_yaz(b, 3, 49 + s / 8);
    n := 4;
    eğer t >= 4 {
        bayt_yaz(b, 4, bayt_oku("nbrq", t - 4));
        n = 5;
    }
    bayt_yaz(b, n, 0);
}

işlev hamle_oku(k: Konum, m: adres): i64 {
    l := yerel(Hamleler);
    yasal_hamleler(k, l);
    b := dizi(8);
    yinele(i := 0; i < l.adet; i += 1) {
        hamle_metni(i64(l.hamle[i]), k, b);
        eğer metin_eşit(b, m) {
            dön i64(l.hamle[i]);
        }
    }
    dön 0;
}

işlev tamsayı(m: adres): i64 {
    n := metin_uzunluğu(m);
    eğer n < 1 || n > 9 {
        dön - 1;
    }
    x := 0;
    yinele(i := 0; i < n; i += 1) {
        c := bayt_oku(m, i);
        eğer c < 48 || c > 57 {
            dön - 1;
        }
        x = x * 10 + c - 48;
    }
    dön x;
}

işlev sözcüklere_böl(m: adres, s: adres, kapasite: i64): i64 {
    n := 0;
    i := 0;
    bayt_oku(m, i) != 0 iken {
        bayt_oku(m, i) == 32 || bayt_oku(m, i) == 9 iken {
            bayt_yaz(m, i, 0);
            i += 1;
        }
        eğer bayt_oku(m, i) == 0 {
            kır;
        }
        eğer n == kapasite {
            dön - 1;
        }
        adres_yaz(s, n, adres_ekle(m, i));
        n += 1;
        bayt_oku(m, i) != 0 && bayt_oku(m, i) != 32 && bayt_oku(m, i) != 9 iken {
            i += 1;
        }
    }
    dön n;
}

işlev fen_oku(k: Konum, s: adres): i64 {
    bellek_sıfırla(adres(k), boyut(Konum));
    k.geçer = -1;
    k.şah[0] = -1;
    k.şah[1] = -1;
    yinele(i := 0; i < 4; i += 1) {
        k.rok_kalesi[i] = -1;
    }
    m := adres_oku(s, 0);
    sıra := 7;
    sütun := 0;
    şahlar := yerel_dizi(i64, 2);
    şahlar[0] = 0;
    şahlar[1] = 0;
    yinele(i := 0; bayt_oku(m, i) != 0; i += 1) {
        c := bayt_oku(m, i);
        eğer c == 47 {
            eğer sütun != 8 || sıra == 0 {
                dön 0;
            }
            sıra -= 1;
            sütun = 0;
        } yoksa eğer c >= 49 && c <= 56 {
            sütun += c - 48;
            eğer sütun > 8 {
                dön 0;
            }
        } yoksa {
            t := 0;
            yinele(j := 0; j < 12; j += 1) {
                eğer c == bayt_oku("PNBRQKpnbrqk", j) {
                    t = j + 1;
                }
            }
            eğer t == 0 || sütun >= 8 || (tür(t) == 1 && (sıra == 0 || sıra == 7)) {
                dön 0;
            }
            taş_koy(k, sıra * 8 + sütun, t);
            sütun += 1;
            eğer tür(t) == 6 {
                şahlar[renk(t)] += 1;
            }
        }
    }
    eğer sıra != 0 || sütun != 8 || şahlar[0] != 1 || şahlar[1] != 1 {
        dön 0;
    }
    yinele(r := 0; r < 2; r += 1) {
        eğer bit_say(i64(k.renkler[r])) > 16 || bit_say(i64(k.bit_tahtası[r * 6 + 1])) > 8 {
            dön 0;
        }
    }
    m = adres_oku(s, 1);
    eğer metin_eşit(m, "w") {
        k.sıra = 0;
    } yoksa eğer metin_eşit(m, "b") {
        k.sıra = 1;
    } yoksa {
        dön 0;
    }
    m = adres_oku(s, 2);
    eğer !metin_eşit(m, "-") {
        yinele(i := 0; bayt_oku(m, i) != 0; i += 1) {
            c := bayt_oku(m, i);
            r := seç(c >= 97, 1, 0);
            kale := -1;
            kanat := -1;
            eğer c == 75 || c == 107 {
                kanat = 0;
                kale = r * 56 + 7;
            } yoksa eğer c == 81 || c == 113 {
                kanat = 1;
                kale = r * 56;
            } yoksa eğer satranç960 && ((c >= 65 && c <= 72) || (c >= 97 && c <= 104)) {
                kale = r * 56 + c - seç(r == 0, 65, 97);
                kanat = seç(kale > k.şah[r], 0, 1);
            } yoksa {
                dön 0;
            }
            eğer satranç960 && (c == 75 || c == 107 || c == 81 || c == 113) {
                kale = -1;
                yinele(f := 0; f < 8; f += 1) {
                    z := r * 56 + f;
                    eğer k.tahta[z] == u8(r * 6 + 4) && ((kanat == 0 && z > k.şah[r]) || (kanat == 1 && z < k.şah[r])) {
                        eğer kale < 0 || kanat == 0 {
                            kale = z;
                        }
                    }
                }
            }
            eğer kale < 0 || k.tahta[kale] != u8(r * 6 + 4) || k.şah[r] / 8 != r * 7 || (!satranç960 && k.şah[r] != r * 56 + 4) {
                dön 0;
            }
            j := r * 2 + kanat;
            eğer (k.rok &(1 << j)) != 0 {
                dön 0;
            }
            k.rok |= 1 << j;
            k.rok_kalesi[j] = kale;
        }
    }
    m = adres_oku(s, 3);
    eğer !metin_eşit(m, "-") {
        eğer metin_uzunluğu(m) != 2 {
            dön 0;
        }
        k.geçer = kare_oku(m);
        eğer k.geçer < 0 || k.geçer / 8 != seç(k.sıra == 0, 5, 2) || k.tahta[k.geçer] != u8(0) {
            dön 0;
        }
        geride := k.geçer + seç(k.sıra == 0, -8, 8);
        önce := k.geçer + seç(k.sıra == 0, 8, -8);
        eğer k.tahta[geride] != u8((1 - k.sıra) * 6 + 1) || k.tahta[önce] != u8(0) {
            dön 0;
        }
    }
    k.elli = tamsayı(adres_oku(s, 4));
    k.tam = tamsayı(adres_oku(s, 5));
    eğer k.elli < 0 || k.tam < 1 || saldırıda(k, k.şah[1 - k.sıra], k.sıra, dolu(k)) {
        dön 0;
    }
    k.anahtar = konum_anahtarı(k);
    k.geçmiş[0] = k.anahtar;
    k.iz_sayısı = 1;
    k.yol = k.anahtar;
    eğer ağ != 0 {
        ağ_tazele(k);
    }
    dön 1;
}

işlev başlangıç(k: Konum) {
    m := dizi(128);
    bellek_kopyala(m, "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", 57);
    s := dizi(48);
    sözcüklere_böl(m, s, 6);
    fen_oku(k, s);
}
genel deneme_ağı: i64 = 0;
genel deneme_izni: i64 = 0;

işlev ağ_parmakizi(p: adres, n: i64): u64 {
    h: u64 := u64(0xcbf29ce484222325);
    yinele(i := 0; i < n; i += 1) {
        h = (h ^ u64(bayt_oku(p, i))) * u64(0x100000001b3);
    }
    dön h;
}
sabit GÖMÜLÜ_AĞ = 1;
sabit GÖMÜLÜ_BAYT = 175738984;
sabit DURUM_BOYU = 12288;
tablo gömülü_ağ: u8[GÖMÜLÜ_AĞ * GÖMÜLÜ_BAYT + 64];

işlev ağ_yükle(yol: adres): i64 {
    utf := dizi(131080);
    f := dosya_aç_utf8(yol, "rb", utf, 131080);
    eğer f == 0 {
        hata("ag dosyasi acilamadi");
        dön 0;
    }
    ertele {
        dosya_kapat(f);
    }
    başlık := dizi(64);
    eğer dosya_oku(başlık, 64, f) != 64 {
        hata("ag basligi eksik");
        dön 0;
    }
    eğer bellek_karşılaştır(başlık, "TYKTNNS8", 8) == 0 {
        dön s8_dosyadan(f, başlık);
    }
    hata("ag bicimi taninmiyor (TYKTNNS8 bekleniyor)");
    dön 0;
}

işlev gömülüyü_yükle(): i64 {
    eğer GÖMÜLÜ_AĞ == 0 {
        dön 0;
    }
    başlık := adres(gömülü_ağ);
    eğer bellek_karşılaştır(başlık, "TYKTNNS8", 8) == 0 {
        dön s8_bellekten(başlık, 1);
    }
    eğer bayt_oku(başlık, 0) == 0 {
        dön 0;
    }
    hata("gomulu ag bicimi taninmiyor");
    dön 0;
}
genel kn_blok_etkin: i64 = 0;

işlev kn_paketle(dst: adres, db: adres, src: adres, sb: adres, n: i64, m: i64) {
    yinele(o := 0; o < m; o += 1) {
        toplam := 0;
        yinele(i := 0; i < n; i += 1) {
            v := i64(i8_oku(src, o * n + i));
            toplam += v;
            i8_yaz(dst, ((o / 16) * (n / 4) + i / 4) * 64 + (o % 16) * 4 + i % 4, i8(v));
        }
        i32_yaz(db, o, i32(i64(i32_oku(sb, o)) + toplam * 128));
    }
}

işlev kn_bağlam(şah: i64, p: i64): i64 {
    s := şah ^ (p * 56);
    a := seç(s % 8 >= 4, 7, 0);
    s = s ^ a;
    dön (2 * (s / 8) + (s % 8) / 2) * 8 + a;
}

işlev s8_bağlam(şah: i64, p: i64): i64 {
    eğer s8_PSQ == 12288 {
        dön kn_bağlam(şah, p);
    }
    s := şah ^ (p * 56);
    a := seç(s % 8 >= 4, 7, 0);
    s = s ^ a;
    dön ((s / 8) * 4 + s % 8) * 8 + a;
}

işlev kn_kimlik(t: i64, s: i64, p: i64, c: i64): i64 {
    dön (c / 8) * 768 + ((renk(t) ^ p) * 6 + tür(t) - 1) * 64 + (s ^ (p * 56) ^ (c & 7));
}

işlev kn_baş(dst: adres, src: adres, w: adres, b: adres, giriş: i64, çıkış: i64) {
    z := yerel_dizi(i32, 128);
    yinele(j := 0; j < çıkış; j += 1) {
        z[j] = i32(i64(nokta_u8_i8_i32(src, adres_ekle(w, j * giriş), giriş)) + i64(i32_oku(b, j)));
    }
    kırp_çift_i32_u8(dst, adres(z), çıkış, 6);
}

işlev kn_blok(dst: adres, src: adres, w: adres, b: adres, n: i64, m: i64) {
    z := yerel_dizi(i32, 128);
    yoğun_blok_u8_i8_i32(adres(z), src, w, b, n, m);
    kırp_çift_i32_u8(dst, adres(z), m, 6);
}

işlev ağ_değeri(k: Konum, d: adres): i64 {
    dön s8_değeri(k, d);
}

işlev arama_ağ_değeri(k: Konum, d: adres): i64 {
    dön enaz(24000, ençok(-24000, ağ_değeri(k, d) * 570 / 400));
}

işlev ağ_güncelle(dst: adres, src: adres, g: İz, tahta: adres) {
    s8_güncelle(dst, src, g, tahta);
}
genel s8_A: i64 = 1024;
genel s8_AB: i64 = 2048;
genel s8_H: i64 = 512;
genel s8_BK: i64 = 2240;
genel s8_PQ: i64 = 512;
genel s8_L1: i64 = 32;
genel s8_TRO: i64 = 4480;
genel s8_R: i64 = 0;
genel s8_RK: i64 = 256;
genel s8_ph: i64 = 128;
genel s8_psqt_eksi: adres = 0;
genel s8_relset: i64 = 0;
genel s8_BAYT: i64 = 0;
genel s8_REL: i64 = 0;
genel s8_BIAS: i64 = 0;
genel s8_PSQT: i64 = 0;
genel s8_W1: i64 = 0;
genel s8_B1: i64 = 0;
genel s8_direkt: i64 = 0;
genel s8_asılı: i64 = 0;
genel s8_HB: i64 = 0;
genel s8_rakip_yalnız: i64 = 0;
genel s8_rel_hızlı: i64 = 0;
genel s8_PSQ: i64 = 24576;
genel s8_AX: i64 = 1024;
genel s8_uzman: i64 = 1;
genel s8_uzman_yön: i64 = 0;
genel s8_yığın: i64 = 32;
genel s8_ft_bayt: i64 = 1;
genel s8_psqt_sade: i64 = 1;
genel s8_piyon_yapı: i64 = 0;
genel s8_HB5: i64 = 0;
genel s8_ctx: i64 = 544;
genel s8_rel_süz: i64 = 0;
genel s8_rel_bayt: i64 = 1;
genel s8_W2: i64 = 0;
genel s8_B2: i64 = 0;
genel s8_WO: i64 = 0;
genel s8_BO: i64 = 0;

işlev s8_uzman_puan(q: i64, r: i64, m: i64): i64 {
    eğer q > 0 {
        dön seç(r > 0 || m >= 2, 5, 4);
    }
    eğer r >= 2 {
        dön 3;
    }
    eğer (r == 1 && m > 0) || (r == 0 && m >= 2) {
        dön 2;
    }
    eğer r == 1 {
        dön 1;
    }
    dön 0;
}

işlev s8_uzman_bb(bb: adres, p: i64): i64 {
    eğer s8_uzman <= 1 {
        dön 0;
    }
    o := (1 - p) * 6;
    q := bit_say(i64(u64_oku(bb, o + 5)));
    r := bit_say(i64(u64_oku(bb, o + 4)));
    m := bit_say(i64(u64_oku(bb, o + 2) | u64_oku(bb, o + 3)));
    dön s8_uzman_puan(q, r, m);
}

işlev s8_uzman_tahta(tahta: adres, dolu: u64, p: i64): i64 {
    eğer s8_uzman <= 1 {
        dön 0;
    }
    opp := 1 - p;
    q := 0;
    r := 0;
    m := 0;
    bb := dolu;
    bb != u64(0) iken {
        sq := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        t := i64(bayt_oku(tahta, sq));
        eğer renk(t) != opp {
            sürdür;
        }
        k := tür(t);
        eğer k == 5 {
            q += 1;
        } yoksa eğer k == 4 {
            r += 1;
        } yoksa eğer k == 2 || k == 3 {
            m += 1;
        }
    }
    dön s8_uzman_puan(q, r, m);
}

işlev s8_bağlam_tam(şah: i64, p: i64, uzman: i64): i64 {
    s := şah ^ (p * 56);
    a := seç((s & 7) >= 4, 7, 0);
    s = s ^ a;
    kb := seç(s8_PSQ == 12288, 2 * (s >> 3) + ((s & 7) >> 1), (s >> 3) * 4 + (s & 7));
    kbs := seç(s8_PSQ == 12288, 16, 32);
    dön (uzman * kbs + kb) * 8 + a;
}

işlev s8_psqt_kimlik(t: i64, s: i64, p: i64): i64 {
    dön ((renk(t) ^ p) * 6 + tür(t) - 1) * 64 + (s ^ (p * 56));
}

işlev s8_piyon_bayrakları(wp: u64, bp: u64, occ: u64, out_w: adres, out_b: adres) {
    fa := u64(0x0101010101010101);
    fh := u64(0x8080808080808080);
    s_bp := bp >> u64(8);
    s_bp |= s_bp >> u64(8);
    s_bp |= s_bp >> u64(16);
    s_bp |= s_bp >> u64(32);
    w_pass := wp & ~(s_bp | ((s_bp & ~fa) >> u64(1)) | ((s_bp & ~fh) << u64(1)));
    w_blk := occ >> u64(8);
    wn := wp;
    wn |= wn << u64(8);
    wn |= wn << u64(16);
    wn |= wn << u64(32);
    ws := wp;
    ws |= ws >> u64(8);
    ws |= ws >> u64(16);
    ws |= ws >> u64(32);
    wf := wn | ws;
    w_adj := ((wf & ~fa) >> u64(1)) | ((wf & ~fh) << u64(1));
    w_dbl := wp >> u64(8);
    w_dbl |= w_dbl >> u64(8);
    w_dbl |= w_dbl >> u64(16);
    w_dbl |= w_dbl >> u64(32);
    wp8 := wp << u64(8);
    u64_yaz(out_w, 0, w_pass & ~w_blk);
    u64_yaz(out_w, 1, w_pass & w_blk);
    u64_yaz(out_w, 2, wp & ~w_adj);
    u64_yaz(out_w, 3, wp & w_dbl);
    u64_yaz(out_w, 4, wp &(((wp & ~fa) >> u64(1)) | ((wp & ~fh) << u64(1))));
    u64_yaz(out_w, 5, wp &(((wp8 & ~fa) >> u64(1)) | ((wp8 & ~fh) << u64(1))));
    n_wp := wp << u64(8);
    n_wp |= n_wp << u64(8);
    n_wp |= n_wp << u64(16);
    n_wp |= n_wp << u64(32);
    b_pass := bp & ~(n_wp | ((n_wp & ~fa) >> u64(1)) | ((n_wp & ~fh) << u64(1)));
    b_blk := occ << u64(8);
    bn := bp;
    bn |= bn << u64(8);
    bn |= bn << u64(16);
    bn |= bn << u64(32);
    bs := bp;
    bs |= bs >> u64(8);
    bs |= bs >> u64(16);
    bs |= bs >> u64(32);
    bf := bn | bs;
    b_adj := ((bf & ~fa) >> u64(1)) | ((bf & ~fh) << u64(1));
    b_dbl := bp << u64(8);
    b_dbl |= b_dbl << u64(8);
    b_dbl |= b_dbl << u64(16);
    b_dbl |= b_dbl << u64(32);
    bp8 := bp >> u64(8);
    u64_yaz(out_b, 0, b_pass & ~b_blk);
    u64_yaz(out_b, 1, b_pass & b_blk);
    u64_yaz(out_b, 2, bp & ~b_adj);
    u64_yaz(out_b, 3, bp & b_dbl);
    u64_yaz(out_b, 4, bp &(((bp & ~fa) >> u64(1)) | ((bp & ~fh) << u64(1))));
    u64_yaz(out_b, 5, bp &(((bp8 & ~fa) >> u64(1)) | ((bp8 & ~fh) << u64(1))));
}
genel s8_karma_ptr: u64[8192];

işlev s8_karma_paketle(tab: adres, w8: adres, w16: adres, n: i64) {
    yinele(g := 0; g < n / 4; g += 1) {
        p := adres_ekle(w8, g * 128);
        güvenli := 1;
        yinele(o := 0; o < 32; o += 1) {
            yinele(j := 0; j < 4; j += 2) {
                a := i64(i8_oku(p, o * 4 + j));
                b := i64(i8_oku(p, o * 4 + j + 1));
                artı := seç(a > 0, a, 0) + seç(b > 0, b, 0);
                eksi := seç(a < 0, a, 0) + seç(b < 0, b, 0);
                eğer artı > 128 || eksi < -128 {
                    güvenli = 0;
                }
            }
        }
        eğer güvenli {
            adres_yaz(tab, g, p);
        } yoksa {
            q := adres_ekle(w16, g * 256);
            yinele(o := 0; o < 32; o += 1) {
                yinele(j := 0; j < 4; j += 1) {
                    i16_yaz(q, (j / 2 * 32 + o) * 2 + j % 2, i16(i8_oku(p, o * 4 + j)));
                }
            }
            adres_yaz(tab, g, adres_ekle(q, 1));
        }
    }
}
genel s8_çift_etkin: i64 = 0;
genel s8_w1ç: i16[1048576];
genel s8_w2ç: i16[43008];

işlev s8_çift_paketle(dst: adres, src: adres, n: i64, m: i64) {
    yinele(i := 0; i < n; i += 1) {
        yinele(o := 0; o < m; o += 1) {
            i16_yaz(dst, ((i / 4 * 2 + i % 4 / 2) * m + o) * 2 + i % 2, i16(i8_oku(src, o * n + i)));
        }
    }
}
genel s8_w1p: i8[2129920];
genel s8_w2p: i8[131072];
genel s8_b1p: i32[1024];
genel s8_b2p: i32[672];
genel s8_w1s: i8[2129920];
genel s8_seyrek: i64 = 0;
genel s8_toplu_etkin: i64 = 0;
genel s8_indis_tablo: u16[2048];
genel s8_w1g: i8[2129920];
genel s8_grup_etkin: i64 = 0;
genel s8_hızlı_etkin: i64 = 0;
genel s8_tek_hat: i64 = 0;
genel s8_netv5_hızlı: i64 = 0;
genel s8_netv5_değer: i64 = 0;
genel s8_att_etkin: i64 = 0;
genel s8_L2: i64 = 16;
genel tr_taban: i32[768];
genel tr_sıra: u8[28672];
genel tr_çift: i64 = 0;
genel tr_hazır: i64 = 0;

işlev tr_hedef_mi(sınıf: i64, o: i64, t: i64): i64 {
    c := sınıf / 6;
    k := sınıf % 6;
    df := t % 8 - o % 8;
    dr := t / 8 - o / 8;
    eğer t == o {
        dön 0;
    }
    eğer k == 0 {
        eğer o < 8 || o >= 56 {
            dön 0;
        }
        dön mutlak(df) == 1 && dr == seç(c == 0, 1, -1);
    }
    eğer k == 1 {
        dön (mutlak(df) == 1 && mutlak(dr) == 2) || (mutlak(df) == 2 && mutlak(dr) == 1);
    }
    eğer k == 5 {
        dön mutlak(df) <= 1 && mutlak(dr) <= 1;
    }
    çapraz := mutlak(df) == mutlak(dr);
    düz := df == 0 || dr == 0;
    eğer k == 2 {
        dön çapraz;
    }
    eğer k == 3 {
        dön düz;
    }
    dön çapraz || düz;
}

işlev tr_kur() {
    eğer tr_hazır {
        dön 0;
    }
    n := 0;
    yinele(sınıf := 0; sınıf < 12; sınıf += 1) {
        yinele(o := 0; o < 64; o += 1) {
            tr_taban[sınıf * 64 + o] = i32(n);
            say := 0;
            yinele(t := 0; t < 64; t += 1) {
                eğer tr_hedef_mi(sınıf, o, t) {
                    eğer sınıf < 7 {
                        tr_sıra[(sınıf * 64 + o) * 64 + t] = u8(say);
                    }
                    say += 1;
                } yoksa eğer sınıf < 7 {
                    tr_sıra[(sınıf * 64 + o) * 64 + t] = u8(255);
                }
            }
            n += say;
        }
    }
    tr_çift = n;
    tr_hazır = 1;
}

işlev s8_rel_satır(d: adres, f: i64) {
    eğer s8_rel_bayt == 1 {
        w := adres_ekle(ağ, s8_REL + f * s8_RK);
        eğer s8_RK == s8_A || s8_ph > 0 {
            vektör_topla_i8_i16(d, d, w, s8_RK);
            dön 0;
        }
        h := s8_RK / 2;
        e := adres_ekle(d, s8_A);
        vektör_topla_i8_i16(d, d, w, h);
        vektör_topla_i8_i16(e, e, adres_ekle(w, h), h);
        dön 0;
    }
    w := adres_ekle(ağ, s8_REL + f * s8_RK * 2);
    eğer s8_RK == s8_A {
        vektör_topla_i16(d, d, w, s8_A);
        dön 0;
    }
    eğer s8_ph > 0 {
        vektör_topla_i16(d, d, w, s8_RK);
        dön 0;
    }
    h := s8_RK / 2;
    e := adres_ekle(d, s8_A);
    vektör_topla_i16(d, d, w, h);
    vektör_topla_i16(e, e, adres_ekle(w, h * 2), h);
}

işlev s8_rel_çıkar(d: adres, f: i64) {
    eğer s8_rel_bayt == 1 {
        w := adres_ekle(ağ, s8_REL + f * s8_RK);
        eğer s8_RK == s8_A || s8_ph > 0 {
            vektör_çıkar_i8_i16(d, d, w, s8_RK);
            dön 0;
        }
        h := s8_RK / 2;
        e := adres_ekle(d, s8_A);
        vektör_çıkar_i8_i16(d, d, w, h);
        vektör_çıkar_i8_i16(e, e, adres_ekle(w, h), h);
        dön 0;
    }
    w := adres_ekle(ağ, s8_REL + f * s8_RK * 2);
    eğer s8_RK == s8_A {
        vektör_çıkar_i16(d, d, w, s8_A);
        dön 0;
    }
    eğer s8_ph > 0 {
        vektör_çıkar_i16(d, d, w, s8_RK);
        dön 0;
    }
    h := s8_RK / 2;
    e := adres_ekle(d, s8_A);
    vektör_çıkar_i16(d, d, w, h);
    vektör_çıkar_i16(e, e, adres_ekle(w, h * 2), h);
}
genel tr_da: i64 = 1;

işlev tr_piyonlar(tahta: adres, r: i64): u64 {
    p := seç(r != 0, 7, 1);
    m := u64(0);
    yinele(q := 0; q < 64; q += 1) {
        eğer i64(bayt_oku(tahta, q)) == p {
            m |= bit(q);
        }
    }
    dön m;
}

işlev tr_d_saldıran(a0: adres, a1: adres, bayrak: i64, çevler: i64, tahta: adres, s: i64, att: u64, dolu: u64) {
    e0 := (bayrak & 1) != 0;
    e1 := (bayrak & 2) != 0;
    ekle := (bayrak & 4) != 0;
    ç0 := çevler & 255;
    ç1 := çevler >> 8;
    t := i64(bayt_oku(tahta, s));
    k := tür(t);
    r := renk(t);
    eğer (s8_rel_süz & 1) != 0 && k == 6 {
        dön 0;
    }
    s0 := (r * 6 + k - 1) * 64 + (s ^ ç0);
    s1 := ((r ^ 1) * 6 + k - 1) * 64 + (s ^ ç1);
    h := att & dolu;
    eğer (s8_rel_süz & 2) != 0 && k == 1 {
        h &= ~(dolu & tr_piyonlar(tahta, r));
    }
    eğer s8_rakip_yalnız {
        h &= ~tr_renk_kareleri(tahta, h, r);
    }
    eğer !s8_rel_hızlı {
        r0 := seç(s0 >= 448, s0 - 384, s0) * 64;
        r1 := seç(s1 >= 448, s1 - 384, s1) * 64;
        h != u64(0) iken {
            q := ilk_bit(i64(h));
            h &= h - u64(1);
            tt := i64(bayt_oku(tahta, q));
            rt := renk(tt);
            kt := tür(tt);
            eğer e0 {
                id := (i64(tr_taban[s0]) + i64(tr_sıra[r0 + (q ^ ç0)])) * 12 + rt * 6 + kt - 1;
                eğer ekle {
                    s8_rel_satır(a0, id);
                } yoksa {
                    s8_rel_çıkar(a0, id);
                }
            }
            eğer e1 {
                id := (i64(tr_taban[s1]) + i64(tr_sıra[r1 + (q ^ ç1)])) * 12 + (rt ^ 1) * 6 + kt - 1;
                eğer ekle {
                    s8_rel_satır(a1, id);
                } yoksa {
                    s8_rel_çıkar(a1, id);
                }
            }
        }
        dön 0;
    }
    RK := s8_RK;
    taban := adres_ekle(ağ, s8_REL);
    adım := RK * s8_rel_bayt;
    i8 := s8_rel_bayt == 1;
    t0 := i64(tr_taban[s0]) * 12;
    t1 := i64(tr_taban[s1]) * 12;
    r0 := seç(s0 >= 448, s0 - 384, s0) * 64;
    r1 := seç(s1 >= 448, s1 - 384, s1) * 64;
    h != u64(0) iken {
        q := ilk_bit(i64(h));
        h &= h - u64(1);
        tt := i64(bayt_oku(tahta, q));
        kc := seç(tt > 6, tt - 7, tt + 5);
        eğer e0 {
            w := adres_ekle(taban, (t0 + i64(tr_sıra[r0 + (q ^ ç0)]) * 12 + tt - 1) * adım);
            eğer i8 {
                eğer ekle {
                    vektör_topla_i8_i16(a0, a0, w, RK);
                } yoksa {
                    vektör_çıkar_i8_i16(a0, a0, w, RK);
                }
            } yoksa {
                eğer ekle {
                    vektör_topla_i16(a0, a0, w, RK);
                } yoksa {
                    vektör_çıkar_i16(a0, a0, w, RK);
                }
            }
        }
        eğer e1 {
            w := adres_ekle(taban, (t1 + i64(tr_sıra[r1 + (q ^ ç1)]) * 12 + kc) * adım);
            eğer i8 {
                eğer ekle {
                    vektör_topla_i8_i16(a1, a1, w, RK);
                } yoksa {
                    vektör_çıkar_i8_i16(a1, a1, w, RK);
                }
            } yoksa {
                eğer ekle {
                    vektör_topla_i16(a1, a1, w, RK);
                } yoksa {
                    vektör_çıkar_i16(a1, a1, w, RK);
                }
            }
        }
    }
}

işlev tr_renk_kareleri(tahta: adres, h: u64, r: i64): u64 {
    m := u64(0);
    x := h;
    x != u64(0) iken {
        q := ilk_bit(i64(x));
        x &= x - u64(1);
        eğer renk(i64(bayt_oku(tahta, q))) == r {
            m |= bit(q);
        }
    }
    dön m;
}

işlev tr_da_saldırılar(tahta: adres, dolu: u64, A: adres) {
    bellek_sıfırla(A, 512);
    bb := dolu;
    bb != u64(0) iken {
        s := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        t := i64(bayt_oku(tahta, s));
        u64_yaz(A, s, saldırı(tür(t), s, dolu, renk(t)));
    }
}

işlev tr_da_bakış(d: adres, tahta: adres, dolu: u64, p: i64, çev: i64, A: adres) {
    bb := dolu;
    bb != u64(0) iken {
        s := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        tr_d_saldıran(d, d, seç(p == 0, 5, 6), çev | (çev << 8), tahta, s, u64_oku(A, s), dolu);
    }
}

işlev s8_satır_psqt(d: adres, pf: i64, işaret: i64) {
    e := adres_ekle(d, s8_AB);
    y := s8_yığın;
    eğer işaret == 1 {
        vektör_topla_i16_i32(e, e, adres_ekle(ağ, s8_PSQT + pf * y * 2), y);
    } yoksa {
        vektör_topla_i32(e, e, adres_ekle(s8_psqt_eksi, pf * y * 4), y);
    }
}

işlev s8_satır_tam(d: adres, f: i64, pf: i64, işaret: i64) {
    eğer s8_ft_bayt == 1 {
        w := adres_ekle(ağ, f * s8_A);
        eğer işaret == 1 {
            vektör_topla_i8_i16(d, d, w, s8_A);
        } yoksa {
            vektör_çıkar_i8_i16(d, d, w, s8_A);
        }
    } yoksa {
        w := adres_ekle(ağ, f * s8_AB);
        eğer işaret == 1 {
            vektör_topla_i16(d, d, w, s8_A);
        } yoksa {
            vektör_çıkar_i16(d, d, w, s8_A);
        }
    }
    s8_satır_psqt(d, seç(s8_psqt_sade != 0, pf, f), işaret);
}

işlev s8_satır(d: adres, f: i64, işaret: i64) {
    s8_satır_tam(d, f, f, işaret);
}

işlev s8_bakış_kur(d: adres, tahta: adres, dolu: u64, p: i64, c: i64, A: adres) {
    bellek_sıfırla(d, s8_BK);
    bellek_kopyala(d, adres_ekle(ağ, s8_BIAS), s8_AB);
    i32_yaz(d, s8_ctx, i32(c));
    yinele(s := 0; s < 64; s += 1) {
        t := bayt_oku(tahta, s);
        eğer t != 0 {
            s8_satır_tam(d, kn_kimlik(t, s, p, c), s8_psqt_kimlik(t, s, p), 1);
        }
    }
    eğer s8_direkt && tr_da {
        tr_da_bakış(d, tahta, dolu, p, (p * 56) ^ (c & 7), A);
    }
}

işlev s8_tazele(k: Konum) {
    k.ağ_etkin = 1;
    A := adres_ekle(adres(k.öz), s8_TRO);
    eğer s8_direkt && tr_da {
        tr_da_saldırılar(adres(k.tahta), dolu(k), A);
    }
    yinele(p := 0; p < 2; p += 1) {
        c := s8_bağlam_tam(k.şah[p], p, s8_uzman_bb(adres(k.bit_tahtası), p));
        s8_bakış_kur(adres_ekle(adres(k.öz), p * s8_BK), adres(k.tahta), dolu(k), p, c, A);
    }
}

işlev s8_güncelle(dst: adres, src: adres, g: İz, tahta: adres) {
    eğer g.adet == 0 {
        bellek_kopyala(dst, src, s8_TRO + seç(s8_direkt != 0, 512, 0));
        dön 0;
    }
    eğer s8_direkt && tr_da {
        s8_güncelle_da(dst, src, g, tahta);
        dön 0;
    }
    yinele(p := 0; p < 2; p += 1) {
        a := adres_ekle(dst, p * s8_BK);
        b := adres_ekle(src, p * s8_BK);
        c := s8_bağlam_tam(i64(g.şah[p]), p, s8_uzman_tahta(tahta, g.dolu, p));
        eğer c != i64(i32_oku(b, s8_ctx)) {
            s8_bakış_kur(a, tahta, g.dolu, p, c, 0);
            sürdür;
        }
        bellek_kopyala(a, b, s8_BK);
        yinele(i := 0; i < g.adet; i += 1) {
            s := i64(g.kare[i]);
            önce := i64(g.taş[i]);
            sonra := i64(g.yeni[i]);
            eğer önce == sonra {
                sürdür;
            }
            eğer önce != 0 {
                s8_satır_tam(a, kn_kimlik(önce, s, p, c), s8_psqt_kimlik(önce, s, p), -1);
            }
            eğer sonra != 0 {
                s8_satır_tam(a, kn_kimlik(sonra, s, p, c), s8_psqt_kimlik(sonra, s, p), 1);
            }
        }
    }
}

işlev s8_güncelle_da(dst: adres, src: adres, g: İz, tahta: adres) {
    Aes := adres_ekle(src, s8_TRO);
    Ay := adres_ekle(dst, s8_TRO);
    bellek_kopyala(Ay, Aes, 512);
    eski := yerel_dizi(u8, 64);
    bellek_kopyala(adres(eski), tahta, 64);
    C := u64(0);
    yinele(i := g.adet - 1; i >= 0; i -= 1) {
        sq := i64(g.kare[i]);
        eski[sq] = g.taş[i];
        C |= bit(sq);
    }
    E := u64(0);
    yinele(i := 0; i < g.adet; i += 1) {
        sq := i64(g.kare[i]);
        eğer eski[sq] == u8(0) {
            E |= bit(sq);
        }
    }
    eski_dolu := (g.dolu ^ (g.dolu & C)) | (C ^ E);
    etkin := yerel_dizi(i64, 2);
    çev := yerel_dizi(i64, 2);
    bağ := yerel_dizi(i64, 2);
    yinele(p := 0; p < 2; p += 1) {
        a := adres_ekle(dst, p * s8_BK);
        b := adres_ekle(src, p * s8_BK);
        c := s8_bağlam_tam(i64(g.şah[p]), p, s8_uzman_tahta(tahta, g.dolu, p));
        bağ[p] = c;
        çev[p] = (p * 56) ^ (c & 7);
        eğer c != i64(i32_oku(b, s8_ctx)) {
            etkin[p] = 0;
            sürdür;
        }
        etkin[p] = 1;
        bellek_kopyala(a, b, s8_BK);
        yinele(i := 0; i < g.adet; i += 1) {
            sq := i64(g.kare[i]);
            önce := i64(g.taş[i]);
            sonra := i64(g.yeni[i]);
            eğer önce == sonra {
                sürdür;
            }
            eğer önce != 0 {
                s8_satır_tam(a, kn_kimlik(önce, sq, p, c), s8_psqt_kimlik(önce, sq, p), -1);
            }
            eğer sonra != 0 {
                s8_satır_tam(a, kn_kimlik(sonra, sq, p, c), s8_psqt_kimlik(sonra, sq, p), 1);
            }
        }
    }
    a0 := dst;
    a1 := adres_ekle(dst, s8_BK);
    e0 := etkin[0] != 0;
    e1 := etkin[1] != 0;
    Etk := C;
    bb := eski_dolu;
    bb != u64(0) iken {
        sq := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        eğer (u64_oku(Aes, sq) & C) != u64(0) {
            Etk |= bit(sq);
        }
    }
    bb = Etk;
    ilişki := (e0 || e1) && s8_direkt != 0;
    bay := seç(e0, 1, 0) | seç(e1, 2, 0);
    çv := çev[0] | (çev[1] << 8);
    bb != u64(0) iken {
        sq := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        t := i64(bayt_oku(tahta, sq));
        eskiA := u64_oku(Aes, sq);
        yeni := u64(0);
        eğer t != 0 {
            yeni = saldırı(tür(t), sq, g.dolu, renk(t));
        }
        u64_yaz(Ay, sq, yeni);
        eğer !ilişki {
            sürdür;
        }
        eğer (C & bit(sq)) != u64(0) {
            eğer eski[sq] != u8(0) {
                tr_d_saldıran(a0, a1, bay, çv, adres(eski), sq, eskiA, eski_dolu);
            }
            eğer t != 0 {
                tr_d_saldıran(a0, a1, bay | 4, çv, tahta, sq, yeni, g.dolu);
            }
        } yoksa {
            T := ((eskiA & eski_dolu) ^ (yeni & g.dolu)) | ((eskiA | yeni) & C);
            eğer T != u64(0) {
                tr_d_saldıran(a0, a1, bay, çv, adres(eski), sq, eskiA & T, eski_dolu);
                tr_d_saldıran(a0, a1, bay | 4, çv, tahta, sq, yeni & T, g.dolu);
            }
        }
    }
    yinele(p := 0; p < 2; p += 1) {
        eğer etkin[p] != 0 {
            sürdür;
        }
        a := adres_ekle(dst, p * s8_BK);
        c := bağ[p];
        bellek_sıfırla(a, s8_BK);
        bellek_kopyala(a, adres_ekle(ağ, s8_BIAS), s8_AB);
        i32_yaz(a, s8_ctx, i32(c));
        yinele(sq := 0; sq < 64; sq += 1) {
            t := i64(bayt_oku(tahta, sq));
            eğer t != 0 {
                s8_satır_tam(a, kn_kimlik(t, sq, p, c), s8_psqt_kimlik(t, sq, p), 1);
            }
        }
        eğer s8_direkt {
            tr_da_bakış(a, tahta, g.dolu, p, çev[p], Ay);
        }
    }
}

yapı S8KüçükSatır {
    ek: u64[128];
    çıkar: u64[128];
    ne: i64;
    nc: i64;
    pe: i64;
    pc: i64;
}
genel tr_ofs_adım: i64 = -1;
genel tr_ofs_ağ: adres = 0;
genel tr_satır_taban: u64[768];
genel tr_sıra_taban: u64[768];
genel tr_ofs_sıra: i64[64];
genel tr_ofs_t0: i64[16];
genel tr_ofs_t1: i64[16];
genel tr_ofs_t: i64[32];
genel tr_s_t: i64[32];
tablo s8_sınıf_maske: u8[13] = { 0, 1, 4, 16, 32, 48, 8, 2, 4, 16, 32, 48, 8 };

işlev tr_ofs_kur(adım: i64) {
    taban := adres_ekle(ağ, s8_REL);
    yinele(s0 := 0; s0 < 768; s0 += 1) {
        tr_satır_taban[s0] = adres_bitleri(adres_ekle(taban, i64(tr_taban[s0]) * 12 * adım));
        tr_sıra_taban[s0] = adres_bitleri(adres_ekle(adres(tr_sıra), seç(s0 >= 448, s0 - 384, s0) * 64));
    }
    yinele(i := 0; i < 64; i += 1) {
        tr_ofs_sıra[i] = i * 12 * adım;
    }
    yinele(tt := 0; tt < 16; tt += 1) {
        tr_ofs_t0[tt] = (tt - 1) * adım;
        tr_ofs_t1[tt] = seç(tt > 6, tt - 7, tt + 5) * adım;
        tr_ofs_t[tt] = tr_ofs_t0[tt];
        tr_ofs_t[16 + tt] = tr_ofs_t1[tt];
        tr_s_t[tt] = (tt - 1) * 64;
        tr_s_t[16 + tt] = seç(tt > 6, tt - 7, tt + 5) * 64;
    }
    tr_ofs_adım = adım;
    tr_ofs_ağ = ağ;
}

işlev tr_liste_bakış_ptr(d: adres, p: i64, çev: i64, tahta: adres, dolu: u64, A: adres): i64 {
    adım := s8_RK * s8_rel_bayt;
    eğer adım != tr_ofs_adım || ağ != tr_ofs_ağ {
        tr_ofs_kur(adım);
    }
    n := 0;
    pt := p * 16;
    bb := dolu;
    eğer s8_rel_süz == 0 && s8_rakip_yalnız == 0 && adım == 128 {
        iki_hat := !s8_tek_hat;
        bb != u64(0) iken {
            sq := ilk_bit(i64(bb));
            bb &= bb - u64(1);
            h := u64_oku(A, sq) & dolu;
            eğer h == u64(0) {
                sürdür;
            }
            t := i64(bayt_oku(tahta, sq));
            s0 := tr_s_t[pt + t] + (sq ^ çev);
            B := adres_ekle(0, i64(tr_satır_taban[s0]));
            S := adres_ekle(0, i64(tr_sıra_taban[s0]));
            h != u64(0) iken {
                q := ilk_bit(i64(h));
                h &= h - u64(1);
                öw := adres_ekle(B, tr_ofs_sıra[i64(bayt_oku(S, q ^ çev))] + tr_ofs_t[pt + i64(bayt_oku(tahta, q))]);
                öngetir(öw);
                eğer iki_hat {
                    öngetir(adres_ekle(öw, 64));
                }
                adres_yaz(d, n, öw);
                n += 1;
            }
        }
        dön n;
    }
    iki_hat := !s8_tek_hat && adım > 64;
    dört_hat := adım > 128;
    bb != u64(0) iken {
        sq := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        t := i64(bayt_oku(tahta, sq));
        k := tür(t);
        r := renk(t);
        eğer (s8_rel_süz & 1) != 0 && k == 6 {
            sürdür;
        }
        h := u64_oku(A, sq) & dolu;
        eğer (s8_rel_süz & 2) != 0 && k == 1 {
            h &= ~tr_piyonlar(tahta, r);
        }
        eğer s8_rakip_yalnız {
            h &= ~tr_renk_kareleri(tahta, h, r);
        }
        eğer h == u64(0) {
            sürdür;
        }
        s0 := (seç(p == 0, r, r ^ 1) * 6 + k - 1) * 64 + (sq ^ çev);
        B := adres_ekle(0, i64(tr_satır_taban[s0]));
        S := adres_ekle(adres(tr_sıra), seç(s0 >= 448, s0 - 384, s0) * 64);
        h != u64(0) iken {
            q := ilk_bit(i64(h));
            h &= h - u64(1);
            öw := adres_ekle(B, tr_ofs_sıra[i64(bayt_oku(S, q ^ çev))] + tr_ofs_t[pt + i64(bayt_oku(tahta, q))]);
            öngetir(öw);
            eğer iki_hat {
                öngetir(adres_ekle(öw, 64));
            }
            eğer dört_hat {
                öngetir(adres_ekle(öw, 128));
                öngetir(adres_ekle(öw, 192));
            }
            adres_yaz(d, n, öw);
            n += 1;
        }
    }
    dön n;
}

işlev s8_psq_genel_netv5(dst: adres, src: adres, g: İz, listeler: adres, u0: i64, u1: i64): i64 {
    etkin0 := 0;
    etkin1 := 0;
    ç0 := 0;
    ç1 := 0;
    psqt_t := adres_ekle(ağ, s8_PSQT);
    y := s8_yığın;
    y2 := y * 2;
    y4 := y * 4;
    bk_b := s8_BK;
    ctx := s8_ctx;
    kbs := seç(s8_PSQ == 12288, 16, 32);
    tmp16 := yerel_dizi(i16, 32);
    sıfır16 := yerel_dizi(i16, 32);
    bellek_sıfırla(adres(sıfır16), 64);
    yinele(p := 0; p < 2; p += 1) {
        a := adres_ekle(dst, p * bk_b);
        b := adres_ekle(src, p * bk_b);
        u := seç(p == 0, u0, u1);
        c := s8_bağlam_tam(i64(g.şah[p]), p, u);
        çv := (p * 56) ^ (c & 7);
        eğer p == 0 {
            ç0 = çv;
        } yoksa {
            ç1 = çv;
        }
        e := adres_ekle(a, 2048);
        bp := adres_ekle(b, 2048);
        ekay := bp;
        p56 := p * 56;
        pt := p * 16;
        same := c == i64(i32_oku(b, ctx));
        eğer same {
            eğer p == 0 {
                etkin0 = 1;
            } yoksa {
                etkin1 = 1;
            }
        }
        l := gör(S8KüçükSatır, adres_ekle(listeler, p * boyut(S8KüçükSatır)));
        ne := 0;
        nc := 0;
        bk_taban := (c >> 3) * 768;
        yinele(i := 0; i < g.adet; i += 1) {
            sq := i64(g.kare[i]);
            önce := i64(g.taş[i]);
            sonra := i64(g.yeni[i]);
            eğer önce == sonra {
                sürdür;
            }
            eğer önce != 0 {
                pf := tr_s_t[pt + önce] + (sq ^ p56);
                vektör_çıkar_i16(adres(tmp16), adres(sıfır16), adres_ekle(psqt_t, pf * y2), y);
                vektör_topla_i16_i32(e, ekay, adres(tmp16), y);
                ekay = e;
                eğer same {
                    f := bk_taban + tr_s_t[pt + önce] + (sq ^ çv);
                    w := adres_ekle(ağ, f * 1024);
                    öngetir(w);
                    öngetir(adres_ekle(w, 128));
                    eğer !s8_tek_hat {
                        öngetir(adres_ekle(w, 64));
                        öngetir(adres_ekle(w, 192));
                    }
                    adres_yaz(adres(l.çıkar), nc, w);
                    nc += 1;
                }
            }
            eğer sonra != 0 {
                pf := tr_s_t[pt + sonra] + (sq ^ p56);
                vektör_topla_i16_i32(e, ekay, adres_ekle(psqt_t, pf * y2), y);
                ekay = e;
                eğer same {
                    f := bk_taban + tr_s_t[pt + sonra] + (sq ^ çv);
                    w := adres_ekle(ağ, f * 1024);
                    öngetir(w);
                    öngetir(adres_ekle(w, 128));
                    eğer !s8_tek_hat {
                        öngetir(adres_ekle(w, 64));
                        öngetir(adres_ekle(w, 192));
                    }
                    adres_yaz(adres(l.ek), ne, w);
                    ne += 1;
                }
            }
        }
        eğer ekay != e {
            bellek_kopyala(e, bp, y4);
        }
        i32_yaz(a, ctx, i32(c));
        eğer same {
            l.pe = ne;
            l.pc = nc;
            l.ne = ne;
            l.nc = nc;
        }
    }
    dön etkin0 | (etkin1 << 1) | (ç0 << 2) | (ç1 << 8);
}

işlev s8_güncelle_netv5(dst: adres, src: adres, g: İz, önbellek: adres, tahta: adres, bb_yeni: adres) {
    rk := s8_RK;
    eğer tr_ofs_adım != rk || tr_ofs_ağ != ağ {
        tr_ofs_kur(rk);
    }
    listeler := yerel_dizi(S8KüçükSatır, 2);
    a0 := listeler[0];
    a1 := listeler[1];
    bk_b := s8_BK;
    tro := s8_TRO;
    ctx := s8_ctx;
    y := s8_yığın;
    y2 := y * 2;
    Aes := adres_ekle(src, tro);
    Ay := adres_ekle(dst, tro);
    bellek_kopyala(Ay, Aes, 512);
    eski := yerel_dizi(u8, 64);
    bellek_kopyala(adres(eski), tahta, 64);
    u0 := s8_uzman_bb(bb_yeni, 0);
    u1 := s8_uzman_bb(bb_yeni, 1);
    sıradan := g.adet == 2 && g.yeni[0] == u8(0) && g.yeni[1] == g.taş[0];
    C := u64(0);
    eski_dolu := u64(0);
    occ_diff := u64(0);
    etkin0 := 0;
    etkin1 := 0;
    ç0 := 0;
    ç1 := 0;
    c0 := 0;
    c1 := 0;
    iki_hat := !s8_tek_hat;
    dört_hat := rk > 128;
    eğer sıradan {
        ka := i64(g.kare[0]);
        kb := i64(g.kare[1]);
        tp := i64(g.taş[0]);
        eb := i64(g.taş[1]);
        eski[ka] = u8(tp);
        eski[kb] = u8(eb);
        b0 := bit(ka);
        C = b0 | bit(kb);
        eğer eb == 0 {
            eski_dolu = g.dolu ^ C;
            occ_diff = C;
        } yoksa {
            eski_dolu = g.dolu | b0;
            occ_diff = b0;
        }
        psqt_t := adres_ekle(ağ, s8_PSQT);
        tmp16 := yerel_dizi(i16, 32);
        c0 = s8_bağlam_tam(i64(g.şah[0]), 0, u0);
        ayn0 := c0 & 7;
        ç0 = ayn0;
        pfa0 := tr_s_t[tp] + ka;
        pfb0 := tr_s_t[tp] + kb;
        vektör_çıkar_i16(adres(tmp16), adres_ekle(psqt_t, pfb0 * y2), adres_ekle(psqt_t, pfa0 * y2), y);
        eğer eb != 0 {
            pfc0 := tr_s_t[eb] + kb;
            vektör_çıkar_i16(adres(tmp16), adres(tmp16), adres_ekle(psqt_t, pfc0 * y2), y);
        }
        vektör_topla_i16_i32(adres_ekle(dst, 2048), adres_ekle(src, 2048), adres(tmp16), y);
        i32_yaz(dst, ctx, i32(c0));
        eğer c0 == i64(i32_oku(src, ctx)) {
            etkin0 = 1;
            bt := (c0 >> 3) * 768 + tr_s_t[tp];
            fa := bt + (ka ^ ayn0);
            fb := bt + (kb ^ ayn0);
            wa := adres_ekle(ağ, fa * 1024);
            öngetir(wa);
            öngetir(adres_ekle(wa, 128));
            wb := adres_ekle(ağ, fb * 1024);
            öngetir(wb);
            öngetir(adres_ekle(wb, 128));
            eğer iki_hat {
                öngetir(adres_ekle(wa, 64));
                öngetir(adres_ekle(wa, 192));
                öngetir(adres_ekle(wb, 64));
                öngetir(adres_ekle(wb, 192));
            }
            adres_yaz(adres(a0.çıkar), 0, wa);
            adres_yaz(adres(a0.ek), 0, wb);
            nc := 1;
            eğer eb != 0 {
                fc := (c0 >> 3) * 768 + tr_s_t[eb] + (kb ^ ayn0);
                wc := adres_ekle(ağ, fc * 1024);
                öngetir(wc);
                öngetir(adres_ekle(wc, 128));
                eğer iki_hat {
                    öngetir(adres_ekle(wc, 64));
                    öngetir(adres_ekle(wc, 192));
                }
                adres_yaz(adres(a0.çıkar), 1, wc);
                nc = 2;
            }
            a0.pe = 1;
            a0.pc = nc;
            a0.ne = 1;
            a0.nc = nc;
        }
        c1 = s8_bağlam_tam(i64(g.şah[1]), 1, u1);
        ayn1 := c1 & 7;
        ç1 = 56 ^ ayn1;
        d1p := adres_ekle(dst, bk_b);
        s1p := adres_ekle(src, bk_b);
        pfa1 := tr_s_t[16 + tp] + (ka ^ 56);
        pfb1 := tr_s_t[16 + tp] + (kb ^ 56);
        vektör_çıkar_i16(adres(tmp16), adres_ekle(psqt_t, pfb1 * y2), adres_ekle(psqt_t, pfa1 * y2), y);
        eğer eb != 0 {
            pfc1 := tr_s_t[16 + eb] + (kb ^ 56);
            vektör_çıkar_i16(adres(tmp16), adres(tmp16), adres_ekle(psqt_t, pfc1 * y2), y);
        }
        vektör_topla_i16_i32(adres_ekle(d1p, 2048), adres_ekle(s1p, 2048), adres(tmp16), y);
        i32_yaz(d1p, ctx, i32(c1));
        eğer c1 == i64(i32_oku(s1p, ctx)) {
            etkin1 = 1;
            bt := (c1 >> 3) * 768 + tr_s_t[16 + tp];
            fa := bt + (ka ^ ç1);
            fb := bt + (kb ^ ç1);
            wa := adres_ekle(ağ, fa * 1024);
            öngetir(wa);
            öngetir(adres_ekle(wa, 128));
            wb := adres_ekle(ağ, fb * 1024);
            öngetir(wb);
            öngetir(adres_ekle(wb, 128));
            eğer iki_hat {
                öngetir(adres_ekle(wa, 64));
                öngetir(adres_ekle(wa, 192));
                öngetir(adres_ekle(wb, 64));
                öngetir(adres_ekle(wb, 192));
            }
            adres_yaz(adres(a1.çıkar), 0, wa);
            adres_yaz(adres(a1.ek), 0, wb);
            nc := 1;
            eğer eb != 0 {
                fc := (c1 >> 3) * 768 + tr_s_t[16 + eb] + (kb ^ ç1);
                wc := adres_ekle(ağ, fc * 1024);
                öngetir(wc);
                öngetir(adres_ekle(wc, 128));
                eğer iki_hat {
                    öngetir(adres_ekle(wc, 64));
                    öngetir(adres_ekle(wc, 192));
                }
                adres_yaz(adres(a1.çıkar), 1, wc);
                nc = 2;
            }
            a1.pe = 1;
            a1.pc = nc;
            a1.ne = 1;
            a1.nc = nc;
        }
    } yoksa {
        E := u64(0);
        yinele(i := g.adet - 1; i >= 0; i -= 1) {
            sq := i64(g.kare[i]);
            eski[sq] = g.taş[i];
            C |= bit(sq);
            eğer g.taş[i] == u8(0) {
                E |= bit(sq);
            }
        }
        eski_dolu = (g.dolu ^ (g.dolu & C)) | (C ^ E);
        occ_diff = eski_dolu ^ g.dolu;
        pk := s8_psq_genel_netv5(dst, src, g, adres(listeler), u0, u1);
        etkin0 = pk & 1;
        etkin1 = (pk >> 1) & 1;
        ç0 = (pk >> 2) & 63;
        ç1 = (pk >> 8) & 63;
        c0 = s8_bağlam_tam(i64(g.şah[0]), 0, u0);
        c1 = s8_bağlam_tam(i64(g.şah[1]), 1, u1);
    }
    Etk := u64(0);
    nc_m := ~C;
    wp := u64_oku(bb_yeni, 1) & nc_m;
    bp := u64_oku(bb_yeni, 7) & nc_m;
    atlar := (u64_oku(bb_yeni, 2) | u64_oku(bb_yeni, 8)) & nc_m;
    şahlar := (u64_oku(bb_yeni, 6) | u64_oku(bb_yeni, 12)) & nc_m;
    qbb := u64_oku(bb_yeni, 5) | u64_oku(bb_yeni, 11);
    çapraz := (u64_oku(bb_yeni, 3) | u64_oku(bb_yeni, 9) | qbb) & nc_m;
    düz := (u64_oku(bb_yeni, 4) | u64_oku(bb_yeni, 10) | qbb) & nc_m;
    bb := C;
    bb != u64(0) iken {
        sq := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        Etk |= (piyon_alanı[64 + sq] & wp) | (piyon_alanı[sq] & bp) | (at_alanı[sq] & atlar) | (şah_alanı[sq] & şahlar);
        eğer (fil_ışını[sq] & çapraz) != u64(0) {
            Etk |= fil_saldırısı(sq, eski_dolu) & çapraz;
        }
        eğer (kale_ışını[sq] & düz) != u64(0) {
            Etk |= kale_saldırısı(sq, eski_dolu) & düz;
        }
    }
    ek0_p := adres(a0.ek);
    çk0_p := adres(a0.çıkar);
    ne0 := a0.ne;
    nc0 := a0.nc;
    ek1_p := adres(a1.ek);
    çk1_p := adres(a1.çıkar);
    ne1 := a1.ne;
    nc1 := a1.nc;
    ilişki := etkin0 || etkin1;
    bb = C;
    bb != u64(0) iken {
        sq := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        t := i64(bayt_oku(tahta, sq));
        yeni := u64(0);
        eğer t != 0 {
            yeni = saldırı(tür(t), sq, g.dolu, renk(t));
        }
        u64_yaz(Ay, sq, yeni);
        eğer !ilişki {
            sürdür;
        }
        ot := i64(eski[sq]);
        h := u64_oku(Aes, sq) & eski_dolu;
        eğer ot != 0 && h != u64(0) {
            eğer etkin0 && etkin1 {
                s0 := tr_s_t[ot] + (sq ^ ç0);
                B0 := adres_ekle(0, i64(tr_satır_taban[s0]));
                S0 := adres_ekle(0, i64(tr_sıra_taban[s0]));
                s1 := tr_s_t[16 + ot] + (sq ^ ç1);
                B1 := adres_ekle(0, i64(tr_satır_taban[s1]));
                S1 := adres_ekle(0, i64(tr_sıra_taban[s1]));
                x := h;
                x != u64(0) iken {
                    q := ilk_bit(i64(x));
                    x &= x - u64(1);
                    eq := i64(eski[q]);
                    öw0 := adres_ekle(B0, tr_ofs_sıra[i64(bayt_oku(S0, q ^ ç0))] + tr_ofs_t0[eq]);
                    öngetir(öw0);
                    öngetir(adres_ekle(öw0, 128));
                    adres_yaz(çk0_p, nc0, öw0);
                    nc0 += 1;
                    öw1 := adres_ekle(B1, tr_ofs_sıra[i64(bayt_oku(S1, q ^ ç1))] + tr_ofs_t1[eq]);
                    öngetir(öw1);
                    öngetir(adres_ekle(öw1, 128));
                    adres_yaz(çk1_p, nc1, öw1);
                    nc1 += 1;
                }
            } yoksa eğer etkin0 {
                s0 := tr_s_t[ot] + (sq ^ ç0);
                B0 := adres_ekle(0, i64(tr_satır_taban[s0]));
                S0 := adres_ekle(0, i64(tr_sıra_taban[s0]));
                x := h;
                x != u64(0) iken {
                    q := ilk_bit(i64(x));
                    x &= x - u64(1);
                    öw0 := adres_ekle(B0, tr_ofs_sıra[i64(bayt_oku(S0, q ^ ç0))] + tr_ofs_t0[i64(eski[q])]);
                    öngetir(öw0);
                    öngetir(adres_ekle(öw0, 128));
                    adres_yaz(çk0_p, nc0, öw0);
                    nc0 += 1;
                }
            } yoksa {
                s1 := tr_s_t[16 + ot] + (sq ^ ç1);
                B1 := adres_ekle(0, i64(tr_satır_taban[s1]));
                S1 := adres_ekle(0, i64(tr_sıra_taban[s1]));
                x := h;
                x != u64(0) iken {
                    q := ilk_bit(i64(x));
                    x &= x - u64(1);
                    öw1 := adres_ekle(B1, tr_ofs_sıra[i64(bayt_oku(S1, q ^ ç1))] + tr_ofs_t1[i64(eski[q])]);
                    öngetir(öw1);
                    öngetir(adres_ekle(öw1, 128));
                    adres_yaz(çk1_p, nc1, öw1);
                    nc1 += 1;
                }
            }
        }
        h = yeni & g.dolu;
        eğer t != 0 && h != u64(0) {
            eğer etkin0 && etkin1 {
                s0 := tr_s_t[t] + (sq ^ ç0);
                B0 := adres_ekle(0, i64(tr_satır_taban[s0]));
                S0 := adres_ekle(0, i64(tr_sıra_taban[s0]));
                s1 := tr_s_t[16 + t] + (sq ^ ç1);
                B1 := adres_ekle(0, i64(tr_satır_taban[s1]));
                S1 := adres_ekle(0, i64(tr_sıra_taban[s1]));
                x := h;
                x != u64(0) iken {
                    q := ilk_bit(i64(x));
                    x &= x - u64(1);
                    tq := i64(bayt_oku(tahta, q));
                    öw0 := adres_ekle(B0, tr_ofs_sıra[i64(bayt_oku(S0, q ^ ç0))] + tr_ofs_t0[tq]);
                    öngetir(öw0);
                    öngetir(adres_ekle(öw0, 128));
                    adres_yaz(ek0_p, ne0, öw0);
                    ne0 += 1;
                    öw1 := adres_ekle(B1, tr_ofs_sıra[i64(bayt_oku(S1, q ^ ç1))] + tr_ofs_t1[tq]);
                    öngetir(öw1);
                    öngetir(adres_ekle(öw1, 128));
                    adres_yaz(ek1_p, ne1, öw1);
                    ne1 += 1;
                }
            } yoksa eğer etkin0 {
                s0 := tr_s_t[t] + (sq ^ ç0);
                B0 := adres_ekle(0, i64(tr_satır_taban[s0]));
                S0 := adres_ekle(0, i64(tr_sıra_taban[s0]));
                x := h;
                x != u64(0) iken {
                    q := ilk_bit(i64(x));
                    x &= x - u64(1);
                    öw0 := adres_ekle(B0, tr_ofs_sıra[i64(bayt_oku(S0, q ^ ç0))] + tr_ofs_t0[i64(bayt_oku(tahta, q))]);
                    öngetir(öw0);
                    öngetir(adres_ekle(öw0, 128));
                    adres_yaz(ek0_p, ne0, öw0);
                    ne0 += 1;
                }
            } yoksa {
                s1 := tr_s_t[16 + t] + (sq ^ ç1);
                B1 := adres_ekle(0, i64(tr_satır_taban[s1]));
                S1 := adres_ekle(0, i64(tr_sıra_taban[s1]));
                x := h;
                x != u64(0) iken {
                    q := ilk_bit(i64(x));
                    x &= x - u64(1);
                    öw1 := adres_ekle(B1, tr_ofs_sıra[i64(bayt_oku(S1, q ^ ç1))] + tr_ofs_t1[i64(bayt_oku(tahta, q))]);
                    öngetir(öw1);
                    öngetir(adres_ekle(öw1, 128));
                    adres_yaz(ek1_p, ne1, öw1);
                    ne1 += 1;
                }
            }
        }
    }
    c_eski := C & eski_dolu;
    c_yeni := C & g.dolu;
    bb = Etk;
    bb != u64(0) iken {
        sq := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        t := i64(bayt_oku(tahta, sq));
        eskiA := u64_oku(Aes, sq);
        kt := tür(t);
        çık := u64(0);
        gir := u64(0);
        eğer u64(kt - 3) > u64(2) || (eskiA & occ_diff) == u64(0) {
            eğer !ilişki {
                sürdür;
            }
            çık = eskiA & c_eski;
            gir = eskiA & c_yeni;
        } yoksa {
            yeni := seç(kt == 3, fil_saldırısı(sq, g.dolu), seç(kt == 4, kale_saldırısı(sq, g.dolu), fil_saldırısı(sq, g.dolu) | kale_saldırısı(sq, g.dolu)));
            u64_yaz(Ay, sq, yeni);
            eğer !ilişki {
                sürdür;
            }
            eo := eskiA & eski_dolu;
            yo := yeni & g.dolu;
            çık = eo &(~yo | C);
            gir = yo &(~eo | C);
        }
        eğer (çık | gir) == u64(0) {
            sürdür;
        }
        eğer etkin0 && etkin1 {
            s0 := tr_s_t[t] + (sq ^ ç0);
            B0 := adres_ekle(0, i64(tr_satır_taban[s0]));
            S0 := adres_ekle(0, i64(tr_sıra_taban[s0]));
            s1 := tr_s_t[16 + t] + (sq ^ ç1);
            B1 := adres_ekle(0, i64(tr_satır_taban[s1]));
            S1 := adres_ekle(0, i64(tr_sıra_taban[s1]));
            x := çık;
            x != u64(0) iken {
                q := ilk_bit(i64(x));
                x &= x - u64(1);
                eq := i64(eski[q]);
                öw0 := adres_ekle(B0, tr_ofs_sıra[i64(bayt_oku(S0, q ^ ç0))] + tr_ofs_t0[eq]);
                öngetir(öw0);
                öngetir(adres_ekle(öw0, 128));
                adres_yaz(çk0_p, nc0, öw0);
                nc0 += 1;
                öw1 := adres_ekle(B1, tr_ofs_sıra[i64(bayt_oku(S1, q ^ ç1))] + tr_ofs_t1[eq]);
                öngetir(öw1);
                öngetir(adres_ekle(öw1, 128));
                adres_yaz(çk1_p, nc1, öw1);
                nc1 += 1;
            }
            x = gir;
            x != u64(0) iken {
                q := ilk_bit(i64(x));
                x &= x - u64(1);
                tq := i64(bayt_oku(tahta, q));
                öw0 := adres_ekle(B0, tr_ofs_sıra[i64(bayt_oku(S0, q ^ ç0))] + tr_ofs_t0[tq]);
                öngetir(öw0);
                öngetir(adres_ekle(öw0, 128));
                adres_yaz(ek0_p, ne0, öw0);
                ne0 += 1;
                öw1 := adres_ekle(B1, tr_ofs_sıra[i64(bayt_oku(S1, q ^ ç1))] + tr_ofs_t1[tq]);
                öngetir(öw1);
                öngetir(adres_ekle(öw1, 128));
                adres_yaz(ek1_p, ne1, öw1);
                ne1 += 1;
            }
        } yoksa eğer etkin0 {
            s0 := tr_s_t[t] + (sq ^ ç0);
            B0 := adres_ekle(0, i64(tr_satır_taban[s0]));
            S0 := adres_ekle(0, i64(tr_sıra_taban[s0]));
            x := çık;
            x != u64(0) iken {
                q := ilk_bit(i64(x));
                x &= x - u64(1);
                öw0 := adres_ekle(B0, tr_ofs_sıra[i64(bayt_oku(S0, q ^ ç0))] + tr_ofs_t0[i64(eski[q])]);
                öngetir(öw0);
                öngetir(adres_ekle(öw0, 128));
                adres_yaz(çk0_p, nc0, öw0);
                nc0 += 1;
            }
            x = gir;
            x != u64(0) iken {
                q := ilk_bit(i64(x));
                x &= x - u64(1);
                öw0 := adres_ekle(B0, tr_ofs_sıra[i64(bayt_oku(S0, q ^ ç0))] + tr_ofs_t0[i64(bayt_oku(tahta, q))]);
                öngetir(öw0);
                öngetir(adres_ekle(öw0, 128));
                adres_yaz(ek0_p, ne0, öw0);
                ne0 += 1;
            }
        } yoksa {
            s1 := tr_s_t[16 + t] + (sq ^ ç1);
            B1 := adres_ekle(0, i64(tr_satır_taban[s1]));
            S1 := adres_ekle(0, i64(tr_sıra_taban[s1]));
            x := çık;
            x != u64(0) iken {
                q := ilk_bit(i64(x));
                x &= x - u64(1);
                öw1 := adres_ekle(B1, tr_ofs_sıra[i64(bayt_oku(S1, q ^ ç1))] + tr_ofs_t1[i64(eski[q])]);
                öngetir(öw1);
                öngetir(adres_ekle(öw1, 128));
                adres_yaz(çk1_p, nc1, öw1);
                nc1 += 1;
            }
            x = gir;
            x != u64(0) iken {
                q := ilk_bit(i64(x));
                x &= x - u64(1);
                öw1 := adres_ekle(B1, tr_ofs_sıra[i64(bayt_oku(S1, q ^ ç1))] + tr_ofs_t1[i64(bayt_oku(tahta, q))]);
                öngetir(öw1);
                öngetir(adres_ekle(öw1, 128));
                adres_yaz(ek1_p, ne1, öw1);
                ne1 += 1;
            }
        }
    }
    eğer etkin0 {
        satır_topla_çıkar_i8_i16(dst, src, rk, ek0_p, ne0, çk0_p, nc0);
        yinele(j := 0; j < a0.pe; j += 1) {
            adres_yaz(ek0_p, j, adres_ekle(adres_oku(ek0_p, j), rk));
        }
        yinele(j := 0; j < a0.pc; j += 1) {
            adres_yaz(çk0_p, j, adres_ekle(adres_oku(çk0_p, j), rk));
        }
        satır_topla_çıkar_i8_i16(adres_ekle(dst, rk * 2), adres_ekle(src, rk * 2), 1024 - rk, ek0_p, a0.pe, çk0_p, a0.pc);
    } yoksa {
        s8_bakış_önbellek_netv5(dst, tahta, g.dolu, 0, c0, Ay, önbellek);
    }
    eğer etkin1 {
        d1 := adres_ekle(dst, bk_b);
        s1p := adres_ekle(src, bk_b);
        satır_topla_çıkar_i8_i16(d1, s1p, rk, ek1_p, ne1, çk1_p, nc1);
        yinele(j := 0; j < a1.pe; j += 1) {
            adres_yaz(ek1_p, j, adres_ekle(adres_oku(ek1_p, j), rk));
        }
        yinele(j := 0; j < a1.pc; j += 1) {
            adres_yaz(çk1_p, j, adres_ekle(adres_oku(çk1_p, j), rk));
        }
        satır_topla_çıkar_i8_i16(adres_ekle(d1, rk * 2), adres_ekle(s1p, rk * 2), 1024 - rk, ek1_p, a1.pe, çk1_p, a1.pc);
    } yoksa {
        s8_bakış_önbellek_netv5(adres_ekle(dst, bk_b), tahta, g.dolu, 1, c1, Ay, önbellek);
    }
}

yapı S8Yenileme1024 {
    tahta: u8[64];
    öz: i16[1056];
    geçerli: i64;
    dolgu: u8[56];
}

işlev s8_bakış_önbellek_netv5(d: adres, tahta: adres, dolu: u64, p: i64, c: i64, A: adres, önbellek: adres) {
    eğer önbellek == 0 {
        s8_bakış_kur(d, tahta, dolu, p, c, A);
        dön 0;
    }
    kbs := seç(s8_PSQ == 12288, 16, 32);
    yuva := p * (s8_uzman * kbs * 2) + (c >> 3) * 2 + (c & 1);
    e := gör(S8Yenileme1024, adres_ekle(önbellek, yuva * boyut(S8Yenileme1024)));
    acc := adres(e.öz);
    eğer !e.geçerli {
        bellek_sıfırla(adres(e.tahta), 64);
        bellek_kopyala(acc, adres_ekle(ağ, s8_BIAS), 2048);
        e.geçerli = 1;
    }
    psq_ek := yerel_dizi(u64, 64);
    psq_çık := yerel_dizi(u64, 64);
    pe := 0;
    pc := 0;
    bk_t := (c >> 3) * 768;
    çev := (p * 56) ^ (c & 7);
    pt := p * 16;
    yinele(w := 0; w < 8; w += 1) {
        ew := u64_oku(adres(e.tahta), w);
        nw := u64_oku(tahta, w);
        eğer ew == nw {
            sürdür;
        }
        u64_yaz(adres(e.tahta), w, nw);
        fark := ew ^ nw;
        fark != u64(0) iken {
            b := ilk_bit(i64(fark)) >> 3;
            sh := u64(b * 8);
            fark &= ~(u64(255) << sh);
            sq := w * 8 + b;
            eski := i64((ew >> sh) & u64(255));
            yeni := i64((nw >> sh) & u64(255));
            eğer eski != 0 {
                f := bk_t + tr_s_t[pt + eski] + (sq ^ çev);
                rw := adres_ekle(ağ, f * 1024);
                öngetir(rw);
                öngetir(adres_ekle(rw, 128));
                eğer !s8_tek_hat {
                    öngetir(adres_ekle(rw, 64));
                    öngetir(adres_ekle(rw, 192));
                }
                adres_yaz(adres(psq_çık), pc, rw);
                pc += 1;
            }
            eğer yeni != 0 {
                f := bk_t + tr_s_t[pt + yeni] + (sq ^ çev);
                rw := adres_ekle(ağ, f * 1024);
                öngetir(rw);
                öngetir(adres_ekle(rw, 128));
                eğer !s8_tek_hat {
                    öngetir(adres_ekle(rw, 64));
                    öngetir(adres_ekle(rw, 192));
                }
                adres_yaz(adres(psq_ek), pe, rw);
                pe += 1;
            }
        }
    }
    rel_ek := yerel_dizi(u64, 256);
    rn := tr_liste_bakış_ptr(adres(rel_ek), p, çev, tahta, dolu, A);
    eğer pe != 0 || pc != 0 {
        satır_topla_çıkar_i8_i16(acc, acc, 1024, adres(psq_ek), pe, adres(psq_çık), pc);
    }
    rk := s8_RK;
    eğer rn != 0 {
        bellek_kopyala(adres_ekle(d, rk * 2), adres_ekle(acc, rk * 2), 2048 - rk * 2);
        satır_topla_çıkar_i8_i16(d, acc, rk, adres(rel_ek), rn, adres(rel_ek), 0);
    } yoksa {
        bellek_kopyala(d, acc, 2048);
    }
}
genel s8_psqt_dar: i64 = 0;

işlev s8_durum_güncelle() {
    s8_att_etkin = ağ_türü == 2 && s8_toplu_etkin && s8_direkt && tr_da;
    s8_netv5_hızlı = s8_att_etkin && s8_A == 1024 && (s8_RK == 128 || s8_RK == 256) && s8_rel_bayt == 1 && s8_ft_bayt == 1 && s8_psqt_sade != 0 && (s8_yığın == 8 || s8_yığın == 32) && s8_rel_süz == 0 && s8_rakip_yalnız == 0 && s8_psqt_dar != 0;
    s8_netv5_değer = s8_netv5_hızlı && s8_hızlı_etkin && s8_asılı && s8_L1 == 32 && s8_L2 == 16 && s8_AX == 1024;
}

işlev ağ_güncelle_arama(dst: adres, src: adres, g: İz, a: Arayıcı, tahta: adres, bb: adres) {
    eğer s8_netv5_hızlı && bb != 0 && g.adet != 0 {
        s8_güncelle_netv5(dst, src, g, a.yenileme, tahta, bb);
        dön 0;
    }
    ağ_güncelle(dst, src, g, tahta);
}

işlev s8_sırala_i8(p: adres, h: i64) {
    t := yerel_dizi(i8, 2048);
    yinele(j := 0; j < s8_A; j += 1) {
        o := seç(j < h, j, seç(j < 2 * h, s8_H + j - h, seç(j < s8_H + h, h + j - 2 * h, j)));
        t[j] = i8_oku(p, o);
    }
    bellek_kopyala(p, adres(t), s8_A);
}

işlev s8_çift(x: adres, a: adres) {
    eğer s8_ph == 0 {
        çarp_kırp_i16_u8(x, a, adres_ekle(a, s8_A), s8_H);
        dön 0;
    }
    h := s8_ph;
    çarp_kırp_i16_u8(x, a, adres_ekle(a, h * 2), h);
    çarp_kırp_i16_u8(adres_ekle(x, h), adres_ekle(a, h * 4), adres_ekle(a, (s8_H + h) * 2), s8_H - h);
}

işlev s8_sırala(p: adres, h: i64) {
    t := yerel_dizi(i16, 2048);
    yinele(j := 0; j < s8_A; j += 1) {
        o := seç(j < h, j, seç(j < 2 * h, s8_H + j - h, seç(j < s8_H + h, h + j - 2 * h, j)));
        t[j] = i16_oku(p, o);
    }
    bellek_kopyala(p, adres(t), s8_AB);
}

işlev s8_saldırı_birleştir(att: adres, bb: u64): u64 {
    h := u64(0);
    bb != u64(0) iken {
        s := ilk_bit(i64(bb));
        bb &= bb - u64(1);
        h |= u64_oku(att, s);
    }
    dön h;
}

işlev s8_asılı_yalın(k: Konum, G: adres, att: adres) {
    wp := k.bit_tahtası[1];
    bp := k.bit_tahtası[7];
    p0 := ((wp << u64(7)) & u64(0x7f7f7f7f7f7f7f7f)) | ((wp << u64(9)) & u64(0xfefefefefefefefe));
    p1 := ((bp >> u64(9)) & u64(0x7f7f7f7f7f7f7f7f)) | ((bp >> u64(7)) & u64(0xfefefefefefefefe));
    m0 := s8_saldırı_birleştir(att, k.bit_tahtası[2] | k.bit_tahtası[3]);
    r0 := s8_saldırı_birleştir(att, k.bit_tahtası[4]);
    a0 := p0 | m0 | r0 | s8_saldırı_birleştir(att, k.bit_tahtası[5]) | şah_alanı[k.şah[0]];
    m1 := s8_saldırı_birleştir(att, k.bit_tahtası[8] | k.bit_tahtası[9]);
    r1 := s8_saldırı_birleştir(att, k.bit_tahtası[10]);
    a1 := p1 | m1 | r1 | s8_saldırı_birleştir(att, k.bit_tahtası[11]) | şah_alanı[k.şah[1]];
    u64_yaz(G, 0, ((k.bit_tahtası[2] | k.bit_tahtası[3]) & p1) | (k.bit_tahtası[4] &(p1 | m1)) | (k.bit_tahtası[5] &(p1 | m1 | r1)));
    u64_yaz(G, 1, ((k.bit_tahtası[8] | k.bit_tahtası[9]) & p0) | (k.bit_tahtası[10] &(p0 | m0)) | (k.bit_tahtası[11] &(p0 | m0 | r0)));
    u64_yaz(G, 2, (k.renkler[0] & ~k.bit_tahtası[6]) & a1 & ~a0);
    u64_yaz(G, 3, (k.renkler[1] & ~k.bit_tahtası[12]) & a0 & ~a1);
}

yapı S8İlişkiListesi {
    ek: u64[1024];
    ne: i64;
}

işlev s8_rs(d: adres, l: adres, f: i64) {
    eğer l != 0 {
        ll := gör(S8İlişkiListesi, l);
        adres_yaz(adres(ll.ek), ll.ne, adres_ekle(ağ, s8_REL + f * s8_RK * 2));
        ll.ne += 1;
        dön 0;
    }
    eğer s8_rel_hızlı && s8_rel_bayt == 1 {
        vektör_topla_i8_i16(d, d, adres_ekle(ağ, s8_REL + f * s8_RK), s8_RK);
    } yoksa eğer s8_rel_hızlı {
        vektör_topla_i16(d, d, adres_ekle(ağ, s8_REL + f * s8_RK * 2), s8_RK);
    } yoksa {
        s8_rel_satır(d, f);
    }
}

işlev s8_asılı_ekle(d: adres, tahta: adres, p: i64, çev: i64, G: adres, l: adres) {
    eğer s8_asılı {
        yinele(j := 0; j < 4; j += 1) {
            bb := u64_oku(G, j);
            bb != u64(0) iken {
                s := ilk_bit(i64(bb));
                bb &= bb - u64(1);
                t := i64(bayt_oku(tahta, s));
                s8_rs(d, l, s8_HB + (((renk(t) ^ p) * 6 + tür(t) - 1) * 64 + (s ^ çev)) * 2 + (j >> 1));
            }
        }
    }
}

işlev s8_piyon_ekle_genel(d: adres, k: Konum, p: i64, çev: i64, pw: adres, pb: adres, l: adres) {
    yinele(f := 0; f < 6; f += 1) {
        bb := u64_oku(pw, f) & u64(0x00ffffffffffff00);
        bb != u64(0) iken {
            s := ilk_bit(i64(bb));
            bb &= bb - u64(1);
            sq_p := s ^ çev;
            s8_rs(d, l, s8_HB5 + (p * 48 + (sq_p - 8)) * 6 + f);
        }
        bb = u64_oku(pb, f) & u64(0x00ffffffffffff00);
        bb != u64(0) iken {
            s := ilk_bit(i64(bb));
            bb &= bb - u64(1);
            sq_p := s ^ çev;
            s8_rs(d, l, s8_HB5 + ((1 - p) * 48 + (sq_p - 8)) * 6 + f);
        }
    }
}

işlev s8_girdi(k: Konum, d: adres, x: adres, G: adres) {
    tmp := yerel_dizi(i16, 2048);
    A := yerel_dizi(u64, 64);
    pw := yerel_dizi(u64, 6);
    pb := yerel_dizi(u64, 6);
    Ap := adres(A);
    eğer !tr_da || !s8_direkt {
        tr_da_saldırılar(adres(k.tahta), dolu(k), Ap);
    }
    eğer s8_asılı {
        s8_asılı_yalın(k, G, seç(s8_direkt && tr_da, adres_ekle(d, s8_TRO), Ap));
    }
    eğer s8_piyon_yapı {
        s8_piyon_bayrakları(k.bit_tahtası[1], k.bit_tahtası[7], dolu(k), adres(pw), adres(pb));
    }
    ek := (s8_direkt != 0 && !tr_da) || s8_asılı != 0 || s8_piyon_yapı != 0;
    yinele(v := 0; v < 2; v += 1) {
        p := k.sıra ^ v;
        a := adres_ekle(d, p * s8_BK);
        eğer ek && s8_ph > 0 && (tr_da || !s8_direkt) {
            h := s8_ph;
            çev := (p * 56) ^ (i64(i32_oku(a, s8_ctx)) & 7);
            bellek_kopyala(adres(tmp), a, h * 4);
            s8_asılı_ekle(adres(tmp), adres(k.tahta), p, çev, G, 0);
            eğer s8_piyon_yapı {
                s8_piyon_ekle_genel(adres(tmp), k, p, çev, adres(pw), adres(pb), 0);
            }
            xv := adres_ekle(x, v * s8_H);
            çarp_kırp_i16_u8(xv, adres(tmp), adres_ekle(adres(tmp), h * 2), h);
            çarp_kırp_i16_u8(adres_ekle(xv, h), adres_ekle(a, h * 4), adres_ekle(a, (s8_H + h) * 2), s8_H - h);
        } yoksa eğer ek {
            bellek_kopyala(adres(tmp), a, s8_AB);
            çev := (p * 56) ^ (i64(i32_oku(a, s8_ctx)) & 7);
            eğer s8_direkt && !tr_da {
                tr_da_bakış(adres(tmp), adres(k.tahta), dolu(k), p, çev, Ap);
            }
            eğer s8_asılı {
                s8_asılı_ekle(adres(tmp), adres(k.tahta), p, çev, G, 0);
            }
            eğer s8_piyon_yapı {
                s8_piyon_ekle_genel(adres(tmp), k, p, çev, adres(pw), adres(pb), 0);
            }
            s8_çift(adres_ekle(x, v * s8_H), adres(tmp));
        } yoksa {
            s8_çift(adres_ekle(x, v * s8_H), a);
        }
    }
}

işlev s8_son_adet(): i64 {
    dön (s8_WO - s8_B2) / (4 * s8_L2);
}

işlev s8_taş_toplam(k: Konum, o: i64): i64 {
    dön bit_say(i64(k.bit_tahtası[o + 1])) + 3 * bit_say(i64(k.bit_tahtası[o + 2] | k.bit_tahtası[o + 3])) + 5 * bit_say(i64(k.bit_tahtası[o + 4])) + 9 * bit_say(i64(k.bit_tahtası[o + 5]));
}

işlev s8_son_kova(k: Konum, b: i64): i64 {
    eğer b < 27 || s8_WO - s8_B2 != 42 * 64 {
        dön b;
    }
    fark := s8_taş_toplam(k, k.sıra * 6) - s8_taş_toplam(k, (1 - k.sıra) * 6);
    dön b + seç(fark < 0, 5, seç(fark > 0, 10, 0));
}

işlev s8_kova(k: Konum): i64 {
    pc := enaz(7, (bit_say(i64(dolu(k))) - 1) >> 2);
    eğer s8_yığın == 32 {
        o0 := k.sıra * 6;
        o1 := (1 - k.sıra) * 6;
        dön (seç(k.bit_tahtası[o0 + 5] != u64(0), 2, 0) | seç(k.bit_tahtası[o1 + 5] != u64(0), 1, 0)) * 8 + pc;
    }
    dön pc;
}

işlev s8_baş_çift32_16(x: adres, h2: adres, bk: i64, sk: i64) {
    h1 := yerel_dizi(u8, 64);
    z := yerel_dizi(i32, 32);
    indis := yerel_dizi(u16, 528);
    adet := indis4_u8(x, s8_AX, adres(indis), adres(s8_indis_tablo));
    seyrek_karma_indis_u8_i8_i32(adres(z), x, adres_ekle(adres(s8_karma_ptr), bk * s8_AX * 2), adres_ekle(ağ, s8_B1 + bk * 128), s8_AX, 32, adres(indis), adet);
    kırp_çift_i32_u8(adres(h1), adres(z), 32, 6);
    yoğun_çift_u8_i16_i32(adres(z), adres(h1), adres_ekle(adres(s8_w2ç), sk * 2048), adres_ekle(ağ, s8_B2 + sk * 64), 64, 16);
    kırp_çift_i32_u8(h2, adres(z), 16, 6);
}

işlev s8_baş(x: adres, h2: adres, bk: i64, sk: i64) {
    h1 := yerel_dizi(u8, 256);
    g2 := 2 * s8_L1;
    eğer s8_grup_etkin {
        z := yerel_dizi(i32, 128);
        indis := yerel_dizi(u16, 1032);
        adet := 0;
        adet = indis4_u8(x, s8_AX, adres(indis), adres(s8_indis_tablo));
        seyrek_blok_indis_u8_i8_i32(adres(z), x, adres_ekle(adres(s8_w1g), bk * s8_L1 * s8_AX), adres_ekle(ağ, s8_B1 + bk * s8_L1 * 4), s8_AX, s8_L1, adres(indis), adet);
        kırp_çift_i32_u8(adres(h1), adres(z), s8_L1, 6);
        eğer kn_blok_etkin {
            kn_blok(h2, adres(h1), adres_ekle(adres(s8_w2p), sk * s8_L2 * g2), adres_ekle(adres(s8_b2p), sk * s8_L2 * 4), g2, s8_L2);
        } yoksa {
            kn_baş(h2, adres(h1), adres_ekle(ağ, s8_W2 + sk * s8_L2 * g2), adres_ekle(ağ, s8_B2 + sk * s8_L2 * 4), g2, s8_L2);
        }
    } yoksa eğer s8_seyrek {
        z := yerel_dizi(i32, 128);
        seyrek_u8_i8_i32(adres(z), x, adres_ekle(adres(s8_w1s), bk * s8_L1 * s8_AX), adres_ekle(ağ, s8_B1 + bk * s8_L1 * 4), s8_AX, s8_L1);
        kırp_çift_i32_u8(adres(h1), adres(z), s8_L1, 6);
        eğer kn_blok_etkin {
            kn_blok(h2, adres(h1), adres_ekle(adres(s8_w2p), sk * s8_L2 * g2), adres_ekle(adres(s8_b2p), sk * s8_L2 * 4), g2, s8_L2);
        } yoksa {
            kn_baş(h2, adres(h1), adres_ekle(ağ, s8_W2 + sk * s8_L2 * g2), adres_ekle(ağ, s8_B2 + sk * s8_L2 * 4), g2, s8_L2);
        }
    } yoksa eğer kn_blok_etkin {
        kn_blok(adres(h1), x, adres_ekle(adres(s8_w1p), bk * s8_L1 * s8_AX), adres_ekle(adres(s8_b1p), bk * s8_L1 * 4), s8_AX, s8_L1);
        kn_blok(h2, adres(h1), adres_ekle(adres(s8_w2p), sk * s8_L2 * g2), adres_ekle(adres(s8_b2p), sk * s8_L2 * 4), g2, s8_L2);
    } yoksa {
        kn_baş(adres(h1), x, adres_ekle(ağ, s8_W1 + bk * s8_L1 * s8_AX), adres_ekle(ağ, s8_B1 + bk * s8_L1 * 4), s8_AX, s8_L1);
        kn_baş(h2, adres(h1), adres_ekle(ağ, s8_W2 + sk * s8_L2 * g2), adres_ekle(ağ, s8_B2 + sk * s8_L2 * 4), g2, s8_L2);
    }
}

işlev s8_değeri_hızlı(k: Konum, d: adres, ölçek: i64): i64 {
    x := yerel_dizi(u8, 1024);
    indis := yerel_dizi(u16, 264);
    tmp := yerel_dizi(i16, 256);
    ek_ptr0 := yerel_dizi(u64, 128);
    ek_ptr1 := yerel_dizi(u64, 128);
    G := yerel_dizi(u64, 4);
    pw := yerel_dizi(u64, 6);
    pb := yerel_dizi(u64, 6);
    z := yerel_dizi(i32, 128);
    h1 := yerel_dizi(u8, 256);
    h2 := yerel_dizi(u8, 128);
    var_asılı := 0;
    eğer s8_asılı {
        s8_asılı_yalın(k, adres(G), adres_ekle(d, s8_TRO));
        var_asılı = (G[0] | G[1] | G[2] | G[3]) != u64(0);
    }
    h := s8_ph;
    H := s8_H;
    tab := adres(s8_indis_tablo);
    p0 := k.sıra;
    p1 := 1 - p0;
    a0 := adres_ekle(d, p0 * s8_BK);
    a1 := adres_ekle(d, p1 * s8_BK);
    x0 := adres(x);
    x1 := adres_ekle(x0, H);
    ne := 0;
    adım := s8_RK * s8_rel_bayt;
    çev0 := (p0 * 56) ^ (i64(i32_oku(a0, s8_ctx)) & 7);
    çev1 := (p1 * 56) ^ (i64(i32_oku(a1, s8_ctx)) & 7);
    iki_hat := !s8_tek_hat && adım > 64;
    dört_hat := adım > 128;
    eğer s8_asılı && var_asılı {
        hb_taban := adres_ekle(ağ, s8_REL + s8_HB * adım);
        yinele(j := 0; j < 4; j += 1) {
            bb := G[j];
            j2 := j >> 1;
            bb != u64(0) iken {
                s := ilk_bit(i64(bb));
                bb &= bb - u64(1);
                t := i64(k.tahta[s]);
                rt := renk(t);
                kt := tür(t) - 1;
                w0 := adres_ekle(hb_taban, ((((rt ^ p0) * 6 + kt) * 64 + (s ^ çev0)) * 2 + j2) * adım);
                w1 := adres_ekle(hb_taban, ((((rt ^ p1) * 6 + kt) * 64 + (s ^ çev1)) * 2 + j2) * adım);
                öngetir(w0);
                öngetir(w1);
                eğer iki_hat {
                    öngetir(adres_ekle(w0, 64));
                    öngetir(adres_ekle(w1, 64));
                }
                eğer dört_hat {
                    öngetir(adres_ekle(w0, 128));
                    öngetir(adres_ekle(w1, 128));
                }
                adres_yaz(adres(ek_ptr0), ne, w0);
                adres_yaz(adres(ek_ptr1), ne, w1);
                ne += 1;
            }
        }
    }
    eğer s8_piyon_yapı {
        s8_piyon_bayrakları(k.bit_tahtası[1], k.bit_tahtası[7], dolu(k), adres(pw), adres(pb));
        hb5_taban := adres_ekle(ağ, s8_REL + s8_HB5 * adım);
        yinele(f := 0; f < 6; f += 1) {
            bb := pw[f] & u64(0x00ffffffffffff00);
            bb != u64(0) iken {
                s := ilk_bit(i64(bb));
                bb &= bb - u64(1);
                w0 := adres_ekle(hb5_taban, ((p0 * 48 + ((s ^ çev0) - 8)) * 6 + f) * adım);
                w1 := adres_ekle(hb5_taban, ((p1 * 48 + ((s ^ çev1) - 8)) * 6 + f) * adım);
                öngetir(w0);
                öngetir(w1);
                eğer iki_hat {
                    öngetir(adres_ekle(w0, 64));
                    öngetir(adres_ekle(w1, 64));
                }
                eğer dört_hat {
                    öngetir(adres_ekle(w0, 128));
                    öngetir(adres_ekle(w1, 128));
                }
                adres_yaz(adres(ek_ptr0), ne, w0);
                adres_yaz(adres(ek_ptr1), ne, w1);
                ne += 1;
            }
            bb = pb[f] & u64(0x00ffffffffffff00);
            bb != u64(0) iken {
                s := ilk_bit(i64(bb));
                bb &= bb - u64(1);
                w0 := adres_ekle(hb5_taban, ((p1 * 48 + ((s ^ çev0) - 8)) * 6 + f) * adım);
                w1 := adres_ekle(hb5_taban, ((p0 * 48 + ((s ^ çev1) - 8)) * 6 + f) * adım);
                öngetir(w0);
                öngetir(w1);
                eğer iki_hat {
                    öngetir(adres_ekle(w0, 64));
                    öngetir(adres_ekle(w1, 64));
                }
                eğer dört_hat {
                    öngetir(adres_ekle(w0, 128));
                    öngetir(adres_ekle(w1, 128));
                }
                adres_yaz(adres(ek_ptr0), ne, w0);
                adres_yaz(adres(ek_ptr1), ne, w1);
                ne += 1;
            }
        }
    }
    adet := 0;
    adet = çarp_kırp_indis4_i16_u8(adres_ekle(x0, h), adres_ekle(a0, h * 4), adres_ekle(a0, (H + h) * 2), H - h, adres(indis), tab, h >> 2);
    adet += çarp_kırp_indis4_i16_u8(adres_ekle(x1, h), adres_ekle(a1, h * 4), adres_ekle(a1, (H + h) * 2), H - h, adres_ekle(adres(indis), adet * 2), tab, (H + h) >> 2);
    eğer ne != 0 {
        adet += satır_çarp_kırp_indis4_i8_i16_u8(x0, a0, h, adres_ekle(adres(indis), adet * 2), tab, 0, adres(ek_ptr0), ne);
        adet += satır_çarp_kırp_indis4_i8_i16_u8(x1, a1, h, adres_ekle(adres(indis), adet * 2), tab, H >> 2, adres(ek_ptr1), ne);
    } yoksa {
        adet += çarp_kırp_indis4_i16_u8(x0, a0, adres_ekle(a0, h * 2), h, adres_ekle(adres(indis), adet * 2), tab, 0);
        adet += çarp_kırp_indis4_i16_u8(x1, a1, adres_ekle(a1, h * 2), h, adres_ekle(adres(indis), adet * 2), tab, H >> 2);
    }
    bk := s8_kova(k);
    sk := s8_son_kova(k, bk);
    eğer T_ÖNPAKET_AVX2 && s8_çift_etkin {
        seyrek_karma_indis_u8_i8_i32(adres(z), x0, adres_ekle(adres(s8_karma_ptr), bk * s8_AX * 2), adres_ekle(ağ, s8_B1 + bk * 128), s8_AX, 32, adres(indis), adet);
        kırp_çift_i32_u8(adres(h1), adres(z), 32, 6);
        yoğun_çift_u8_i16_i32(adres(z), adres(h1), adres_ekle(adres(s8_w2ç), sk * 2048), adres_ekle(ağ, s8_B2 + sk * 64), 64, 16);
        kırp_çift_i32_u8(adres(h2), adres(z), 16, 6);
    } yoksa {
        g2 := 2 * s8_L1;
        seyrek_blok_indis_u8_i8_i32(adres(z), x0, adres_ekle(adres(s8_w1g), bk * s8_L1 * s8_AX), adres_ekle(ağ, s8_B1 + bk * s8_L1 * 4), s8_AX, s8_L1, adres(indis), adet);
        kırp_çift_i32_u8(adres(h1), adres(z), s8_L1, 6);
        eğer kn_blok_etkin {
            yoğun_blok_u8_i8_i32(adres(z), adres(h1), adres_ekle(adres(s8_w2p), sk * s8_L2 * g2), adres_ekle(adres(s8_b2p), sk * s8_L2 * 4), g2, s8_L2);
            kırp_çift_i32_u8(adres(h2), adres(z), s8_L2, 6);
        } yoksa {
            kn_baş(adres(h2), adres(h1), adres_ekle(ağ, s8_W2 + sk * s8_L2 * g2), adres_ekle(ağ, s8_B2 + sk * s8_L2 * 4), g2, s8_L2);
        }
    }
    zv := i64(nokta_u8_i8_i32(adres(h2), adres_ekle(ağ, s8_WO + sk * 2 * s8_L2), 2 * s8_L2)) + i64(i32_oku(adres_ekle(ağ, s8_BO), sk)) + 32 * (i64(i32_oku(a0, s8_PQ + bk)) - i64(i32_oku(a1, s8_PQ + bk)));
    cp := zv * ölçek / (255 * 64);
    dön enaz(24000, ençok(-24000, cp));
}

işlev s8_değeri_ölçekli(k: Konum, d: adres, ölçek: i64): i64 {
    eğer s8_hızlı_etkin && (tr_da != 0 || s8_direkt == 0) {
        dön s8_değeri_hızlı(k, d, ölçek);
    }
    x := yerel_dizi(u8, 2080);
    h2 := yerel_dizi(u8, 128);
    G := yerel_dizi(u64, 4);
    s8_girdi(k, d, adres(x), adres(G));
    bk := s8_kova(k);
    sk := s8_son_kova(k, bk);
    eğer T_ÖNPAKET_AVX2 && s8_çift_etkin {
        s8_baş_çift32_16(adres(x), adres(h2), bk, sk);
    } yoksa {
        s8_baş(adres(x), adres(h2), bk, sk);
    }
    a := adres_ekle(d, k.sıra * s8_BK);
    b := adres_ekle(d, (1 - k.sıra) * s8_BK);
    z := i64(nokta_u8_i8_i32(adres(h2), adres_ekle(ağ, s8_WO + sk * 2 * s8_L2), 2 * s8_L2)) + i64(i32_oku(adres_ekle(ağ, s8_BO), sk)) + 32 * (i64(i32_oku(a, s8_PQ + bk)) - i64(i32_oku(b, s8_PQ + bk)));
    cp := z * ölçek / (255 * 64);
    dön enaz(24000, ençok(-24000, cp));
}

işlev s8_değeri(k: Konum, d: adres): i64 {
    dön s8_değeri_ölçekli(k, d, 400);
}

işlev s8_adresler(h: adres) {
    s8_R = i64(u32_oku(h, 10));
    bay := i64(u32_oku(h, 11));
    s8_relset = bay & 255;
    s8_rel_süz = (bay >> 10) & 3;
    s8_direkt = s8_relset & 1;
    s8_asılı = (s8_relset >> 1) & 1;
    s8_piyon_yapı = (s8_relset >> 2) & 1;
    s8_rakip_yalnız = (s8_relset >> 7) & 1;
    s8_ft_bayt = seç((bay & 4096) != 0, 1, 2);
    s8_psqt_sade = seç((bay & 8192) != 0, 1, 0);
    s8_yığın = i64(u32_oku(h, 6));
    uw := i64(u32_oku(h, 14));
    s8_uzman = seç((uw & 255) == 0, 1, uw & 255);
    s8_uzman_yön = (uw >> 8) & 255;
    s8_A = i64(u32_oku(h, 5));
    s8_AB = 2 * s8_A;
    s8_H = s8_A / 2;
    s8_BK = s8_AB + seç(s8_yığın == 32, 192, 64);
    s8_PQ = s8_H;
    s8_ctx = s8_PQ + seç(s8_yığın == 32, 32, 8);
    s8_TRO = 2 * s8_BK;
    s8_L1 = i64(u32_oku(h, 7));
    s8_RK = seç(((bay >> 16) & 255) == 0, s8_A, ((bay >> 16) & 255) * 16);
    s8_AX = s8_A;
    s8_rel_bayt = seç((bay & 512) != 0, 1, 2);
    s8_PSQ = i64(u32_oku(h, 9));
    psq_toplam := s8_uzman * s8_PSQ;
    psqt_satır := seç(s8_psqt_sade != 0, 768, psq_toplam);
    o := psq_toplam * s8_A * s8_ft_bayt;
    s8_REL = o;
    o += s8_R * s8_RK * s8_rel_bayt;
    s8_BIAS = o;
    o += s8_AB;
    s8_PSQT = o;
    o += psqt_satır * s8_yığın * 2;
    s8_L2 = i64(u32_oku(h, 8));
    s8_W1 = o;
    o += s8_yığın * s8_L1 * s8_AX;
    s8_B1 = o;
    o += s8_yığın * s8_L1 * 4;
    son_adet := seç(u32_oku(h, 2) == u32(7), 42, s8_yığın);
    s8_W2 = o;
    o += son_adet * s8_L2 * 2 * s8_L1;
    s8_B2 = o;
    o += son_adet * s8_L2 * 4;
    s8_WO = o;
    o += son_adet * 2 * s8_L2;
    s8_BO = o;
    o += son_adet * 4;
    s8_BAYT = o;
}

işlev s8_başlık_denetle(h: adres): i64 {
    sür := u32_oku(h, 2);
    yığ := u32_oku(h, 6);
    eğer (sür != u32(3) && (sür != u32(7) || yığ != u32(32))) || u32_oku(h, 3) > u32(1) || u32_oku(h, 5) != u32(1024) || (yığ != u32(8) && yığ != u32(32)) || u32_oku(h, 7) != u32(32) || u32_oku(h, 8) != u32(16) || (u32_oku(h, 9) != u32(12288) && u32_oku(h, 9) != u32(24576)) || u32_oku(h, 15) != u32(0) {
        hata("TNN-S8: yalniz NetV5 (v3) agi desteklenir");
        dön - 1;
    }
    bay := i64(u32_oku(h, 11));
    eğer (bay & 256) != 0 || ((bay >> 24) & 255) != 0 || (bay & 120) != 0 || (bay & 4096) == 0 || (bay & 8192) == 0 || (bay & 512) == 0 {
        hata("TNN-S8: desteklenmeyen eski bayraklar (yalniz NetV5 v3)");
        dön - 1;
    }
    s8_adresler(h);
    eğer s8_uzman != 1 && s8_uzman != 6 {
        hata("TNN-S9: uzman sayisi 1 veya 6 olmali");
        dön - 1;
    }
    eğer s8_uzman > 1 && s8_uzman_yön != 1 {
        hata("TNN-S9: bilinmeyen uzman yonlendirme kipi");
        dön - 1;
    }
    eğer s8_RK > s8_A {
        hata("TNN-S8: iliski genisligi govdeyi asamaz");
        dön - 1;
    }
    tr_kur();
    s8_HB = seç(s8_direkt != 0, tr_çift * 12, 0);
    s8_HB5 = s8_HB + seç(s8_asılı != 0, 1536, 0);
    eğer s8_R != s8_HB5 + seç(s8_piyon_yapı != 0, 576, 0) {
        hata("TNN-S8: iliski sayisi uyusmuyor");
        dön - 1;
    }
    eğer i64(u32_oku(h, 4)) != s8_BAYT {
        hata("TNN-S8 govde uzunlugu baslikla uyusmuyor");
        dön - 1;
    }
    deneme := i64(u32_oku(h, 3));
    eğer deneme && !deneme_izni {
        hata("egitilmemis deneme agi icin AllowTestNet=true gerekli");
        dön - 1;
    }
    dön deneme;
}
tablo s8_netv5_rel_pi: u16[128] = {
    124, 89, 79, 60, 32, 66, 87, 39, 126, 78, 54, 20, 86, 104, 8, 92,
    80, 3, 19, 5, 22, 116, 0, 59, 75, 65, 14, 69, 18, 38, 41, 99,
    62, 115, 83, 105, 108, 15, 9, 119, 16, 112, 44, 68, 107, 106, 37, 51,
    100, 123, 29, 94, 84, 61, 77, 57, 73, 125, 35, 63, 6, 13, 91, 72,
    110, 27, 45, 103, 95, 122, 33, 114, 55, 118, 11, 23, 46, 121, 111, 56,
    4, 7, 127, 98, 42, 28, 52, 117, 58, 71, 109, 17, 53, 10, 113, 97,
    85, 70, 76, 50, 67, 2, 81, 43, 101, 1, 31, 24, 120, 82, 74, 49,
    93, 12, 96, 90, 30, 36, 25, 40, 102, 34, 21, 88, 26, 48, 47, 64
};
tablo s8_netv5_psq_pi: u16[384] = {
    396, 270, 133, 256, 436, 407, 224, 268, 335, 205, 455, 286, 217, 213, 246, 300,
    141, 128, 441, 190, 254, 392, 325, 305, 169, 378, 425, 430, 427, 301, 279, 168,
    327, 292, 321, 162, 368, 337, 145, 163, 452, 462, 140, 426, 481, 414, 469, 285,
    493, 483, 252, 260, 143, 437, 401, 287, 344, 188, 383, 308, 361, 363, 236, 374,
    460, 322, 155, 142, 195, 150, 329, 313, 362, 211, 219, 216, 131, 454, 498, 148,
    202, 420, 484, 237, 226, 166, 333, 507, 189, 186, 225, 234, 174, 158, 486, 277,
    400, 421, 167, 244, 201, 402, 243, 359, 309, 358, 509, 375, 415, 132, 278, 275,
    380, 410, 222, 457, 263, 467, 366, 458, 488, 139, 265, 187, 439, 382, 266, 200,
    295, 152, 227, 447, 419, 269, 355, 177, 468, 194, 160, 334, 417, 289, 134, 311,
    319, 478, 339, 232, 376, 434, 314, 284, 220, 453, 395, 304, 332, 267, 197, 384,
    184, 156, 411, 433, 429, 397, 153, 323, 208, 326, 183, 282, 293, 135, 510, 471,
    387, 511, 296, 294, 506, 495, 497, 264, 144, 446, 316, 185, 253, 159, 164, 424,
    250, 259, 336, 179, 448, 172, 442, 255, 372, 432, 416, 409, 393, 345, 350, 242,
    231, 178, 235, 406, 388, 501, 381, 146, 147, 435, 274, 214, 503, 391, 365, 233,
    175, 394, 357, 385, 291, 475, 273, 403, 473, 338, 154, 369, 371, 249, 239, 418,
    450, 466, 317, 354, 476, 404, 204, 490, 306, 353, 491, 229, 504, 500, 399, 444,
    210, 474, 438, 262, 136, 218, 412, 138, 251, 364, 499, 456, 487, 352, 245, 180,
    192, 464, 228, 221, 215, 508, 165, 423, 271, 196, 459, 330, 485, 373, 207, 312,
    343, 151, 422, 280, 443, 276, 129, 472, 389, 318, 347, 482, 288, 465, 203, 182,
    331, 315, 307, 496, 310, 390, 492, 261, 470, 257, 258, 230, 191, 351, 290, 428,
    449, 157, 408, 398, 199, 405, 370, 206, 502, 241, 170, 299, 298, 386, 489, 181,
    283, 303, 198, 281, 320, 248, 451, 377, 341, 346, 297, 413, 349, 149, 324, 479,
    171, 173, 348, 445, 367, 161, 477, 130, 193, 494, 247, 431, 137, 505, 223, 209,
    238, 463, 302, 360, 176, 272, 328, 240, 480, 379, 461, 440, 342, 212, 356, 340
};

işlev s8_kanal_düzenle(parmakizi: u64) {
    eğer s8_ph <= 0 {
        dön 0;
    }
    say := yerel_dizi(i64, 1024);
    pi := yerel_dizi(i64, 1024);
    yinele(j := 0; j < s8_H; j += 1) {
        pi[j] = j;
    }
    eğer parmakizi == u64(0xf465b513920bc701) && s8_A == 1024 && s8_L1 == 32 && s8_L2 == 16 && s8_ph == 128 && s8_AX == 1024 {
        yinele(j := 128; j < 512; j += 1) {
            pi[j] = i64(s8_netv5_psq_pi[j - 128]);
        }
        eğer s8_RK == 256 && s8_rel_bayt == 1 {
            yinele(j := 0; j < 128; j += 1) {
                pi[j] = i64(s8_netv5_rel_pi[j]);
            }
        }
    } yoksa {
        bellek_sıfırla(adres(say), 8192);
        k := yerel(Konum);
        l := yerel(Hamleler);
        g := yerel(İz);
        x := yerel_dizi(u8, 4096);
        G := yerel_dizi(u64, 4);
        metin := yerel_dizi(u8, 128);
        sözcük := yerel_dizi(u64, 6);
        tohum: u64 := u64(0x544b4348414e4e4c);
        yinele(i := 0; i < 1024; i += 1) {
            eğer i % 64 == 0 {
                bellek_kopyala(adres(metin), "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", 57);
                sözcüklere_böl(adres(metin), adres(sözcük), 6);
                fen_oku(k, adres(sözcük));
            }
            s8_girdi(k, adres(k.öz), adres(x), adres(G));
            yinele(j := s8_ph; j < s8_H; j += 1) {
                say[j] += (x[j] != u8(0)) + (x[j + s8_H] != u8(0));
            }
            yasal_hamleler(k, l);
            eğer l.adet != 0 {
                ilerle(k, i64(l.hamle[i64(rastgele64(&tohum) % u64(l.adet))]), g);
            }
        }
        yinele(j := s8_ph + 1; j < s8_H; j += 1) {
            v := pi[j];
            i := j;
            i > s8_ph && say[pi[i - 1]] < say[v] iken {
                pi[i] = pi[i - 1];
                i -= 1;
            }
            pi[i] = v;
        }
    }
    tmp := yerel_dizi(i16, 2048);
    b8f := yerel_dizi(i8, 2048);
    psq_toplam := s8_uzman * s8_PSQ;
    yinele(f := 0; f < psq_toplam; f += 1) {
        p := adres_ekle(ağ, f * s8_A);
        bellek_kopyala(adres(b8f), p, s8_A);
        yinele(j := 0; j < s8_ph; j += 1) {
            i8_yaz(p, j, b8f[pi[j]]);
            i8_yaz(p, j + s8_ph, b8f[pi[j] + s8_ph]);
        }
        yinele(j := s8_ph; j < s8_H; j += 1) {
            i8_yaz(p, j + s8_ph, b8f[pi[j] + s8_ph]);
            i8_yaz(p, j + s8_H, b8f[pi[j] + s8_H]);
        }
    }
    p := adres_ekle(ağ, s8_BIAS);
    bellek_kopyala(adres(tmp), p, s8_AB);
    yinele(j := 0; j < s8_ph; j += 1) {
        i16_yaz(p, j, tmp[pi[j]]);
        i16_yaz(p, j + s8_ph, tmp[pi[j] + s8_ph]);
    }
    yinele(j := s8_ph; j < s8_H; j += 1) {
        i16_yaz(p, j + s8_ph, tmp[pi[j] + s8_ph]);
        i16_yaz(p, j + s8_H, tmp[pi[j] + s8_H]);
    }
    rel_kimlik := 1;
    yinele(j := 0; j < s8_ph; j += 1) {
        eğer pi[j] != j {
            rel_kimlik = 0;
        }
    }
    eğer !rel_kimlik && s8_RK == 2 * s8_ph {
        b8r := yerel_dizi(i8, 256);
        yinele(r := 0; r < s8_R; r += 1) {
            p = adres_ekle(ağ, s8_REL + r * s8_RK);
            bellek_kopyala(adres(b8r), p, s8_RK);
            yinele(j := 0; j < s8_ph; j += 1) {
                i8_yaz(p, j, b8r[pi[j]]);
                i8_yaz(p, j + s8_ph, b8r[pi[j] + s8_ph]);
            }
        }
    }
    w := yerel_dizi(i8, 4096);
    yinele(r := 0; r < s8_yığın * s8_L1; r += 1) {
        p = adres_ekle(ağ, s8_W1 + r * s8_AX);
        bellek_kopyala(adres(w), p, s8_AX);
        yinele(j := 0; j < s8_H; j += 1) {
            i8_yaz(p, j, w[pi[j]]);
            i8_yaz(p, j + s8_H, w[pi[j] + s8_H]);
        }
    }
}

yapı S8Tanım {
    R: i64;
    relset: i64;
    rel_süz: i64;
    direkt: i64;
    asılı: i64;
    rakip_yalnız: i64;
    A: i64;
    AB: i64;
    H: i64;
    BK: i64;
    PQ: i64;
    TRO: i64;
    L1: i64;
    RK: i64;
    AX: i64;
    rel_bayt: i64;
    PSQ: i64;
    REL: i64;
    BIAS: i64;
    PSQT: i64;
    L2: i64;
    W1: i64;
    B1: i64;
    W2: i64;
    B2: i64;
    WO: i64;
    BO: i64;
    BAYT: i64;
    HB: i64;
    uzman: i64;
    uzman_yön: i64;
    yığın: i64;
    ft_bayt: i64;
    psqt_sade: i64;
    piyon_yapı: i64;
    HB5: i64;
    ctx: i64;
}

işlev s8_tanım_sakla(d: S8Tanım) {
    d.R = s8_R;
    d.relset = s8_relset;
    d.rel_süz = s8_rel_süz;
    d.direkt = s8_direkt;
    d.asılı = s8_asılı;
    d.rakip_yalnız = s8_rakip_yalnız;
    d.A = s8_A;
    d.AB = s8_AB;
    d.H = s8_H;
    d.BK = s8_BK;
    d.PQ = s8_PQ;
    d.TRO = s8_TRO;
    d.L1 = s8_L1;
    d.RK = s8_RK;
    d.AX = s8_AX;
    d.rel_bayt = s8_rel_bayt;
    d.PSQ = s8_PSQ;
    d.REL = s8_REL;
    d.BIAS = s8_BIAS;
    d.PSQT = s8_PSQT;
    d.L2 = s8_L2;
    d.W1 = s8_W1;
    d.B1 = s8_B1;
    d.W2 = s8_W2;
    d.B2 = s8_B2;
    d.WO = s8_WO;
    d.BO = s8_BO;
    d.BAYT = s8_BAYT;
    d.HB = s8_HB;
    d.uzman = s8_uzman;
    d.uzman_yön = s8_uzman_yön;
    d.yığın = s8_yığın;
    d.ft_bayt = s8_ft_bayt;
    d.psqt_sade = s8_psqt_sade;
    d.piyon_yapı = s8_piyon_yapı;
    d.HB5 = s8_HB5;
    d.ctx = s8_ctx;
}

işlev s8_tanım_geri_al(d: S8Tanım) {
    s8_R = d.R;
    s8_relset = d.relset;
    s8_rel_süz = d.rel_süz;
    s8_direkt = d.direkt;
    s8_asılı = d.asılı;
    s8_rakip_yalnız = d.rakip_yalnız;
    s8_A = d.A;
    s8_AB = d.AB;
    s8_H = d.H;
    s8_BK = d.BK;
    s8_PQ = d.PQ;
    s8_TRO = d.TRO;
    s8_L1 = d.L1;
    s8_RK = d.RK;
    s8_AX = d.AX;
    s8_rel_bayt = d.rel_bayt;
    s8_PSQ = d.PSQ;
    s8_REL = d.REL;
    s8_BIAS = d.BIAS;
    s8_PSQT = d.PSQT;
    s8_L2 = d.L2;
    s8_W1 = d.W1;
    s8_B1 = d.B1;
    s8_W2 = d.W2;
    s8_B2 = d.B2;
    s8_WO = d.WO;
    s8_BO = d.BO;
    s8_BAYT = d.BAYT;
    s8_HB = d.HB;
    s8_uzman = d.uzman;
    s8_uzman_yön = d.uzman_yön;
    s8_yığın = d.yığın;
    s8_ft_bayt = d.ft_bayt;
    s8_psqt_sade = d.psqt_sade;
    s8_piyon_yapı = d.piyon_yapı;
    s8_HB5 = d.HB5;
    s8_ctx = d.ctx;
}

işlev s8_dosyadan(f: dosya, h: adres): i64 {
    önce := yerel(S8Tanım);
    s8_tanım_sakla(önce);
    başarı := 0;
    ertele {
        eğer !başarı {
            s8_tanım_geri_al(önce);
        }
    }
    deneme := s8_başlık_denetle(h);
    eğer deneme < 0 {
        dön 0;
    }
    p := büyük_ayır(s8_BAYT + 64);
    eğer p == 0 {
        hata("ag bellegi ayrilamadi");
        dön 0;
    }
    son := yerel_dizi(u8, 1);
    eğer dosya_oku(p, s8_BAYT, f) != s8_BAYT || dosya_oku(adres(son), 1, f) != 0 || dosya_hata(f) != 0 {
        hizalı_bırak(p);
        hata("TNN-S8 uzunluk gecersiz");
        dön 0;
    }
    başarı = s8_kur(h, p, deneme, 0);
    dön başarı;
}

işlev s8_bellekten(h: adres, sessiz: i64): i64 {
    önce := yerel(S8Tanım);
    s8_tanım_sakla(önce);
    başarı := 0;
    ertele {
        eğer !başarı {
            s8_tanım_geri_al(önce);
        }
    }
    deneme := s8_başlık_denetle(h);
    eğer deneme < 0 {
        dön 0;
    }
    eğer s8_BAYT > GÖMÜLÜ_BAYT {
        hata("TNN-S8 gomulu tablodan buyuk");
        dön 0;
    }
    p := büyük_ayır(s8_BAYT + 64);
    eğer p == 0 {
        hata("ag bellegi ayrilamadi");
        dön 0;
    }
    bellek_kopyala(p, adres_ekle(h, 64), s8_BAYT);
    başarı = s8_kur(h, p, deneme, sessiz);
    dön başarı;
}

işlev s8_kur(h: adres, p: adres, deneme: i64, sessiz: i64): i64 {
    eğer ağ_parmakizi(p, s8_BAYT) != u64_oku(h, 6) {
        hizalı_bırak(p);
        hata("TNN-S8 ozet gecersiz");
        dön 0;
    }
    psq_toplam := s8_uzman * s8_PSQ;
    psqt_satır := seç(s8_psqt_sade != 0, 768, psq_toplam);
    psqt_eksi := hizalı_ayır(psqt_satır * s8_yığın * 4, 64);
    eğer psqt_eksi == 0 {
        hizalı_bırak(p);
        hata("ag PSQT bellegi ayrilamadi");
        dön 0;
    }
    psqt_dar := 1;
    yinele(i := 0; i < psqt_satır * s8_yığın; i += 1) {
        pv := i64(i16_oku(adres_ekle(p, s8_PSQT), i));
        eğer pv < -10922 || pv > 10922 {
            psqt_dar = 0;
        }
        i32_yaz(psqt_eksi, i, i32(-pv));
    }
    ağı_bırak();
    ağ = p;
    ağ_türü = 2;
    deneme_ağı = deneme;
    değer_nesli += 1;
    eğer s8_psqt_eksi != 0 {
        hizalı_bırak(s8_psqt_eksi);
    }
    s8_psqt_eksi = psqt_eksi;
    s8_psqt_dar = psqt_dar;
    liste_var := (işlemci_özellikleri() & u64(36)) != u64(0) || (T_SATIR_AVX != 0 && (işlemci_özellikleri() & u64(2)) != u64(0));
    s8_tek_hat = (işlemci_özellikleri() & u64(32)) != u64(0);
    s8_toplu_etkin = (s8_RK & 15) == 0 && s8_RK <= s8_A && liste_var;
    s8_ph = 0;
    eğer s8_R > 0 && s8_RK < s8_A {
        s8_ph = s8_RK / 2;
        yinele(f := 0; f < psq_toplam; f += 1) {
            s8_sırala_i8(adres_ekle(ağ, f * s8_A), s8_ph);
        }
        s8_sırala(adres_ekle(ağ, s8_BIAS), s8_ph);
    }
    s8_rel_hızlı = seç(s8_RK == s8_A || s8_ph > 0, 1, 0);
    s8_kanal_düzenle(u64_oku(h, 6));
    kn_blok_etkin = (işlemci_özellikleri() & u64(65)) != u64(0);
    eğer kn_blok_etkin {
        yinele(bk := 0; bk < s8_yığın; bk += 1) {
            kn_paketle(adres_ekle(adres(s8_w1p), bk * s8_L1 * s8_AX), adres_ekle(adres(s8_b1p), bk * s8_L1 * 4), adres_ekle(ağ, s8_W1 + bk * s8_L1 * s8_AX), adres_ekle(ağ, s8_B1 + bk * s8_L1 * 4), s8_AX, s8_L1);
        }
        yinele(bk := 0; bk < s8_son_adet(); bk += 1) {
            kn_paketle(adres_ekle(adres(s8_w2p), bk * s8_L2 * 2 * s8_L1), adres_ekle(adres(s8_b2p), bk * s8_L2 * 4), adres_ekle(ağ, s8_W2 + bk * s8_L2 * 2 * s8_L1), adres_ekle(ağ, s8_B2 + bk * s8_L2 * 4), 2 * s8_L1, s8_L2);
        }
    }
    yinele(m := 0; m < 256; m += 1) {
        adet := 0;
        yinele(j := 0; j < 8; j += 1) {
            s8_indis_tablo[m * 8 + j] = u16(0);
        }
        yinele(j := 0; j < 8; j += 1) {
            eğer (m &(1 << j)) != 0 {
                s8_indis_tablo[m * 8 + adet] = u16(j);
                adet += 1;
            }
        }
    }
    s8_grup_etkin = (işlemci_özellikleri() & u64(583)) != u64(0);
    s8_çift_etkin = T_ÖNPAKET_AVX2 && s8_L1 == 32 && s8_L2 == 16 && (işlemci_özellikleri() & u64(4)) != u64(0);
    eğer T_AVX_VNNI && (işlemci_özellikleri() & u64(4096)) != u64(0) {
        s8_çift_etkin = 0;
    }
    s8_hızlı_etkin = s8_A <= 1024 && s8_ph > 0 && s8_ph <= 128 && (s8_ph & 3) == 0 && (s8_H & 3) == 0 && (s8_direkt != 0 || !s8_asılı) && s8_rel_hızlı != 0 && (s8_grup_etkin != 0 || (T_ÖNPAKET_AVX2 != 0 && s8_çift_etkin != 0));
    s8_durum_güncelle();
    eğer s8_direkt {
        tr_ofs_kur(s8_RK * s8_rel_bayt);
    }
    eğer T_ÖNPAKET_AVX2 && s8_çift_etkin {
        yinele(bk := 0; bk < s8_son_adet(); bk += 1) {
            eğer s8_L2 == 16 {
                s8_çift_paketle(adres_ekle(adres(s8_w2ç), bk * s8_L2 * 2 * s8_L1 * 2), adres_ekle(ağ, s8_W2 + bk * s8_L2 * 2 * s8_L1), 2 * s8_L1, s8_L2);
            }
        }
    }
    yinele(bk := 0; bk < s8_yığın; bk += 1) {
        yinele(i := 0; i < s8_AX; i += 1) {
            yinele(o := 0; o < s8_L1; o += 1) {
                v := i8_oku(adres_ekle(ağ, s8_W1 + bk * s8_L1 * s8_AX), o * s8_AX + i);
                i8_yaz(adres(s8_w1s), (bk * s8_AX + i) * s8_L1 + o, v);
                i8_yaz(adres(s8_w1g), bk * s8_AX * s8_L1 + ((i / 4) * s8_L1 + o) * 4 + i % 4, v);
            }
        }
    }
    eğer T_ÖNPAKET_AVX2 && s8_çift_etkin {
        yinele(bk := 0; bk < s8_yığın; bk += 1) {
            s8_karma_paketle(adres_ekle(adres(s8_karma_ptr), bk * s8_AX * 2), adres_ekle(adres(s8_w1g), bk * s8_AX * 32), adres_ekle(adres(s8_w1ç), bk * s8_AX * 64), s8_AX);
        }
    }
    bellek_sıfırla(adres(oyun.öz), DURUM_BOYU);
    s8_tazele(oyun);
    yenilemeleri_temizle();
    eğer !sessiz {
        metin_satırı("info string TNN-S8 agi yuklendi");
    }
    dön 1;
}

işlev ağ_tazele(k: Konum) {
    s8_tazele(k);
}

işlev konumu_denetle(k: Konum): i64 {
    eğer k.anahtar != konum_anahtarı(k) {
        dön 0;
    }
    deneme := yerel(Konum);
    bellek_sıfırla(adres(deneme), boyut(Konum));
    yinele(s := 0; s < 64; s += 1) {
        eğer k.tahta[s] != u8(0) {
            taş_koy(deneme, s, i64(k.tahta[s]));
        }
    }
    eğer ağ != 0 {
        ağ_tazele(deneme);
    }
    eğer bellek_karşılaştır(adres(k.bit_tahtası), adres(deneme.bit_tahtası), 104) != 0 || bellek_karşılaştır(adres(k.renkler), adres(deneme.renkler), 16) != 0 || bellek_karşılaştır(adres(k.şah), adres(deneme.şah), 16) != 0 {
        dön 0;
    }
    eğer ağ != 0 && k.ağ_etkin && bellek_karşılaştır(adres(k.öz), adres(deneme.öz), DURUM_BOYU) != 0 {
        dön 0;
    }
    dön 1;
}

yapı Önbellek {
    anahtar: u64;
    pv: i64;
    boş: i64;
    derinlik: i32;
    puan: i32;
    hamle: i64;
    sınır: i64;
    değer: i32;
    değeri_var: i32;
    nesil: i64;
}

yapı ÖnbellekKaydı {
    anahtar: u32;
    hamle: u16;
    puan: i16;
    değer: i16;
    derinlik: u8;
    bilgi: u8;
    nesil: u8;
    dolgu: u8;
    boş: u16;
}

yapı ÖnbellekKümesi {
    kayıt: u8[64];
}
genel ortak_bellek: adres = 0;
genel bellek_kümesi: i64 = 0;
genel bellek_boyutu: i64 = 0;
genel bellek_nesli: i64 = 0;

işlev önbelleği_bırak() {
    eğer bellek_kümesi != 0 {
        hizalı_bırak(ortak_bellek);
    }
    ortak_bellek = 0;
    bellek_kümesi = 0;
    bellek_boyutu = 0;
}

işlev önbelleği_temizle() {
    eğer bellek_kümesi != 0 {
        bellek_sıfırla(ortak_bellek, bellek_kümesi * boyut(ÖnbellekKümesi));
    }
    bellek_nesli = 0;
}

işlev önbelleği_kur(): i64 {
    eğer bellek_boyutu != bellek_mb {
        önbelleği_bırak();
        n := bellek_mb * 1048576 / boyut(ÖnbellekKümesi);
        ortak_bellek = büyük_ayır(n * boyut(ÖnbellekKümesi));
        eğer ortak_bellek == 0 {
            dön 0;
        }
        bellek_kümesi = n;
        bellek_boyutu = bellek_mb;
        önbelleği_temizle();
    }
    bellek_nesli += 1;
    dön 1;
}

işlev tt_öngetir(ana: u64) {
    eğer ortak_bellek != 0 {
        öngetir(adres_ekle(ortak_bellek, i64(çarp_yüksek_u64(ana, u64(bellek_kümesi))) * boyut(ÖnbellekKümesi)));
    }
}

işlev önbellek_tag(ana: u64, w0_üst: u64): u64 {
    dön (((ana >> u64(32)) * u64(0x9E3779B1)) ^ (w0_üst * u64(0x85EBCA6B))) & u64(0xffffff);
}

işlev önbellekten_oku(k: Konum, q: Önbellek): i64 {
    q.sınır = 0;
    c := gör(ÖnbellekKümesi, adres_ekle(ortak_bellek, i64(çarp_yüksek_u64(k.anahtar, u64(bellek_kümesi))) * boyut(ÖnbellekKümesi)));
    kısa := u32(k.anahtar & u64(0xffffffff));
    tab := adres(c.kayıt);
    yinele(i := 0; i < 4; i += 1) {
        p := adres_ekle(tab, i * 16);
        x0 := u64(atomik_oku(p));
        x1 := u64(atomik_oku(adres_ekle(p, 8)));
        w0 := x0 ^ x1;
        eğer u32(w0 & u64(0xffffffff)) == kısa {
            bilgi := i64((x1 >> u64(24)) & u64(0xff));
            eğer (bilgi & 3) != 0 && ((x1 >> u64(40)) & u64(0xffffff)) == önbellek_tag(k.anahtar, w0 >> u64(32)) {
                q.anahtar = k.anahtar;
                q.pv = (bilgi >> 2) & 1;
                q.boş = 0;
                q.derinlik = i32(i64((x1 >> u64(16)) & u64(0xff)));
                q.puan = i32(i64(i16((w0 >> u64(48)) & u64(0xffff))));
                q.hamle = i64((w0 >> u64(32)) & u64(0xffff));
                q.sınır = bilgi & 3;
                q.değer = i32(i64(i16(x1 & u64(0xffff))));
                q.değeri_var = i32((bilgi >> 3) & 1);
                q.nesil = i64((x1 >> u64(32)) & u64(0xff));
                dön 1;
            }
        }
    }
    dön 0;
}

yapı Kök {
    hamle: i64;
    puan: i64;
    bitti: i64;
    kesin: i64;
    yol: i64[128];
    uzunluk: i64;
}

yapı DeğerYuva {
    tahta: u64[4];
    puan: i32;
    damga: i32;
    gerilim: u8;
    dolgu: u8[23];
}
sabit DEĞER_YUVA = 262144;
genel kalıcı_değer: adres = 0;
genel değer_nesli: i64 = 1;

işlev kalıcı_değer_al(i: i64): adres {
    eğer kalıcı_değer == 0 {
        kalıcı_değer = bellek_ayır(AZAMİ_İŞÇİ * 8);
        eğer kalıcı_değer == 0 {
            dön 0;
        }
        bellek_sıfırla(kalıcı_değer, AZAMİ_İŞÇİ * 8);
    }
    p := adres_oku(kalıcı_değer, i);
    eğer p == 0 {
        et_b := (DEĞER_YUVA + 63) & ~63;
        boy := et_b + DEĞER_YUVA * boyut(DeğerYuva);
        p = büyük_ayır(boy);
        eğer p != 0 {
            bellek_sıfırla(p, boy);
            adres_yaz(kalıcı_değer, i, p);
        }
    }
    dön p;
}

yapı Arayıcı {
    konum: Konum;
    değer_belleği: adres;
    durumlar: adres;
    yenileme: adres;
    izler: İz[];
    listeler: adres;
    sürek: adres;
    kök: Kök[];
    biten: Kök[];
    kimlik: i64;
    sıfır_başı: i64;
    biriken_düğüm: i64;
    rapor_adım: i64;
    sayaç: i64;
    seçilen_derinlik: i64;
    boş_yasak: i64;
    kök_iz: i64;
    boş_alt_kat: i64;
    derinlik: i64;
    alt: i64;
    üst: i64;
    biten_derinlik: i64;
    biten_seçilen: i64;
    beraber_eğim: i64;
    kök_kıs: i64;
    tt_güven: i64;
    tg_faz: i64[4];
    özgeçerli: u8[128];
    kat_ttpv: u8[136];
    durum_geçerli: u8[AZAMİ_KAT];
    özdeğer: i32[128];
    önceki: i64[128];
    katiller: i64[256];
    uzunluk: i64[128];
    durum_adres: u64[AZAMİ_KAT];
    hariç: i64[136];
    taş_izi: i64[136];
    önceki_av: i64[136];
    kesme: i64[136];
    şah_önbellek: u64[136];
    indirgeme: i32[136];
    deneme_no: i32[136];
    gerilim: u8[136];
    gerilim_ana: u64[136];
    tehdit_mask: u64[136];
    th_piyon: u64[136];
    th_hafif: u64[136];
    th_kale: u64[136];
    th_anahtar: u64[136];
    budadı: i64[8];
    kök_düğüm: i64[512];
    kök_liyakat: i64[512];
    sıra: i64[512];
    son_pv: i32[512];
    kök_ort: i32[512];
    kök_ort_var: u8[512];
    yakın_geçmiş: i16[16384];
    sıfır_sonu: i64;
    karşılık: i32[8192];
    geçmiş: i16[32768];
    alış_geçmişi: i32[5824];
    düzeltme: i32[32768];
    düzeltme_ağaç: i32[32768];
    düzeltme_bölge: i32[32768];
    düzeltme_zincir: i32[32768];
    düzeltme_dv: i32[1536];
    yol: i64[16384];
}

yapı Sürek {
    v1: i16[692224];
    v2: i16[692224];
    v4: i16[692224];
    piyon: i16[851968];
    sıfır: i16[832];
}
sabit AZAMİ_İŞÇİ = 512;
genel kalıcı_sürek: adres = 0;
genel kalıcı_liste: adres = 0;

işlev düzeltme_indisi(k: Konum): i64 {
    h: u64 := k.bit_tahtası[1] * u64(0x9E3779B97F4A7C15) + k.bit_tahtası[7] * u64(0xC2B2AE3D27D4EB4F);
    h = (h ^ (h >> u64(31))) * u64(0xD6E8FEB86659FD93);
    dön k.sıra * 16384 + i64((h >> u64(50)) & u64(16383));
}

işlev taş_indisi(k: Konum, c: i64): i64 {
    b := c * 6;
    h: u64 := k.bit_tahtası[b + 2] * u64(0x9E3779B97F4A7C15) + k.bit_tahtası[b + 3] * u64(0xC2B2AE3D27D4EB4F) + k.bit_tahtası[b + 4] * u64(0x165667B19E3779F9) + k.bit_tahtası[b + 5] * u64(0xD6E8FEB86659FD93) + k.bit_tahtası[b + 6] * u64(0x27D4EB2F165667C5);
    h = (h ^ (h >> u64(29))) * u64(0xBF58476D1CE4E5B9);
    h = h ^ (h >> u64(32));
    dön c * 16384 + k.sıra * 8192 + i64(h & u64(8191));
}

işlev dv_indisi(a: Arayıcı, k: Konum, kat: i64): i64 {
    h := a.önceki[kat];
    eğer h == 0 || kat < 1 {
        dön - 1;
    }
    dön k.sıra * 768 + (a.taş_izi[kat] - 1) * 64 + hedef(h);
}

işlev bölge_indisi(k: Konum): i64 {
    h: u64 := k.bit_tahtası[2] * u64(0x9E3779B97F4A7C15) + k.bit_tahtası[3] * u64(0xC2B2AE3D27D4EB4F) + k.bit_tahtası[4] * u64(0x165667B19E3779F9) + k.bit_tahtası[8] * u64(0xD6E8FEB86659FD93) + k.bit_tahtası[9] * u64(0x27D4EB2F165667C5) + k.bit_tahtası[10] * u64(0x94D049BB133111EB) + k.bit_tahtası[6] * u64(0x517CC1B727220A95) + k.bit_tahtası[12] * u64(0x369DEA0F31A53F85);
    h = (h ^ (h >> u64(30))) * u64(0xBF58476D1CE4E5B9);
    dön k.sıra * 16384 + i64((h >> u64(50)) & u64(16383));
}

işlev zincir_düz_indisi(a: Arayıcı, kat: i64, o: i64): i64 {
    eğer kat < 1 {
        dön - 1;
    }
    h1 := a.önceki[kat];
    eğer h1 == 0 {
        dön - 1;
    }
    j := kat - o;
    h0 := 0;
    t0 := 0;
    eğer j >= 1 {
        h0 = a.önceki[j];
        t0 = a.taş_izi[j];
    } yoksa eğer j >= -3 {
        h0 = oyun_önceki[j + 3];
        t0 = oyun_taş[j + 3];
    }
    eğer h0 == 0 {
        dön - 1;
    }
    x: u64 := u64(t0 * 64 + hedef(h0)) * u64(0x9E3779B97F4A7C15) + u64(a.taş_izi[kat] * 64 + hedef(h1)) * u64(0xC2B2AE3D27D4EB4F);
    x = x ^ (x >> u64(31));
    dön seç(o == 2, 16384, 0) + i64((x >> u64(50)) & u64(16383));
}

işlev düzelt(a: Arayıcı, k: Konum, öz: i64, kat: i64): i64 {
    eğer !budama {
        dön öz;
    }
    s := k.sıra;
    c1 := u64(0x9E3779B97F4A7C15);
    c2 := u64(0xC2B2AE3D27D4EB4F);
    c3 := u64(0x165667B19E3779F9);
    c4 := u64(0xD6E8FEB86659FD93);
    c5 := u64(0x27D4EB2F165667C5);
    cm := u64(0xBF58476D1CE4E5B9);
    hp := k.bit_tahtası[1] * c1 + k.bit_tahtası[7] * c2;
    hp = (hp ^ (hp >> u64(31))) * c4;
    b2 := k.bit_tahtası[2];
    b3 := k.bit_tahtası[3];
    b4 := k.bit_tahtası[4];
    b6 := k.bit_tahtası[6];
    m234 := b2 * c1 + b3 * c2 + b4 * c3;
    ht0 := m234 + k.bit_tahtası[5] * c4 + b6 * c5;
    ht0 = (ht0 ^ (ht0 >> u64(29))) * cm;
    ht0 ^= ht0 >> u64(32);
    b8 := k.bit_tahtası[8];
    b9 := k.bit_tahtası[9];
    b10 := k.bit_tahtası[10];
    b12 := k.bit_tahtası[12];
    hb := m234 + b8 * c4 + b9 * c5 + b10 * u64(0x94D049BB133111EB) + b6 * u64(0x517CC1B727220A95) + b12 * u64(0x369DEA0F31A53F85);
    hb = (hb ^ (hb >> u64(30))) * cm;
    ht1 := b8 * c1 + b9 * c2 + b10 * c3 + k.bit_tahtası[11] * c4 + b12 * c5;
    ht1 = (ht1 ^ (ht1 >> u64(29))) * cm;
    ht1 ^= ht1 >> u64(32);
    t := ay[89] * i64(a.düzeltme[s * 16384 + i64((hp >> u64(50)) & u64(16383))]) + ay[90] * i64(a.düzeltme_bölge[s * 16384 + i64((hb >> u64(50)) & u64(16383))]) + ay[91] * (i64(a.düzeltme_ağaç[s * 8192 + i64(ht0 & u64(8191))]) + i64(a.düzeltme_ağaç[16384 + s * 8192 + i64(ht1 & u64(8191))]));
    eğer kat >= 1 {
        h1 := a.önceki[kat];
        eğer h1 != 0 {
            t1 := a.taş_izi[kat];
            b1 := hedef(h1);
            t += ay[69] * i64(a.düzeltme_dv[s * 768 + (t1 - 1) * 64 + b1]);
            m1: u64 := u64(t1 * 64 + b1) * c2;
            j1 := kat - 1;
            h0 := 0;
            t0 := 0;
            eğer j1 >= 1 {
                h0 = a.önceki[j1];
                t0 = a.taş_izi[j1];
            } yoksa {
                h0 = oyun_önceki[3];
                t0 = oyun_taş[3];
            }
            eğer h0 != 0 {
                x: u64 := u64(t0 * 64 + hedef(h0)) * c1 + m1;
                x = x ^ (x >> u64(31));
                t += ay[69] * i64(a.düzeltme_zincir[i64((x >> u64(50)) & u64(16383))]);
            }
            j2 := kat - 2;
            h0 = 0;
            t0 = 0;
            eğer j2 >= 1 {
                h0 = a.önceki[j2];
                t0 = a.taş_izi[j2];
            } yoksa eğer j2 >= -3 {
                h0 = oyun_önceki[j2 + 3];
                t0 = oyun_taş[j2 + 3];
            }
            eğer h0 != 0 {
                x: u64 := u64(t0 * 64 + hedef(h0)) * c1 + m1;
                x = x ^ (x >> u64(31));
                t += ay[71] * i64(a.düzeltme_zincir[16384 + i64((x >> u64(50)) & u64(16383))]);
            }
        }
    }
    v := öz + t * 11 / 524288;
    dön seç(v < -24000, -24000, seç(v > 24000, 24000, v));
}

işlev düzeltme_yaz(a: Arayıcı, k: Konum, fark: i64, derinlik: i64, kat: i64) {
    eğer !budama {
        dön 0;
    }
    w := enaz(28, derinlik * 3 + 2);
    fark = seç(fark < -980, -980, seç(fark > 980, 980, fark));
    hedef_v := fark * 124 * w;
    ters_w := 256 - w;
    i := düzeltme_indisi(k);
    v := (i64(a.düzeltme[i]) * ters_w + hedef_v) / 256;
    a.düzeltme[i] = i32(seç(v < -131072, -131072, seç(v > 131072, 131072, v)));
    ib := bölge_indisi(k);
    vb := (i64(a.düzeltme_bölge[ib]) * ters_w + hedef_v) / 256;
    a.düzeltme_bölge[ib] = i32(seç(vb < -131072, -131072, seç(vb > 131072, 131072, vb)));
    yinele(c := 0; c < 2; c += 1) {
        j := taş_indisi(k, c);
        u := (i64(a.düzeltme_ağaç[j]) * ters_w + hedef_v) / 256;
        a.düzeltme_ağaç[j] = i32(seç(u < -131072, -131072, seç(u > 131072, 131072, u)));
    }
    jd := dv_indisi(a, k, kat);
    eğer jd >= 0 {
        u := (i64(a.düzeltme_dv[jd]) * ters_w + hedef_v) / 256;
        a.düzeltme_dv[jd] = i32(seç(u < -131072, -131072, seç(u > 131072, 131072, u)));
    }
    j1 := zincir_düz_indisi(a, kat, 1);
    eğer j1 >= 0 {
        u := (i64(a.düzeltme_zincir[j1]) * ters_w + hedef_v) / 256;
        a.düzeltme_zincir[j1] = i32(seç(u < -131072, -131072, seç(u > 131072, 131072, u)));
    }
    j2 := zincir_düz_indisi(a, kat, 2);
    eğer j2 >= 0 {
        u := (i64(a.düzeltme_zincir[j2]) * ters_w + hedef_v) / 256;
        a.düzeltme_zincir[j2] = i32(seç(u < -131072, -131072, seç(u > 131072, 131072, u)));
    }
}
genel süre_optimum: i64 = -1;
genel süre_azami: i64 = -1;
genel kararlı_hamle: i64 = 0;
genel kararlı_sayı: i64 = 0;
genel hamle_değişim: i64 = 0;
genel önceki_tur_puanı: i64 = SONSUZ;
genel puan_salınım: i64 = 0;
genel saat_yönetimi: i64 = 0;
genel hamle_gecikmesi: i64 = 100;

işlev saat_bütçesi(kalan: i64, ek: i64, hamle_kaldı: i64, rakip_kalan: i64) {
    taş_n := bit_say(i64(dolu(kök_konum)));
    inc_ufuk := seç(taş_n >= 24, 12, seç(taş_n >= 16, 14, 18));
    ufuk := seç(hamle_kaldı > 0, hamle_kaldı, seç(ek > 0, inc_ufuk, ay[74]));
    yedek := 0;
    eğer hamle_kaldı == 0 && ek == 0 {
        yedek = enaz(kalan / 2, ençok(1000, hamle_gecikmesi * 12));
    }
    pay := ençok(1, ((kalan - yedek) / ufuk - hamle_gecikmesi + ek * ay[51] / 100) * ay[62] / 100);
    eğer hamle_kaldı != 1 && rakip_kalan > kalan {
        indirim := enaz(ay[52], 100 - kalan * 100 / rakip_kalan);
        pay = pay * (100 - indirim) / 100;
    }
    mevcut := ençok(1, kalan - enaz(kalan, hamle_gecikmesi) - yedek);
    tavan := seç(hamle_kaldı == 1, mevcut, ençok(1, mevcut * ay[54] / 100));
    süre_optimum = ençok(1, enaz(pay, tavan));
    süre_azami = enaz(tavan, süre_optimum * ay[53] / 100);
    eğer kök_sayısı == 1 {
        süre_optimum = 1;
        süre_azami = ençok(1, enaz(süre_azami, 10));
    }
}

işlev saat_turu_bitti(d: i64, h: i64, önceki: i64, puan: i64, geçen: i64, tur: i64, önceki_tur: i64, pay_binde: i64): i64 {
    eğer d == 1 {
        hamle_değişim = 0;
        puan_salınım = 0;
    }
    eğer d >= 4 && mutlak(puan) < 24000 && mutlak(önceki) < 24000 {
        puan_salınım = (puan_salınım * 2 + mutlak(puan - önceki)) / 3;
    }
    eğer h == kararlı_hamle {
        kararlı_sayı += 1;
    } yoksa {
        eğer d >= 4 && kararlı_hamle != 0 {
            hamle_değişim += 1;
        }
        kararlı_hamle = h;
        kararlı_sayı = 0;
    }
    çarpan := 100;
    eğer kararlı_sayı >= 6 {
        çarpan = 58;
    } yoksa eğer kararlı_sayı >= 4 {
        çarpan = ay[55];
    } yoksa eğer kararlı_sayı >= 2 {
        çarpan = ay[56];
    }
    eğer hamle_değişim > 0 && d >= 6 {
        çarpan = çarpan * (100 + enaz(60, hamle_değişim * 18)) / 100;
    }
    eğer d >= 6 && puan_salınım > 35 {
        çarpan = çarpan * (100 + enaz(40, (puan_salınım - 35) / 2)) / 100;
    } yoksa eğer d >= 7 && puan_salınım < 8 && kararlı_sayı >= 3 {
        çarpan = çarpan * 90 / 100;
    }
    eğer d >= 6 && önceki - puan > ay[57] {
        çarpan = çarpan * ay[58] / 100;
    }
    eğer d >= 6 && önceki_tur_puanı != SONSUZ && önceki_tur_puanı - puan > 75 {
        çarpan = çarpan * 125 / 100;
    }
    eğer ay[60] > 0 && pay_binde >= 0 && d >= 6 {
        çarpan = çarpan * ençok(30, ay[60] - ay[61] * pay_binde / 1000) / 100;
    }
    hedef := ençok(1, enaz(süre_azami, süre_optimum * çarpan / 100));
    eğer geçen >= hedef {
        dön 1;
    }
    eğer d >= 5 && önceki_tur > 0 && geçen >= hedef / 2 {
        büyüme := enaz(400, ençok(150, tur * 100 / önceki_tur));
        tahmin := tur * büyüme / 100;
        eğer geçen + tahmin > hedef * ay[59] / 100 {
            dön 1;
        }
    }
    dön 0;
}

işlev kalıcı_sürek_al(i: i64): adres {
    eğer kalıcı_sürek == 0 {
        kalıcı_sürek = bellek_ayır(AZAMİ_İŞÇİ * 8);
        eğer kalıcı_sürek == 0 {
            dön 0;
        }
        bellek_sıfırla(kalıcı_sürek, AZAMİ_İŞÇİ * 8);
    }
    p := adres_oku(kalıcı_sürek, i);
    eğer p == 0 {
        p = büyük_ayır(boyut(Sürek));
        eğer p != 0 {
            bellek_sıfırla(p, boyut(Sürek));
            adres_yaz(kalıcı_sürek, i, p);
        }
    }
    dön p;
}

işlev kalıcı_liste_al(i: i64): adres {
    eğer kalıcı_liste == 0 {
        kalıcı_liste = bellek_ayır(AZAMİ_İŞÇİ * 8);
        eğer kalıcı_liste == 0 {
            dön 0;
        }
        bellek_sıfırla(kalıcı_liste, AZAMİ_İŞÇİ * 8);
    }
    p := adres_oku(kalıcı_liste, i);
    eğer p == 0 {
        p = büyük_ayır((AZAMİ_KAT + 4) * boyut(Hamleler));
        eğer p != 0 {
            bellek_sıfırla(p, (AZAMİ_KAT + 4) * boyut(Hamleler));
            adres_yaz(kalıcı_liste, i, p);
        }
    }
    dön p;
}

işlev kat_listesi(a: Arayıcı, kat: i64): Hamleler {
    p := a.listeler;
    eğer p == 0 {
        p = kalıcı_liste_al(a.kimlik);
        a.listeler = p;
    }
    dön gör(Hamleler, adres_ekle(p, kat * boyut(Hamleler)));
}
genel yenileme_kap: i64[AZAMİ_İŞÇİ];

işlev yenileme_bayt(): i64 {
    kbs := seç(s8_PSQ == 12288, 16, 32);
    dön 2 * s8_uzman * kbs * 2 * boyut(S8Yenileme1024);
}

işlev yenilemeleri_temizle() {
    eğer adres(arayıcılar) == 0 {
        dön 0;
    }
    gerek := yenileme_bayt();
    yinele(i := 0; i < arayıcı_kapasite; i += 1) {
        p := arayıcılar[i].yenileme;
        eğer p != 0 {
            eğer yenileme_kap[i] < gerek {
                hizalı_bırak(p);
                p = hizalı_ayır(gerek, 64);
                arayıcılar[i].yenileme = p;
                yenileme_kap[i] = seç(p != 0, gerek, 0);
            }
            eğer p != 0 {
                bellek_sıfırla(p, yenileme_kap[i]);
            }
        }
    }
}

işlev geçmişleri_temizle() {
    eğer adres(arayıcılar) != 0 {
        yinele(i := 0; i < arayıcı_kapasite; i += 1) {
            a := arayıcılar[i];
            bellek_sıfırla(adres(a.karşılık), 8192 * 4);
            bellek_sıfırla(adres(a.geçmiş), 32768 * 2);
            bellek_sıfırla(adres(a.alış_geçmişi), 5824 * 4);
            bellek_sıfırla(adres(a.düzeltme), 32768 * 4);
            bellek_sıfırla(adres(a.düzeltme_ağaç), 32768 * 4);
            bellek_sıfırla(adres(a.düzeltme_bölge), 32768 * 4);
            bellek_sıfırla(adres(a.düzeltme_zincir), 32768 * 4);
            bellek_sıfırla(adres(a.düzeltme_dv), 1536 * 4);
        }
    }
    eğer kalıcı_sürek != 0 {
        yinele(i := 0; i < AZAMİ_İŞÇİ; i += 1) {
            p := adres_oku(kalıcı_sürek, i);
            eğer p != 0 {
                bellek_sıfırla(p, boyut(Sürek));
            }
        }
    }
    yenilemeleri_temizle();
    önceki_tur_puanı = SONSUZ;
}
genel kök_konum: Konum;
genel kökler: Kök[512];
genel arayıcılar: Arayıcı[];
genel arayıcı_kapasite: i64 = 0;
genel en_çok_işçi: i64 = 1;
genel iş_kayıtları: u64[AZAMİ_İŞÇİ];
genel arama_kaydı: u64[1];
genel koord_mutex: u64[16];
genel koord_başla_koşul: u64[16];
genel koord_bitti_koşul: u64[16];
genel koord_hazır: i64 = 0;
genel koord_tur: i64 = 0;
genel koord_biten: i64 = 0;
genel koord_kapat: i64 = 0;
genel havuz_mutex: u64[16];
genel havuz_başla_koşul: u64[16];
genel havuz_bitti_koşul: u64[16];
genel havuz_hazır: i64 = 0;
genel havuz_sayısı: i64 = 0;
genel havuz_hedef: i64 = 0;
genel havuz_tur: i64 = 0;
genel havuz_kalan: i64 = 0;
genel havuz_kapat: i64 = 0;
genel sonraki_rapor_ns: i64 = 0;
genel dur: i64 = 0;
genel kullanıcı_durdu: i64 = 0;
genel dur_yalıtımı: u8[128];
genel düğümler: i64 = 0;
genel sayaç_yalıtımı: u8[128];
genel arama_açık: i64 = 0;
genel işçi_sayısı: i64 = 1;
genel bellek_mb: i64 = 16;
genel kök_sayısı: i64 = 0;
genel kök_kısıtlı: i64 = 0;
genel derinlik_sınırı: i64 = 126;
genel mat_sınırı: i64 = 0;
genel düğüm_sınırı: i64 = 0;
genel son_zaman: i64 = 0;
genel başlangıç_zamanı: i64 = 0;
genel arama_başlangıcı: i64 = 0;
genel çoklu_varyant: i64 = 1;
genel etkin_varyant: i64 = 1;
genel elo_sınırlı: i64 = 0;
genel hedef_elo: i64 = 1500;
genel elo_tohum: u64 = u64(0);
genel elo_çağrı: u64 = u64(0);
genel sonuç_beklesin: i64 = 0;
genel rakip_sırası: i64 = 0;
genel düşünme_süresi: i64 = -1;
genel son_raporlar: Kök[256];
genel son_rapor_sayısı: i64 = 0;
genel son_rapor_derinliği: i64 = 0;
genel rapor_kilidi: i64 = 0;
genel rapor_bitsin: i64 = 0;
genel son_rapor_seçilen: i64 = 0;
genel son_rapor_düğümü: i64 = 0;
tablo değişim_bedeli: i64[7] = { 0, 100, 300, 320, 500, 900, 20000 };

işlev beraberlik(k: Konum): i64 {
    eğer k.elli >= 100 {
        dön 1;
    }
    tekrar := 0;
    yinele(i := k.iz_sayısı - 1; i >= k.dönüşsüz; i -= 2) {
        eğer k.geçmiş[i] == k.anahtar {
            tekrar += 1;
        }
    }
    eğer tekrar >= 3 {
        dön 1;
    }
    dön malzeme_beraberliği(k);
}

işlev beraber_puanı(a: Arayıcı, kat: i64): i64 {
    dön seç((kat & 1) != 0, a.beraber_eğim, -a.beraber_eğim);
}

işlev yakın_tekrar(a: Arayıcı, k: Konum, tehdit: i64): i64 {
    anahtar := k.anahtar;
    d := dolu(k);
    r := k.sıra;
    yinele(i := k.iz_sayısı - 4; i >= k.dönüşsüz; i -= 2) {
        hedef_k := k.geçmiş[i];
        fark: u64 := anahtar ^ hedef_k;
        y := döngü_y0(fark);
        eğer döngü_fark[y] != fark {
            y = döngü_y1(fark);
        }
        eğer döngü_fark[y] != fark {
            sürdür;
        }
        kod := i64(döngü_geçiş[y]);
        u := kaynak(kod);
        v := hedef(kod);
        eğer (aradaki_kareler[u * 64 + v] & d) != u64(0) {
            sürdür;
        }
        ka := seç(k.tahta[u] != u8(0), u, v);
        he := seç(ka == u, v, u);
        t := i64(k.tahta[ka]);
        eğer t == 0 || renk(t) != r || tür(t) < 2 || k.tahta[he] != u8(0) {
            sürdür;
        }
        rk := (k.rok >> (r * 2)) & 3;
        eğer rk != 0 && (tür(t) == 6 || ((rk & 1) != 0 && ka == k.rok_kalesi[r * 2]) || ((rk & 2) != 0 && ka == k.rok_kalesi[r * 2 + 1])) {
            sürdür;
        }
        eğer (anahtar ^ taş_anahtarı[t * 64 + ka] ^ taş_anahtarı[t * 64 + he] ^ sıra_anahtarı) != hedef_k {
            sürdür;
        }
        eğer !tek_hamle_yasal(k, hamle_yapısı(ka, he, 0), tehdit) {
            sürdür;
        }
        eğer i >= a.kök_iz {
            dön 1;
        }
        yinele(j := i - 2; j >= k.dönüşsüz; j -= 2) {
            eğer k.geçmiş[j] == hedef_k {
                dön 1;
            }
        }
    }
    dön 0;
}

işlev arama_beraberliği(a: Arayıcı, k: Konum): i64 {
    eğer k.elli >= 100 {
        dön 1;
    }
    tekrar := 0;
    yinele(i := k.iz_sayısı - 5; i >= k.dönüşsüz; i -= 2) {
        eğer k.geçmiş[i] == k.anahtar {
            eğer i >= a.kök_iz {
                dön 1;
            }
            tekrar += 1;
            eğer tekrar >= 2 {
                dön 1;
            }
        }
    }
    eğer (k.bit_tahtası[1] | k.bit_tahtası[7] | k.bit_tahtası[4] | k.bit_tahtası[10] | k.bit_tahtası[5] | k.bit_tahtası[11]) != u64(0) {
        dön 0;
    }
    dön malzeme_beraberliği(k);
}

işlev malzeme_beraberliği(k: Konum): i64 {
    eğer (k.bit_tahtası[1] | k.bit_tahtası[7] | k.bit_tahtası[4] | k.bit_tahtası[10] | k.bit_tahtası[5] | k.bit_tahtası[11]) != u64(0) {
        dön 0;
    }
    eğer bit_say(i64(dolu(k))) <= 3 {
        dön 1;
    }
    eğer (k.bit_tahtası[2] | k.bit_tahtası[8]) != u64(0) {
        dön 0;
    }
    filler := k.bit_tahtası[3] | k.bit_tahtası[9];
    açık := 0;
    koyu := 0;
    filler != u64(0) iken {
        s := ilk_bit(i64(filler));
        filler &= filler - u64(1);
        eğer (s / 8 + s % 8) % 2 == 0 {
            açık = 1;
        } yoksa {
            koyu = 1;
        }
    }
    dön !(açık && koyu);
}

işlev düğümleri_aktar(a: Arayıcı) {
    eğer a.biriken_düğüm != 0 {
        atomik_ekle(&düğümler, a.biriken_düğüm);
        a.biriken_düğüm = 0;
    }
}

işlev düğüm_al(a: Arayıcı): i64 {
    a.sayaç += 1;
    eğer düğüm_sınırı == 0 {
        eğer a.biriken_düğüm == 0 && atomik_oku(&dur) {
            dön 0;
        }
        a.biriken_düğüm += 1;
        eğer a.biriken_düğüm < 64 {
            dön 1;
        }
        düğümleri_aktar(a);
        a.rapor_adım += 1;
        bitiş := atomik_oku(&son_zaman);
        eğer bitiş > 0 {
            şimdi := zaman_ns();
            eğer şimdi < 0 || şimdi >= bitiş {
                atomik_yaz(&dur, 1);
                dön 0;
            }
            eğer a.kimlik == 0 && (a.rapor_adım & 15) == 0 {
                periyodik_raporla(şimdi);
            }
        } yoksa eğer a.kimlik == 0 && (a.rapor_adım & 15) == 0 {
            periyodik_raporla(zaman_ns());
        }
        dön 1;
    }
    eğer işçi_sayısı == 1 {
        eğer atomik_oku(&dur) {
            dön 0;
        }
        eski := düğümler;
        eğer eski >= düğüm_sınırı {
            atomik_yaz(&dur, 1);
            dön 0;
        }
        düğümler = eski + 1;
        eğer (eski & 63) == 0 {
            a.rapor_adım += 1;
            bitiş := atomik_oku(&son_zaman);
            eğer bitiş > 0 {
                şimdi := zaman_ns();
                eğer şimdi < 0 || şimdi >= bitiş {
                    atomik_yaz(&dur, 1);
                    dön 0;
                }
                eğer a.kimlik == 0 && (a.rapor_adım & 15) == 0 {
                    periyodik_raporla(şimdi);
                }
            } yoksa eğer a.kimlik == 0 && (a.rapor_adım & 15) == 0 {
                periyodik_raporla(zaman_ns());
            }
        }
        dön 1;
    }
    eğer atomik_oku(&dur) {
        dön 0;
    }
    eski := atomik_ekle(&düğümler, 1);
    eğer eski >= düğüm_sınırı {
        atomik_ekle(&düğümler, -1);
        atomik_yaz(&dur, 1);
        dön 0;
    }
    eğer (eski & 63) == 0 {
        a.rapor_adım += 1;
        bitiş := atomik_oku(&son_zaman);
        eğer bitiş > 0 {
            şimdi := zaman_ns();
            eğer şimdi < 0 || şimdi >= bitiş {
                atomik_yaz(&dur, 1);
                dön 0;
            }
            eğer a.kimlik == 0 && (a.rapor_adım & 15) == 0 {
                periyodik_raporla(şimdi);
            }
        } yoksa eğer a.kimlik == 0 && (a.rapor_adım & 15) == 0 {
            periyodik_raporla(zaman_ns());
        }
    }
    dön 1;
}

işlev alınan_taş(k: Konum, h: i64): i64 {
    eğer hamle_türü(h) == ROK {
        dön 0;
    }
    eğer hamle_türü(h) == GEÇERKEN {
        dön 1;
    }
    t := i64(k.tahta[hedef(h)]);
    dön seç(t == 0, 0, tür(t));
}

işlev mutlak(x: i64): i64 {
    dön seç(x < 0, -x, x);
}

yapı DeğişimTahtası {
    taş: u64[13];
    şah: i64[2];
}

işlev değişim_saldıran(d: DeğişimTahtası, s: i64, r: i64, o: u64): u64 {
    a := r * 6;
    dön ((piyon_alanı[(1 - r) * 64 + s] & d.taş[a + 1]) | (at_alanı[s] & d.taş[a + 2]) | (fil_saldırısı(s, o) &(d.taş[a + 3] | d.taş[a + 5])) | (kale_saldırısı(s, o) &(d.taş[a + 4] | d.taş[a + 5])) | (şah_alanı[s] & d.taş[a + 6])) & o;
}

işlev değişim(k: Konum, h: i64): i64 {
    ht := hamle_türü(h);
    eğer ht == ROK {
        dön 0;
    }
    a := kaynak(h);
    b := hedef(h);
    r := k.sıra;
    t := i64(k.tahta[a]);
    av := alınan_taş(k, h);
    ilk_kazanç := değişim_bedeli[av] + seç(ht >= 4, değişim_bedeli[ht - 2] - 100, 0);
    o0 := (dolu(k) & ~bit(a)) | bit(b);
    x := (1 - r) * 6;
    eğer ((piyon_alanı[r * 64 + b] & k.bit_tahtası[x + 1]) | (at_alanı[b] & k.bit_tahtası[x + 2]) | (fil_saldırısı(b, o0) &(k.bit_tahtası[x + 3] | k.bit_tahtası[x + 5])) | (kale_saldırısı(b, o0) &(k.bit_tahtası[x + 4] | k.bit_tahtası[x + 5])) | (şah_alanı[b] & k.bit_tahtası[x + 6])) == u64(0) {
        dön ilk_kazanç;
    }
    d := yerel(DeğişimTahtası);
    bellek_kopyala(adres(d.taş), adres(k.bit_tahtası), 104);
    d.şah[0] = k.şah[0];
    d.şah[1] = k.şah[1];
    o := dolu(k) & ~bit(a);
    s := seç(ht == GEÇERKEN, b + seç(r == 0, -8, 8), b);
    eğer av != 0 {
        d.taş[(1 - r) * 6 + av] &= ~bit(s);
        o &= ~bit(s);
    }
    d.taş[t] &= ~bit(a);
    yeni := seç(ht >= 4, r * 6 + ht - 2, t);
    d.taş[yeni] |= bit(b);
    o |= bit(b);
    eğer tür(t) == 6 {
        d.şah[r] = b;
    }
    kazanç := yerel_dizi(i64, 32);
    kazanç[0] = değişim_bedeli[av] + seç(ht >= 4, değişim_bedeli[ht - 2] - 100, 0);
    n := 0;
    duran := yeni;
    r = 1 - r;
    n < 30 && tür(duran) != 6 iken {
        saldıran := değişim_saldıran(d, b, r, o);
        seçilen := -1;
        alınan := 0;
        terfi := 0;
        yinele(c := 1; c <= 6; c += 1) {
            aday := saldıran & d.taş[r * 6 + c];
            aday != u64(0) iken {
                s = ilk_bit(i64(aday));
                aday &= aday - u64(1);
                kaynak_bit := bit(s);
                hedef_bit := bit(b);
                gelen := r * 6 + c;
                çıkan := seç(c == 1 && b / 8 == seç(r == 0, 7, 0), r * 6 + 5, gelen);
                d.taş[gelen] &= ~kaynak_bit;
                d.taş[duran] &= ~hedef_bit;
                d.taş[çıkan] |= hedef_bit;
                eski_şah := d.şah[r];
                eğer c == 6 {
                    d.şah[r] = b;
                }
                uygun := değişim_saldıran(d, d.şah[r], 1 - r, o & ~kaynak_bit) == u64(0);
                d.şah[r] = eski_şah;
                d.taş[çıkan] &= ~hedef_bit;
                d.taş[duran] |= hedef_bit;
                d.taş[gelen] |= kaynak_bit;
                eğer uygun {
                    seçilen = s;
                    alınan = gelen;
                    terfi = çıkan;
                    kır;
                }
            }
            eğer seçilen >= 0 {
                kır;
            }
        }
        eğer seçilen < 0 {
            kır;
        }
        n += 1;
        kazanç[n] = değişim_bedeli[tür(duran)] + değişim_bedeli[tür(terfi)] - değişim_bedeli[tür(alınan)] - kazanç[n - 1];
        d.taş[alınan] &= ~bit(seçilen);
        d.taş[duran] &= ~bit(b);
        d.taş[terfi] |= bit(b);
        o &= ~bit(seçilen);
        eğer tür(alınan) == 6 {
            d.şah[r] = b;
        }
        duran = terfi;
        r = 1 - r;
    }
    n > 0 iken {
        kazanç[n - 1] = enaz(kazanç[n - 1], -kazanç[n]);
        n -= 1;
    }
    dön kazanç[0];
}

işlev değişim_eşik_çivili(P: adres, o: u64, s: i64, şahlar: i64, pak: i64): i64 {
    b := pak & 63;
    duran := (pak >> 6) & 15;
    r := (pak >> 10) & 1;
    biz := (pak >> 11) & 1;
    n := (pak >> 12) & 63;
    terfi_payı := seç(b < 8 || b >= 56, 800, 0);
    hb := bit(b);
    n < 30 && duran != 6 iken {
        x := r * 6;
        y := (1 - r) * 6;
        K := (şahlar >> (r * 8)) & 63;
        canlı := o & ~hb;
        seçilen := -1;
        seçilen_c := 0;
        şah_sabit := (((piyon_alanı[r * 64 + K] & u64_oku(P, y + 1)) | (at_alanı[K] & u64_oku(P, y + 2)) | (şah_alanı[K] & u64_oku(P, y + 6))) & canlı) != u64(0);
        eğer !şah_sabit {
            ed := (u64_oku(P, y + 3) | u64_oku(P, y + 5)) & canlı & fil_ışını[K];
            eo := (u64_oku(P, y + 4) | u64_oku(P, y + 5)) & canlı & kale_ışını[K];
            eğer (ed | eo) == u64(0) {
                aday := piyon_alanı[(1 - r) * 64 + b] & u64_oku(P, x + 1) & o;
                eğer aday != u64(0) {
                    seçilen = ilk_bit(i64(aday));
                    seçilen_c = 1;
                } yoksa {
                    aday = at_alanı[b] & u64_oku(P, x + 2) & o;
                    eğer aday != u64(0) {
                        seçilen = ilk_bit(i64(aday));
                        seçilen_c = 2;
                    } yoksa {
                        da := u64(0);
                        bq := (u64_oku(P, x + 3) | u64_oku(P, x + 5)) & o;
                        eğer (fil_ışını[b] & bq) != u64(0) {
                            da = fil_saldırısı(b, o);
                            aday = da & u64_oku(P, x + 3) & o;
                        }
                        eğer aday != u64(0) {
                            seçilen = ilk_bit(i64(aday));
                            seçilen_c = 3;
                        } yoksa {
                            ra := u64(0);
                            rq := (u64_oku(P, x + 4) | u64_oku(P, x + 5)) & o;
                            eğer (kale_ışını[b] & rq) != u64(0) {
                                ra = kale_saldırısı(b, o);
                                aday = ra & u64_oku(P, x + 4) & o;
                            }
                            eğer aday != u64(0) {
                                seçilen = ilk_bit(i64(aday));
                                seçilen_c = 4;
                            } yoksa {
                                aday = (da | ra) & u64_oku(P, x + 5) & o;
                                eğer aday != u64(0) {
                                    seçilen = ilk_bit(i64(aday));
                                    seçilen_c = 5;
                                }
                            }
                        }
                    }
                }
            } yoksa {
                da := u64(0);
                ra := u64(0);
                da_var := 0;
                ra_var := 0;
                yinele(c := 1; c <= 5; c += 1) {
                    aday := u64(0);
                    eğer c == 1 {
                        aday = piyon_alanı[(1 - r) * 64 + b] & u64_oku(P, x + 1) & o;
                    } yoksa eğer c == 2 {
                        aday = at_alanı[b] & u64_oku(P, x + 2) & o;
                    } yoksa eğer c == 3 {
                        eğer (fil_ışını[b] &((u64_oku(P, x + 3) | u64_oku(P, x + 5)) & o)) != u64(0) {
                            da = fil_saldırısı(b, o);
                            da_var = 1;
                            aday = da & u64_oku(P, x + 3) & o;
                        }
                    } yoksa eğer c == 4 {
                        eğer (kale_ışını[b] &((u64_oku(P, x + 4) | u64_oku(P, x + 5)) & o)) != u64(0) {
                            ra = kale_saldırısı(b, o);
                            ra_var = 1;
                            aday = ra & u64_oku(P, x + 4) & o;
                        }
                    } yoksa {
                        eğer da_var || ra_var {
                            aday = (da | ra) & u64_oku(P, x + 5) & o;
                        }
                    }
                    aday != u64(0) iken {
                        sq := ilk_bit(i64(aday));
                        aday &= aday - u64(1);
                        occ := o & ~bit(sq);
                        eğer (ed == u64(0) || (fil_saldırısı(K, occ) & ed) == u64(0)) && (eo == u64(0) || (kale_saldırısı(K, occ) & eo) == u64(0)) {
                            seçilen = sq;
                            seçilen_c = c;
                            kır;
                        }
                    }
                    eğer seçilen >= 0 {
                        kır;
                    }
                }
            }
        }
        eğer seçilen < 0 {
            aday := şah_alanı[b] & u64_oku(P, x + 6) & o;
            eğer aday != u64(0) {
                sq := ilk_bit(i64(aday));
                occ := o & ~bit(sq);
                eğer (((piyon_alanı[r * 64 + b] & u64_oku(P, y + 1)) | (at_alanı[b] & u64_oku(P, y + 2)) | (şah_alanı[b] & u64_oku(P, y + 6))) & canlı) == u64(0) {
                    ed2 := (u64_oku(P, y + 3) | u64_oku(P, y + 5)) & canlı & fil_ışını[b];
                    eo2 := (u64_oku(P, y + 4) | u64_oku(P, y + 5)) & canlı & kale_ışını[b];
                    eğer (ed2 == u64(0) || (fil_saldırısı(b, occ) & ed2) == u64(0)) && (eo2 == u64(0) || (kale_saldırısı(b, occ) & eo2) == u64(0)) {
                        seçilen = sq;
                        seçilen_c = 6;
                    }
                }
            }
        }
        eğer seçilen < 0 {
            kır;
        }
        terfi_t := seç(seçilen_c == 1 && terfi_payı != 0, 5, seçilen_c);
        n += 1;
        kazanç := değişim_bedeli[duran] + seç(terfi_t != seçilen_c, 800, 0);
        eğer r == biz {
            s += kazanç;
        } yoksa {
            s -= kazanç;
        }
        o &= ~bit(seçilen);
        eğer seçilen_c == 6 {
            şahlar = (şahlar & ~(255 << (r * 8))) | (b << (r * 8));
        }
        duran = terfi_t;
        r = 1 - r;
        eğer r == biz {
            eğer s >= 0 {
                dön 1;
            }
            eğer s + değişim_bedeli[duran] + terfi_payı < 0 {
                dön 0;
            }
        } yoksa {
            eğer s < 0 {
                dön 0;
            }
            eğer s - değişim_bedeli[duran] - terfi_payı >= 0 {
                dön 1;
            }
        }
    }
    dön seç(s >= 0, 1, 0);
}

işlev değişim_eşik(k: Konum, h: i64, eşik: i64): i64 {
    ht := hamle_türü(h);
    eğer ht == ROK {
        dön seç(eşik <= 0, 1, 0);
    }
    a := kaynak(h);
    b := hedef(h);
    biz := k.sıra;
    t := i64(k.tahta[a]);
    av := alınan_taş(k, h);
    s := değişim_bedeli[av] + seç(ht >= 4, değişim_bedeli[ht - 2] - 100, 0) - eşik;
    eğer s < 0 {
        dön 0;
    }
    yeni_t := seç(ht >= 4, ht - 2, tür(t));
    eğer yeni_t == 6 {
        dön 1;
    }
    terfi_payı := seç(b < 8 || b >= 56, 800, 0);
    eğer s - değişim_bedeli[yeni_t] - terfi_payı >= 0 {
        dön 1;
    }
    P := adres(k.bit_tahtası);
    hb := bit(b);
    o := (dolu(k) & ~bit(a)) | hb;
    eğer ht == GEÇERKEN {
        x0 := (1 - biz) * 6;
        eğer ((piyon_alanı[biz * 64 + b] & u64_oku(P, x0 + 1)) | (at_alanı[b] & u64_oku(P, x0 + 2)) | (şah_alanı[b] & u64_oku(P, x0 + 6))) == u64(0) {
            d0 := u64_oku(P, x0 + 3) | u64_oku(P, x0 + 5);
            r0 := u64_oku(P, x0 + 4) | u64_oku(P, x0 + 5);
            eğer ((fil_ışını[b] & d0) == u64(0) || (fil_saldırısı(b, o) & d0) == u64(0)) && ((kale_ışını[b] & r0) == u64(0) || (kale_saldırısı(b, o) & r0) == u64(0)) {
                dön 1;
            }
        }
        o &= ~bit(b + seç(biz == 0, -8, 8));
    }
    r0 := 1 - biz;
    x0 := r0 * 6;
    y0 := biz * 6;
    Kr := k.şah[r0];
    canlı := o & ~hb;
    duran := yeni_t;
    çiv_r := r0;
    çiv_n := 0;
    ed_k := (u64_oku(P, y0 + 3) | u64_oku(P, y0 + 5)) & fil_ışını[Kr] & canlı;
    eo_k := (u64_oku(P, y0 + 4) | u64_oku(P, y0 + 5)) & kale_ışını[Kr] & canlı;
    k_teh_ray := seç(ed_k != u64(0), fil_ışını[Kr], u64(0)) | seç(eo_k != u64(0), kale_ışını[Kr], u64(0));
    eğer ht != GEÇERKEN && (k_teh_ray & bit(a)) == u64(0) {
        seçilen := -1;
        seçilen_c := 0;
        aday := piyon_alanı[biz * 64 + b] & u64_oku(P, x0 + 1) & o;
        eğer aday != u64(0) {
            seçilen = ilk_bit(i64(aday));
            seçilen_c = 1;
        } yoksa {
            aday = at_alanı[b] & u64_oku(P, x0 + 2) & o;
            eğer aday != u64(0) {
                seçilen = ilk_bit(i64(aday));
                seçilen_c = 2;
            } yoksa {
                da := u64(0);
                bq := (u64_oku(P, x0 + 3) | u64_oku(P, x0 + 5)) & o;
                eğer (fil_ışını[b] & bq) != u64(0) {
                    da = fil_saldırısı(b, o);
                    aday = da & u64_oku(P, x0 + 3) & o;
                }
                eğer aday != u64(0) {
                    seçilen = ilk_bit(i64(aday));
                    seçilen_c = 3;
                } yoksa {
                    ra := u64(0);
                    rq := (u64_oku(P, x0 + 4) | u64_oku(P, x0 + 5)) & o;
                    eğer (kale_ışını[b] & rq) != u64(0) {
                        ra = kale_saldırısı(b, o);
                        aday = ra & u64_oku(P, x0 + 4) & o;
                    }
                    eğer aday != u64(0) {
                        seçilen = ilk_bit(i64(aday));
                        seçilen_c = 4;
                    } yoksa {
                        aday = (da | ra) & u64_oku(P, x0 + 5) & o;
                        eğer aday != u64(0) {
                            seçilen = ilk_bit(i64(aday));
                            seçilen_c = 5;
                        } yoksa {
                            aday = şah_alanı[b] & u64_oku(P, x0 + 6) & o;
                            eğer aday != u64(0) {
                                sq := ilk_bit(i64(aday));
                                occ := o & ~bit(sq);
                                eğer (((piyon_alanı[r0 * 64 + b] & u64_oku(P, y0 + 1)) | (at_alanı[b] & u64_oku(P, y0 + 2)) | (şah_alanı[b] & u64_oku(P, y0 + 6))) & canlı) == u64(0) {
                                    ed2 := (u64_oku(P, y0 + 3) | u64_oku(P, y0 + 5)) & canlı & fil_ışını[b];
                                    eo2 := (u64_oku(P, y0 + 4) | u64_oku(P, y0 + 5)) & canlı & kale_ışını[b];
                                    eğer (ed2 == u64(0) || (fil_saldırısı(b, occ) & ed2) == u64(0)) && (eo2 == u64(0) || (kale_saldırısı(b, occ) & eo2) == u64(0)) {
                                        s -= değişim_bedeli[yeni_t];
                                        dön seç(s >= 0, 1, 0);
                                    }
                                }
                            }
                            dön 1;
                        }
                    }
                }
            }
        }
        eğer (k_teh_ray & bit(seçilen)) == u64(0) {
            terfi_t := seç(seçilen_c == 1 && terfi_payı != 0, 5, seçilen_c);
            s -= değişim_bedeli[yeni_t] + seç(terfi_t != seçilen_c, 800, 0);
            eğer s >= 0 {
                dön 1;
            }
            eğer s + değişim_bedeli[terfi_t] + terfi_payı < 0 {
                dön 0;
            }
            o &= ~bit(seçilen);
            duran = terfi_t;
            Kb := k.şah[biz];
            canlı = o & ~hb;
            kb_teh := ((((piyon_alanı[biz * 64 + Kb] & u64_oku(P, x0 + 1)) | (at_alanı[Kb] & u64_oku(P, x0 + 2)) | (şah_alanı[Kb] & u64_oku(P, x0 + 6))) | ((u64_oku(P, x0 + 3) | u64_oku(P, x0 + 5)) & fil_ışını[Kb]) | ((u64_oku(P, x0 + 4) | u64_oku(P, x0 + 5)) & kale_ışını[Kb])) & canlı) != u64(0);
            eğer kb_teh || k_teh_ray != u64(0) {
                çiv_r = biz;
                çiv_n = 1;
            } yoksa {
                n := 1;
                r := biz;
                n < 30 iken {
                    x := r * 6;
                    y := (1 - r) * 6;
                    seçilen = -1;
                    seçilen_c = 0;
                    aday = piyon_alanı[(1 - r) * 64 + b] & u64_oku(P, x + 1) & o;
                    eğer aday != u64(0) {
                        seçilen = ilk_bit(i64(aday));
                        seçilen_c = 1;
                    } yoksa {
                        aday = at_alanı[b] & u64_oku(P, x + 2) & o;
                        eğer aday != u64(0) {
                            seçilen = ilk_bit(i64(aday));
                            seçilen_c = 2;
                        } yoksa {
                            da := u64(0);
                            bq := (u64_oku(P, x + 3) | u64_oku(P, x + 5)) & o;
                            eğer (fil_ışını[b] & bq) != u64(0) {
                                da = fil_saldırısı(b, o);
                                aday = da & u64_oku(P, x + 3) & o;
                            }
                            eğer aday != u64(0) {
                                seçilen = ilk_bit(i64(aday));
                                seçilen_c = 3;
                            } yoksa {
                                ra := u64(0);
                                rq := (u64_oku(P, x + 4) | u64_oku(P, x + 5)) & o;
                                eğer (kale_ışını[b] & rq) != u64(0) {
                                    ra = kale_saldırısı(b, o);
                                    aday = ra & u64_oku(P, x + 4) & o;
                                }
                                eğer aday != u64(0) {
                                    seçilen = ilk_bit(i64(aday));
                                    seçilen_c = 4;
                                } yoksa {
                                    aday = (da | ra) & u64_oku(P, x + 5) & o;
                                    eğer aday != u64(0) {
                                        seçilen = ilk_bit(i64(aday));
                                        seçilen_c = 5;
                                    } yoksa {
                                        aday = şah_alanı[b] & u64_oku(P, x + 6) & o;
                                        eğer aday != u64(0) {
                                            sq := ilk_bit(i64(aday));
                                            occ := o & ~bit(sq);
                                            canlı = o & ~hb;
                                            eğer (((piyon_alanı[r * 64 + b] & u64_oku(P, y + 1)) | (at_alanı[b] & u64_oku(P, y + 2)) | (şah_alanı[b] & u64_oku(P, y + 6))) & canlı) == u64(0) {
                                                ed2 := (u64_oku(P, y + 3) | u64_oku(P, y + 5)) & canlı & fil_ışını[b];
                                                eo2 := (u64_oku(P, y + 4) | u64_oku(P, y + 5)) & canlı & kale_ışını[b];
                                                eğer (ed2 == u64(0) || (fil_saldırısı(b, occ) & ed2) == u64(0)) && (eo2 == u64(0) || (kale_saldırısı(b, occ) & eo2) == u64(0)) {
                                                    eğer r == biz {
                                                        s += değişim_bedeli[duran];
                                                    } yoksa {
                                                        s -= değişim_bedeli[duran];
                                                    }
                                                    dön seç(s >= 0, 1, 0);
                                                }
                                            }
                                        }
                                        kır;
                                    }
                                }
                            }
                        }
                    }
                    terfi_t = seç(seçilen_c == 1 && terfi_payı != 0, 5, seçilen_c);
                    n += 1;
                    kazanç := değişim_bedeli[duran] + seç(terfi_t != seçilen_c, 800, 0);
                    eğer r == biz {
                        s += kazanç;
                    } yoksa {
                        s -= kazanç;
                    }
                    o &= ~bit(seçilen);
                    duran = terfi_t;
                    r = 1 - r;
                    eğer r == biz {
                        eğer s >= 0 {
                            dön 1;
                        }
                        eğer s + değişim_bedeli[duran] + terfi_payı < 0 {
                            dön 0;
                        }
                    } yoksa {
                        eğer s < 0 {
                            dön 0;
                        }
                        eğer s - değişim_bedeli[duran] - terfi_payı >= 0 {
                            dön 1;
                        }
                    }
                }
                dön seç(s >= 0, 1, 0);
            }
        }
    }
    dön değişim_eşik_çivili(P, o, s, k.şah[0] | (k.şah[1] << 8), b | (duran << 6) | (çiv_r << 10) | (biz << 11) | (çiv_n << 12));
}
sabit BUDAMA_TÜM = 127;
genel budama: i64 = 1;

işlev buda(b: i64): i64 {
    dön budama && (BUDAMA_TÜM & b) != 0;
}
genel ay: i64[96] = {
    73, 54, 14, 300, 250, 3, 31, 151, 191, 55, 78, 106, 111, 350, 297, 16,
    0, 4, 135, 100, 3, 2324, 95, 92, 8, 111, 72, 192, 221, 7, 821, 1500,
    994, 62, 181, 1124, 1000, 1038, 500, 13, 5, 6, 0, 82, -29, 86, 19552, 157,
    350, 51, 16, 95, 40, 300, 25, 61, 77, 40, 150, 133, 207, 120, 100, 0,
    90, 103, 8, 9, 51, 65, 4, 66, 280, 195, 20, 292, 291, 128, 52, 90,
    221, 67, 842, 870, 3131, 3089, 94, 41, 61, 226, 187, 180, 307, -6, 71, 119
};
tablo d_olcek: i64[64] = {
    0, 0, 143, 215, 269, 311, 347, 377, 404, 427, 448, 467, 484, 499, 514, 527,
    539, 551, 562, 572, 581, 590, 599, 607, 614, 622, 629, 635, 641, 647, 653, 659,
    664, 669, 674, 679, 683, 687, 692, 696, 700, 704, 707, 711, 714, 718, 721, 724,
    727, 730, 733, 736, 739, 741, 744, 747, 749, 751, 754, 756, 758, 761, 763, 765
};
tablo m_olcek: i64[64] = {
    0, 0, 143, 215, 269, 311, 347, 377, 404, 427, 448, 467, 484, 499, 514, 527,
    539, 551, 562, 572, 581, 590, 599, 607, 614, 622, 629, 635, 641, 647, 653, 659,
    664, 669, 674, 679, 683, 687, 692, 696, 700, 704, 707, 711, 714, 718, 721, 724,
    727, 730, 733, 736, 739, 741, 744, 747, 749, 751, 754, 756, 758, 761, 763, 765
};
tablo buda_egri: i64[64] = {
    0, 0, 152, 225, 278, 320, 355, 385, 411, 434, 454, 472, 489, 504, 518, 531,
    543, 554, 565, 575, 584, 592, 601, 608, 616, 623, 630, 636, 642, 648, 653, 659,
    664, 669, 674, 678, 683, 687, 691, 695, 699, 703, 706, 710, 713, 716, 719, 723,
    726, 729, 731, 734, 737, 739, 742, 745, 747, 749, 752, 754, 756, 758, 760, 762
};
genel lmr_tablo: i32[8192];
genel buda_tablo: i32[8192];
genel nmp_d_tablo: i32[256];
tablo lmp_egri0: i32[64] = {
    3, 4, 5, 7, 10, 14, 18, 23, 29, 36, 43, 50, 59, 67, 77, 87,
    98, 109, 121, 133, 146, 159, 173, 188, 203, 219, 235, 252, 269, 287, 306, 325,
    344, 364, 384, 405, 427, 449, 472, 495, 518, 542, 567, 592, 618, 644, 670, 697,
    725, 753, 782, 811, 840, 870, 901, 932, 963, 995, 1028, 1060, 1094, 1128, 1162, 1197
};
tablo lmp_egri1: i32[64] = {
    4, 5, 8, 12, 17, 24, 32, 41, 51, 62, 75, 88, 103, 119, 136, 154,
    173, 193, 214, 236, 259, 283, 308, 335, 362, 390, 419, 449, 480, 512, 544, 578,
    613, 649, 685, 723, 761, 800, 841, 882, 924, 967, 1011, 1056, 1101, 1148, 1196, 1244,
    1293, 1343, 1394, 1446, 1499, 1552, 1607, 1662, 1719, 1776, 1834, 1892, 1952, 2012, 2074, 2136
};
genel lmp_tablo: i32[512];

işlev ayar_tablolarını_kur() {
    b0 := ay[12];
    b1 := ay[11];
    yinele(d := 0; d < 64; d += 1) {
        yinele(m := 0; m < 64; m += 1) {
            çarpım := d_olcek[d] * m_olcek[m];
            lmr_tablo[d * 64 + m] = i32(seç(b0 != 0, çarpım / b0, 0));
            lmr_tablo[4096 + d * 64 + m] = i32(seç(b1 != 0, çarpım / b1, 0));
            g := buda_egri[d] * buda_egri[m];
            buda_tablo[d * 64 + m] = i32(g * ay[30] / 100000 + 935);
            buda_tablo[4096 + d * 64 + m] = i32(g * ay[32] / 100000 + 935);
        }
    }
    yinele(d := 0; d < 256; d += 1) {
        nmp_d_tablo[d] = i32((d * ay[6]) / 100);
        lmp_tablo[d] = i32(seç(d < 64, i64(lmp_egri0[d]) * ay[64] / 100, d * d / 2));
        lmp_tablo[256 + d] = i32(seç(d < 64, i64(lmp_egri1[d]) * ay[65] / 100, d * d));
    }
}

işlev rakip_tehdit_maskesi(k: Konum): u64 {
    o := 1 - k.sıra;
    d := dolu(k);
    P := k.bit_tahtası[o * 6 + 1];
    A := u64(0x0101010101010101);
    H := u64(0x8080808080808080);
    m: u64 := seç(o == 0, ((P & ~A) << u64(7)) | ((P & ~H) << u64(9)), ((P & ~H) >> u64(7)) | ((P & ~A) >> u64(9)));
    x := k.bit_tahtası[o * 6 + 2];
    x != u64(0) iken {
        s := ilk_bit(i64(x));
        x &= x - u64(1);
        m |= at_alanı[s];
    }
    q := k.bit_tahtası[o * 6 + 5];
    x = k.bit_tahtası[o * 6 + 3] | q;
    x != u64(0) iken {
        s := ilk_bit(i64(x));
        x &= x - u64(1);
        m |= fil_saldırısı(s, d);
    }
    x = k.bit_tahtası[o * 6 + 4] | q;
    x != u64(0) iken {
        s := ilk_bit(i64(x));
        x &= x - u64(1);
        m |= kale_saldırısı(s, d);
    }
    m |= şah_alanı[k.şah[o]];
    dön m;
}

işlev geçmiş_indis(r: i64, h: i64, tm: u64): i64 {
    kh := kaynak(h);
    hh := hedef(h);
    tb := i64(((tm >> u64(kh)) & u64(1)) << u64(1)) + i64((tm >> u64(hh)) & u64(1));
    dön (r * 4 + tb) * 4096 + (h & 4095);
}

işlev geçmiş_yaz_tm(a: Arayıcı, r: i64, h: i64, tm: u64, ödül: i64) {
    j := geçmiş_indis(r, h, tm);
    v := i64(a.geçmiş[j]);
    a.geçmiş[j] = i16(enaz(32767, ençok(-32768, v + ödül - v * mutlak(ödül) / 16384)));
}

işlev geçmiş_yaz(a: Arayıcı, r: i64, h: i64, ödül: i64) {
    geçmiş_yaz_tm(a, r, h, u64(0), ödül);
}

işlev yakın_yaz(a: Arayıcı, kat: i64, h: i64, ödül: i64) {
    eğer kat >= 4 {
        dön 0;
    }
    j := kat * 4096 + (h & 4095);
    v := i64(a.yakın_geçmiş[j]);
    ö := enaz(8192, ençok(-8192, ödül));
    a.yakın_geçmiş[j] = i16(v + ö - v * mutlak(ö) / 8192);
}

işlev alış_yeri(taş: i64, b: i64, av: i64): i64 {
    dön (taş * 64 + b) * 7 + av;
}

işlev alış_geçmişi_yaz(a: Arayıcı, taş: i64, b: i64, av: i64, ödül: i64) {
    j := alış_yeri(taş, b, av);
    v := i64(a.alış_geçmişi[j]);
    a.alış_geçmişi[j] = i32(v + ödül - v * mutlak(ödül) / 16384);
}
genel oyun_önceki: i64[4];
genel oyun_taş: i64[4];

işlev sürek_yeri(a: Arayıcı, kat: i64, o: i64): i64 {
    j := kat - o + 1;
    eğer j >= 1 {
        h := a.önceki[j];
        eğer h == 0 {
            dön - 1;
        }
        dön (a.taş_izi[j] * 64 + hedef(h)) * 832;
    }
    eğer j >= -3 {
        h := oyun_önceki[j + 3];
        eğer h == 0 {
            dön - 1;
        }
        dön (oyun_taş[j + 3] * 64 + hedef(h)) * 832;
    }
    dön - 1;
}

işlev piyon_yeri(k: Konum): i64 {
    h: u64 := k.bit_tahtası[1] * u64(0x9E3779B97F4A7C15) + k.bit_tahtası[7] * u64(0xC2B2AE3D27D4EB4F);
    h = h ^ (h >> u64(31));
    dön i64((h >> u64(54)) & u64(1023)) * 832;
}

işlev piyon_oku(a: Arayıcı, k: Konum, taş: i64, b: i64): i64 {
    s := gör(Sürek, a.sürek);
    dön i64(s.piyon[piyon_yeri(k) + taş * 64 + b]);
}

işlev piyon_yaz(a: Arayıcı, k: Konum, taş: i64, b: i64, ödül: i64) {
    s := gör(Sürek, a.sürek);
    j := piyon_yeri(k) + taş * 64 + b;
    v := i64(s.piyon[j]);
    s.piyon[j] = i16(enaz(32767, ençok(-32768, v + ödül - v * mutlak(ödül) / 16384)));
}

işlev piyon_ptr_yaz(vp: adres, sj: i64, ödül: i64) {
    v := i64(i16_oku(vp, sj));
    i16_yaz(vp, sj, i16(enaz(32767, ençok(-32768, v + ödül - v * mutlak(ödül) / 16384))));
}

işlev sürek_oku(a: Arayıcı, kat: i64, taş: i64, b: i64): i64 {
    s := gör(Sürek, a.sürek);
    toplam := 0;
    y := sürek_yeri(a, kat, 1);
    eğer y >= 0 {
        toplam += i64(s.v1[y + taş * 64 + b]);
    }
    y = sürek_yeri(a, kat, 2);
    eğer y >= 0 {
        toplam += i64(s.v2[y + taş * 64 + b]);
    }
    y = sürek_yeri(a, kat, 4);
    eğer y >= 0 {
        toplam += i64(s.v4[y + taş * 64 + b]);
    }
    dön toplam;
}

işlev sürek_ptr_yaz(sü: Sürek, v1: adres, v2: adres, v4: adres, sj: i64, ödül: i64) {
    sf := adres(sü.sıfır);
    eğer v1 != sf {
        v := i64(i16_oku(v1, sj));
        ö := ödül * (64 + enaz(24, ençok(-10, v / 768))) / 64;
        i16_yaz(v1, sj, i16(enaz(32767, ençok(-32768, v + ö - v * mutlak(ö) / 16384))));
    }
    eğer v2 != sf {
        v := i64(i16_oku(v2, sj));
        ö := ödül * (64 + enaz(24, ençok(-10, v / 768))) / 64;
        i16_yaz(v2, sj, i16(enaz(32767, ençok(-32768, v + ö - v * mutlak(ö) / 16384))));
    }
    öd4 := ödül / 2;
    eğer v4 != sf {
        v := i64(i16_oku(v4, sj));
        ö := öd4 * (64 + enaz(24, ençok(-10, v / 768))) / 64;
        i16_yaz(v4, sj, i16(enaz(32767, ençok(-32768, v + ö - v * mutlak(ö) / 16384))));
    }
}

işlev sürek_yaz(a: Arayıcı, kat: i64, taş: i64, b: i64, ödül: i64) {
    s := gör(Sürek, a.sürek);
    y1 := sürek_yeri(a, kat, 1);
    y2 := sürek_yeri(a, kat, 2);
    y4 := sürek_yeri(a, kat, 4);
    eğer y1 >= 0 {
        j := y1 + taş * 64 + b;
        v := i64(s.v1[j]);
        ö := ödül * (64 + enaz(24, ençok(-10, v / 768))) / 64;
        s.v1[j] = i16(enaz(32767, ençok(-32768, v + ö - v * mutlak(ö) / 16384)));
    }
    eğer y2 >= 0 {
        j := y2 + taş * 64 + b;
        v := i64(s.v2[j]);
        ö := ödül * (64 + enaz(24, ençok(-10, v / 768))) / 64;
        s.v2[j] = i16(enaz(32767, ençok(-32768, v + ö - v * mutlak(ö) / 16384)));
    }
    öd4 := ödül / 2;
    eğer y4 >= 0 {
        j := y4 + taş * 64 + b;
        v := i64(s.v4[j]);
        ö := öd4 * (64 + enaz(24, ençok(-10, v / 768))) / 64;
        s.v4[j] = i16(enaz(32767, ençok(-32768, v + ö - v * mutlak(ö) / 16384)));
    }
}

işlev şah_verir(k: Konum, h: i64): i64 {
    ht := hamle_türü(h);
    eğer ht != 0 {
        dön 1;
    }
    a := kaynak(h);
    b := hedef(h);
    r := k.sıra;
    t := tür(i64(k.tahta[a]));
    şah := k.şah[1 - r];
    d := (dolu(k) & ~bit(a)) | bit(b);
    eğer (saldırı(t, b, d, r) & bit(şah)) != u64(0) {
        dön 1;
    }
    eğer ((kale_ışını[şah] | fil_ışını[şah]) & bit(a)) == u64(0) || (aynı_hat[şah * 64 + a] & bit(b)) != u64(0) {
        dön 0;
    }
    dost := r * 6;
    eğer (kale_ışını[şah] & bit(a)) != u64(0) {
        dön (kale_saldırısı(şah, d) &(k.bit_tahtası[dost + 4] | k.bit_tahtası[dost + 5])) != u64(0);
    }
    dön (fil_saldırısı(şah, d) &(k.bit_tahtası[dost + 3] | k.bit_tahtası[dost + 5])) != u64(0);
}

işlev şah_sorgusu_kur(k: Konum, q: ŞahSorgusu) {
    r := k.sıra;
    o := 6 * r;
    şah := k.şah[1 - r];
    d := dolu(k);
    q.şah = şah;
    q.açan = u64(0);
    q.özel = 0;
    q.hedef[1] = piyon_alanı[(1 - r) * 64 + şah];
    q.hedef[2] = at_alanı[şah];
    q.hedef[3] = fil_saldırısı(şah, d);
    q.hedef[4] = kale_saldırısı(şah, d);
    q.hedef[5] = q.hedef[3] | q.hedef[4];
    q.hedef[6] = şah_alanı[şah];
    yinele(t := 1; t <= 6; t += 1) {
        eğer (q.hedef[t] & k.bit_tahtası[o + t]) != u64(0) {
            q.özel = 1;
        }
    }
    aday := (fil_ışını[şah] &(k.bit_tahtası[o + 3] | k.bit_tahtası[o + 5])) | (kale_ışını[şah] &(k.bit_tahtası[o + 4] | k.bit_tahtası[o + 5]));
    aday != u64(0) iken {
        sq := ilk_bit(i64(aday));
        aday &= aday - u64(1);
        arada := aradaki_kareler[şah * 64 + sq] & d;
        eğer (arada &(arada - u64(1))) == u64(0) {
            q.açan |= arada & k.renkler[r];
        }
    }
    q.hazır = 1;
}

işlev şah_sorgusu(k: Konum, q: ŞahSorgusu, h: i64): i64 {
    eğer hamle_türü(h) != 0 {
        dön 1;
    }
    eğer !q.hazır {
        şah_sorgusu_kur(k, q);
    }
    eğer q.özel {
        dön şah_verir(k, h);
    }
    a := kaynak(h);
    b := hedef(h);
    t := tür(i64(k.tahta[a]));
    dön (q.hedef[t] & bit(b)) != u64(0) || ((q.açan & bit(a)) != u64(0) && (aynı_hat[q.şah * 64 + a] & bit(b)) == u64(0));
}

işlev tehdit_doldur(a: Arayıcı, k: Konum, kat: i64) {
    o := 1 - k.sıra;
    ob := o * 6;
    P := k.bit_tahtası[ob + 1];
    pa := seç(o == 0, ((P << u64(7)) & u64(0x7f7f7f7f7f7f7f7f)) | ((P << u64(9)) & u64(0xfefefefefefefefe)), ((P >> u64(9)) & u64(0x7f7f7f7f7f7f7f7f)) | ((P >> u64(7)) & u64(0xfefefefefefefefe)));
    hf := pa;
    kl := u64(0);
    tüm := u64(0);
    eğer s8_att_etkin && a.durum_geçerli[kat] == u8(1) {
        att := adres_ekle(adres_oku(adres(a.durum_adres), kat), s8_TRO);
        hf |= s8_saldırı_birleştir(att, k.bit_tahtası[ob + 2] | k.bit_tahtası[ob + 3]);
        kl = hf | s8_saldırı_birleştir(att, k.bit_tahtası[ob + 4]);
        tüm = kl | s8_saldırı_birleştir(att, k.bit_tahtası[ob + 5]) | şah_alanı[k.şah[o]];
    } yoksa {
        d := dolu(k);
        x := k.bit_tahtası[ob + 2];
        x != u64(0) iken {
            s := ilk_bit(i64(x));
            x &= x - u64(1);
            hf |= at_alanı[s];
        }
        x = k.bit_tahtası[ob + 3];
        x != u64(0) iken {
            s := ilk_bit(i64(x));
            x &= x - u64(1);
            hf |= fil_saldırısı(s, d);
        }
        kl = hf;
        x = k.bit_tahtası[ob + 4];
        x != u64(0) iken {
            s := ilk_bit(i64(x));
            x &= x - u64(1);
            kl |= kale_saldırısı(s, d);
        }
        tüm = kl | şah_alanı[k.şah[o]];
        x = k.bit_tahtası[ob + 5];
        x != u64(0) iken {
            s := ilk_bit(i64(x));
            x &= x - u64(1);
            tüm |= fil_saldırısı(s, d) | kale_saldırısı(s, d);
        }
    }
    a.th_piyon[kat] = pa;
    a.th_hafif[kat] = hf;
    a.th_kale[kat] = kl;
    a.tehdit_mask[kat] = tüm;
    a.th_anahtar[kat] = k.anahtar | u64(1);
}

yapı Tehditler {
    piyon: u64;
    hafif: u64;
    kale: u64;
    hazır: i64;
}

işlev tehditleri_kur(k: Konum, t: Tehditler) {
    o := 1 - k.sıra;
    d := dolu(k);
    P := k.bit_tahtası[o * 6 + 1];
    A := u64(0x0101010101010101);
    H := u64(0x8080808080808080);
    pa: u64 := seç(o == 0, ((P & ~A) << u64(7)) | ((P & ~H) << u64(9)), ((P & ~H) >> u64(7)) | ((P & ~A) >> u64(9)));
    hf := pa;
    x := k.bit_tahtası[o * 6 + 2];
    x != u64(0) iken {
        s := ilk_bit(i64(x));
        x &= x - u64(1);
        hf |= at_alanı[s];
    }
    x = k.bit_tahtası[o * 6 + 3];
    x != u64(0) iken {
        s := ilk_bit(i64(x));
        x &= x - u64(1);
        hf |= fil_saldırısı(s, d);
    }
    kl := hf;
    x = k.bit_tahtası[o * 6 + 4];
    x != u64(0) iken {
        s := ilk_bit(i64(x));
        x &= x - u64(1);
        kl |= kale_saldırısı(s, d);
    }
    t.piyon = pa;
    t.hafif = hf;
    t.kale = kl;
    t.hazır = 1;
}

işlev sırala_alış(a: Arayıcı, l: Hamleler, öneri: i64, ilk: i64) {
    k := a.konum;
    yinele(i := ilk; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        av := alınan_taş(k, h);
        ht := hamle_türü(h);
        taş := i64(k.tahta[kaynak(h)]);
        değer := 0;
        alış := 0;
        iyi_terfi := ht == 7 || (ht == 4 && (at_alanı[hedef(h)] & bit(k.şah[1 - k.sıra])) != u64(0));
        eğer iyi_terfi || (av != 0 && ht < 4 && değişim_bedeli[av] < değişim_bedeli[tür(taş)]) {
            alış = 1;
        }
        l.alış[i] = i8(alış);
        eğer h == öneri {
            değer = 100000000;
        } yoksa eğer ht >= 4 {
            eğer iyi_terfi {
                değer = 1006000 + seç(ht == 7, 2500, 0) + değişim_bedeli[av] * 32;
            } yoksa {
                değer = -24000 + değişim_bedeli[av] * 16 + değişim_bedeli[ht - 2];
            }
        } yoksa {
            değer = 1000000 + değişim_bedeli[av] * 32 + i64(a.alış_geçmişi[alış_yeri(taş, hedef(h), av)]);
        }
        l.değer[i] = i32(değer);
    }
}
tablo tehdit_payı: i64[7] = { 0, 0, 13600, 14800, 22400, 40800, 0 };

işlev sırala_sessiz_genel(a: Arayıcı, l: Hamleler, kat: i64, ilk: i64, vp: adres, v1: adres, v2: adres, v4: adres) {
    k := a.konum;
    şs := liste_şs(l);
    tm_s := a.tehdit_mask[kat];
    th_d := yerel_dizi(u64, 7);
    th_d[0] = u64(0);
    th_d[1] = u64(0);
    th_d[2] = a.th_piyon[kat];
    th_d[3] = a.th_piyon[kat];
    th_d[4] = a.th_hafif[kat];
    th_d[5] = a.th_kale[kat];
    th_d[6] = u64(0);
    sıra := k.sıra;
    katil1 := a.katiller[kat * 2];
    katil2 := a.katiller[kat * 2 + 1];
    g_tab := adres_ekle(adres(a.geçmiş), sıra * 32768);
    önceki := seç(kat >= 1, a.önceki[kat], oyun_önceki[3]);
    karşı := -1;
    eğer önceki != 0 {
        karşı = i64(a.karşılık[sıra * 4096 + kaynak(önceki) * 64 + hedef(önceki)]);
    }
    o := 1 - sıra;
    h5 := k.bit_tahtası[o * 6 + 5];
    h45 := h5 | k.bit_tahtası[o * 6 + 4];
    h2345 := h45 | k.bit_tahtası[o * 6 + 2] | k.bit_tahtası[o * 6 + 3];
    d := dolu(k);
    şs_özel := şs.özel;
    şs_açan := şs.açan;
    şs_şah64 := şs.şah * 64;
    yinele(i := ilk; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        kh := kaynak(h);
        hh := hedef(h);
        ht := hamle_türü(h);
        taş := i64(k.tahta[kh]);
        tt := taş - sıra * 6;
        sj := taş * 64 + hh;
        l.alış[i] = i8(0);
        tb := i64(((tm_s >> u64(kh)) & u64(1)) << u64(1)) + i64((tm_s >> u64(hh)) & u64(1));
        değer := (ay[66] * i64(i16_oku(g_tab, tb * 4096 + (h & 4095))) + ay[67] * i64(i16_oku(vp, sj))) / 4;
        eğer kat < 4 {
            yv := i64(a.yakın_geçmiş[kat * 4096 + (h & 4095)]);
            değer += seç(kat == 0, yv * 6, seç(kat == 1, yv * 3, seç(kat == 2, yv * 2, yv * 3 / 2)));
        }
        değer += (i64(i16_oku(v1, sj)) * 5 + i64(i16_oku(v2, sj)) * 4 + i64(i16_oku(v4, sj)) * 3) / 4;
        eğer h == katil1 {
            değer += 18000;
        } yoksa eğer h == katil2 {
            değer += 12000;
        }
        eğer h == karşı {
            değer += 16000;
        }
        şv := 0;
        eğer ht != 0 {
            şv = 1;
        } yoksa eğer şs_özel {
            şv = şah_verir(k, h);
        } yoksa {
            şv = (şs.hedef[tt] & bit(hh)) != u64(0) || ((şs_açan & bit(kh)) != u64(0) && (aynı_hat[şs_şah64 + kh] & bit(hh)) == u64(0));
        }
        eğer şv && değişim_eşik(k, h, -ay[45]) {
            değer += ay[46];
        }
        eğer tt == 1 {
            eğer (piyon_alanı[sıra * 64 + hh] & h2345) != u64(0) {
                değer += 14000;
            }
        } yoksa eğer tt == 2 {
            eğer (at_alanı[hh] & h45) != u64(0) {
                değer += 14000;
            }
        } yoksa eğer tt == 3 {
            eğer (fil_ışını[hh] & h45) != u64(0) && (fil_saldırısı(hh, (d & ~bit(kh)) | bit(hh)) & h45) != u64(0) {
                değer += 14000;
            }
        } yoksa eğer tt == 4 {
            eğer (kale_ışını[hh] & h5) != u64(0) && (kale_saldırısı(hh, (d & ~bit(kh)) | bit(hh)) & h5) != u64(0) {
                değer += 14000;
            }
        }
        küme := th_d[tt];
        değer += (i64((küme >> u64(kh)) & u64(1)) - i64((küme >> u64(hh)) & u64(1))) * tehdit_payı[tt];
        l.değer[i] = i32(değer);
    }
}

işlev sırala_sessiz(a: Arayıcı, l: Hamleler, kat: i64, ilk: i64, vp: adres, v1: adres, v2: adres, v4: adres) {
    k := a.konum;
    şs := liste_şs(l);
    eğer !şs.hazır {
        şah_sorgusu_kur(k, şs);
    }
    eğer a.th_anahtar[kat] != (k.anahtar | u64(1)) {
        tehdit_doldur(a, k, kat);
    }
    eğer kat < 4 || şs.özel {
        sırala_sessiz_genel(a, l, kat, ilk, vp, v1, v2, v4);
        dön 0;
    }
    tm_s := a.tehdit_mask[kat];
    th_p := a.th_piyon[kat];
    th_h := a.th_hafif[kat];
    th_k := a.th_kale[kat];
    sıra := k.sıra;
    katil1 := a.katiller[kat * 2];
    katil2 := a.katiller[kat * 2 + 1];
    g_tab := adres_ekle(adres(a.geçmiş), sıra * 32768);
    önceki := a.önceki[kat];
    karşı := -1;
    eğer önceki != 0 {
        karşı = i64(a.karşılık[sıra * 4096 + kaynak(önceki) * 64 + hedef(önceki)]);
    }
    o := 1 - sıra;
    h5 := k.bit_tahtası[o * 6 + 5];
    h45 := h5 | k.bit_tahtası[o * 6 + 4];
    h2345 := h45 | k.bit_tahtası[o * 6 + 2] | k.bit_tahtası[o * 6 + 3];
    p_alan := adres_ekle(adres(piyon_alanı), sıra * 512);
    şs_açan := şs.açan;
    sıra6 := sıra * 6;
    şah_idx := yerel_dizi(u16, 512);
    şah_n := 0;
    adet := l.adet;
    yinele(i := ilk; i < adet; i += 1) {
        h := i64(l.hamle[i]);
        kh := kaynak(h);
        hh := hedef(h);
        ht := hamle_türü(h);
        taş := i64(k.tahta[kh]);
        tt := taş - sıra6;
        sj := taş * 64 + hh;
        l.alış[i] = i8(0);
        tb := i64(((tm_s >> u64(kh)) & u64(1)) << u64(1)) + i64((tm_s >> u64(hh)) & u64(1));
        değer := ((ay[66] * i64(i16_oku(g_tab, tb * 4096 + (h & 4095))) + ay[67] * i64(i16_oku(vp, sj))) / 4) + (i64(i16_oku(v1, sj)) * 5 + i64(i16_oku(v2, sj)) * 4 + i64(i16_oku(v4, sj)) * 3) / 4;
        eğer h == katil1 {
            değer += 18000;
        } yoksa eğer h == katil2 {
            değer += 12000;
        }
        eğer h == karşı {
            değer += 16000;
        }
        eğer ht != 0 || (şs.hedef[tt] & bit(hh)) != u64(0) || ((şs_açan & bit(kh)) != u64(0) && (aynı_hat[şs.şah * 64 + kh] & bit(hh)) == u64(0)) {
            şah_idx[şah_n] = u16(i);
            şah_n += 1;
        }
        eğer tt == 1 {
            eğer (u64_oku(p_alan, hh) & h2345) != u64(0) {
                değer += 14000;
            }
        } yoksa eğer tt == 2 {
            eğer (at_alanı[hh] & h45) != u64(0) {
                değer += 14000;
            }
            değer += (i64((th_p >> u64(kh)) & u64(1)) - i64((th_p >> u64(hh)) & u64(1))) * 13600;
        } yoksa eğer tt == 3 {
            eğer (fil_ışını[hh] & h45) != u64(0) && (fil_saldırısı(hh, (dolu(k) & ~bit(kh)) | bit(hh)) & h45) != u64(0) {
                değer += 14000;
            }
            değer += (i64((th_p >> u64(kh)) & u64(1)) - i64((th_p >> u64(hh)) & u64(1))) * 14800;
        } yoksa eğer tt == 4 {
            eğer (kale_ışını[hh] & h5) != u64(0) && (kale_saldırısı(hh, (dolu(k) & ~bit(kh)) | bit(hh)) & h5) != u64(0) {
                değer += 14000;
            }
            değer += (i64((th_h >> u64(kh)) & u64(1)) - i64((th_h >> u64(hh)) & u64(1))) * 22400;
        } yoksa eğer tt == 5 {
            değer += (i64((th_k >> u64(kh)) & u64(1)) - i64((th_k >> u64(hh)) & u64(1))) * 40800;
        }
        l.değer[i] = i32(değer);
    }
    eğer şah_n != 0 {
        yinele(j := 0; j < şah_n; j += 1) {
            idx := i64(şah_idx[j]);
            eğer değişim_eşik(k, i64(l.hamle[idx]), -ay[45]) {
                l.değer[idx] = i32(i64(l.değer[idx]) + ay[46]);
            }
        }
    }
}

işlev sırala(a: Arayıcı, l: Hamleler, öneri: i64, kat: i64, ilk: i64) {
    şs := liste_şs(l);
    eğer ilk == 0 {
        şs.hazır = 0;
    }
    k := a.konum;
    sy1 := sürek_yeri(a, kat, 1);
    sy2 := sürek_yeri(a, kat, 2);
    sy4 := sürek_yeri(a, kat, 4);
    sü := gör(Sürek, a.sürek);
    sıra := k.sıra;
    katil1 := a.katiller[kat * 2];
    katil2 := a.katiller[kat * 2 + 1];
    gb := sıra * 4096;
    önceki := seç(kat >= 1, a.önceki[kat], oyun_önceki[3]);
    karşı := -1;
    eğer önceki != 0 {
        karşı = i64(a.karşılık[gb + kaynak(önceki) * 64 + hedef(önceki)]);
    }
    v1: adres := 0;
    v2: adres := 0;
    v4: adres := 0;
    vp: adres := adres_ekle(adres(sü.piyon), piyon_yeri(k) * 2);
    eğer sy1 >= 0 {
        v1 = adres_ekle(adres(sü.v1), sy1 * 2);
    }
    eğer sy2 >= 0 {
        v2 = adres_ekle(adres(sü.v2), sy2 * 2);
    }
    eğer sy4 >= 0 {
        v4 = adres_ekle(adres(sü.v4), sy4 * 2);
    }
    o := 1 - sıra;
    h5 := k.bit_tahtası[o * 6 + 5];
    h45 := h5 | k.bit_tahtası[o * 6 + 4];
    h2345 := h45 | k.bit_tahtası[o * 6 + 2] | k.bit_tahtası[o * 6 + 3];
    d := dolu(k);
    eğer a.th_anahtar[kat] != (k.anahtar | u64(1)) {
        tehdit_doldur(a, k, kat);
    }
    tm_s := a.tehdit_mask[kat];
    th_p := a.th_piyon[kat];
    th_h := a.th_hafif[kat];
    th_k := a.th_kale[kat];
    yinele(i := ilk; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        av := alınan_taş(k, h);
        ht := hamle_türü(h);
        taş := i64(k.tahta[kaynak(h)]);
        değer := 0;
        alış := 0;
        iyi_terfi := ht == 7 || (ht == 4 && (at_alanı[hedef(h)] & bit(k.şah[o])) != u64(0));
        eğer iyi_terfi || (av != 0 && ht < 4 && değişim_bedeli[av] < değişim_bedeli[tür(taş)]) {
            alış = 1;
        }
        l.alış[i] = i8(alış);
        eğer h == öneri {
            değer = 100000000;
        } yoksa eğer ht >= 4 {
            eğer iyi_terfi {
                değer = 1006000 + seç(ht == 7, 2500, 0) + değişim_bedeli[av] * 32;
            } yoksa {
                değer = -24000 + değişim_bedeli[av] * 16 + değişim_bedeli[ht - 2];
            }
        } yoksa eğer av != 0 {
            değer = 1000000 + değişim_bedeli[av] * 32 + i64(a.alış_geçmişi[alış_yeri(taş, hedef(h), av)]);
        } yoksa {
            kh := kaynak(h);
            hh := hedef(h);
            sj := taş * 64 + hh;
            değer = (ay[66] * i64(a.geçmiş[geçmiş_indis(sıra, h, tm_s)]) + ay[67] * i64(i16_oku(vp, sj))) / 4;
            eğer kat < 4 {
                yv := i64(a.yakın_geçmiş[kat * 4096 + (h & 4095)]);
                değer += seç(kat == 0, yv * 6, seç(kat == 1, yv * 3, seç(kat == 2, yv * 2, yv * 3 / 2)));
            }
            eğer v1 != 0 {
                değer += i64(i16_oku(v1, sj));
            }
            eğer v2 != 0 {
                değer += i64(i16_oku(v2, sj));
            }
            eğer v4 != 0 {
                değer += i64(i16_oku(v4, sj));
            }
            eğer h == katil1 {
                değer += 18000;
            } yoksa eğer h == katil2 {
                değer += 12000;
            }
            eğer h == karşı {
                değer += 16000;
            }
            eğer şah_sorgusu(k, şs, h) && değişim_eşik(k, h, -ay[45]) {
                değer += ay[46];
            }
            tt := tür(taş);
            eğer tt == 1 {
                eğer (piyon_alanı[sıra * 64 + hh] & h2345) != u64(0) {
                    değer += 14000;
                }
            } yoksa eğer tt == 2 {
                eğer (at_alanı[hh] & h45) != u64(0) {
                    değer += 14000;
                }
            } yoksa eğer tt == 3 {
                eğer (fil_ışını[hh] & h45) != u64(0) && (fil_saldırısı(hh, (d & ~bit(kh)) | bit(hh)) & h45) != u64(0) {
                    değer += 14000;
                }
            } yoksa eğer tt == 4 {
                eğer (kale_ışını[hh] & h5) != u64(0) && (kale_saldırısı(hh, (d & ~bit(kh)) | bit(hh)) & h5) != u64(0) {
                    değer += 14000;
                }
            }
            eğer tt >= 2 && tt <= 5 {
                küme := seç(tt == 5, th_k, seç(tt == 4, th_h, th_p));
                pay := değişim_bedeli[tt] * 48;
                eğer (küme & bit(kh)) != u64(0) {
                    değer += pay;
                }
                eğer (küme & bit(hh)) != u64(0) {
                    değer -= pay;
                }
            }
        }
        l.değer[i] = i32(değer);
    }
}

işlev sıradakini_seç(l: Hamleler, i: i64): i64 {
    son := l.adet;
    eğer i + 1 >= son {
        dön i64(l.hamle[i]);
    }
    k := 511 - i;
    en0 := (i64(l.değer[i]) << 10) | k;
    en1 := en0;
    j := i + 1;
    k -= 1;
    j + 1 < son iken {
        c0 := (i64(l.değer[j]) << 10) | k;
        c1 := (i64(l.değer[j + 1]) << 10) | (k - 1);
        en0 = seç(c0 > en0, c0, en0);
        en1 = seç(c1 > en1, c1, en1);
        j += 2;
        k -= 2;
    }
    eğer j < son {
        c0 := (i64(l.değer[j]) << 10) | k;
        en0 = seç(c0 > en0, c0, en0);
    }
    en := seç(en1 > en0, en1, en0);
    eniyi := 511 -(en & 511);
    eğer eniyi != i {
        h := i64(l.hamle[i]);
        l.hamle[i] = i64(l.hamle[eniyi]);
        l.hamle[eniyi] = h;
        d := i32(l.değer[i]);
        l.değer[i] = i32(l.değer[eniyi]);
        l.değer[eniyi] = d;
        alış := i8(l.alış[i]);
        l.alış[i] = i8(l.alış[eniyi]);
        l.alış[eniyi] = alış;
    }
    dön i64(l.hamle[i]);
}

işlev sıradakini_see_dene(k: Konum, l: Hamleler, eniyi: i64, endeğer: i64): i64 {
    geçti := değişim_eşik(k, i64(l.hamle[eniyi]), -45 - ençok(0, endeğer - 1000000) / 200);
    l.alış[eniyi] = i8(seç(geçti != 0, 0, -1));
    eğer !geçti && endeğer < 90000000 {
        l.değer[eniyi] = i32(-22000 + (endeğer - 1000000) / 16);
        dön 1;
    }
    dön 0;
}

işlev sıradakini_seç_tembel(k: Konum, l: Hamleler, i: i64, yalnız_iyi: i64): i64 {
    son := l.adet;
    eğer i + 1 >= son && yalnız_iyi == 2 {
        dön i64(l.hamle[i]);
    }
    1 iken {
        k0 := 511 - i;
        en0 := (i64(l.değer[i]) << 10) | k0;
        en1 := en0;
        j := i + 1;
        k0 -= 1;
        j + 1 < son iken {
            c0 := (i64(l.değer[j]) << 10) | k0;
            c1 := (i64(l.değer[j + 1]) << 10) | (k0 - 1);
            en0 = seç(c0 > en0, c0, en0);
            en1 = seç(c1 > en1, c1, en1);
            j += 2;
            k0 -= 2;
        }
        eğer j < son {
            c0 := (i64(l.değer[j]) << 10) | k0;
            en0 = seç(c0 > en0, c0, en0);
        }
        en := seç(en1 > en0, en1, en0);
        eniyi := 511 -(en & 511);
        eğer yalnız_iyi != 2 {
            endeğer := i64(l.değer[eniyi]);
            eğer yalnız_iyi == 1 && endeğer < 0 {
                dön 0;
            }
            eğer i64(l.alış[eniyi]) > 0 && sıradakini_see_dene(k, l, eniyi, endeğer) {
                sürdür;
            }
        }
        eğer eniyi != i {
            h := i64(l.hamle[i]);
            l.hamle[i] = i64(l.hamle[eniyi]);
            l.hamle[eniyi] = h;
            d := i32(l.değer[i]);
            l.değer[i] = i32(l.değer[eniyi]);
            l.değer[eniyi] = d;
            alış := i8(l.alış[i]);
            l.alış[i] = i8(l.alış[eniyi]);
            l.alış[eniyi] = alış;
        }
        dön i64(l.hamle[i]);
    }
    dön 0;
}

işlev varyantı_yaz(a: Arayıcı, kat: i64, h: i64) {
    a.yol[kat * 128] = h;
    n := enaz(a.uzunluk[kat + 1], 126 - kat);
    yinele(i := 0; i < n; i += 1) {
        a.yol[kat * 128 + 1 + i] = a.yol[(kat + 1) * 128 + i];
    }
    a.uzunluk[kat] = n + 1;
}

işlev önbelleğe_yaz(a: Arayıcı, k: Konum, d: i64, sınır: i64, puan: i64, h: i64, değer: i64, kat: i64, pv: i64) {
    c := gör(ÖnbellekKümesi, adres_ekle(ortak_bellek, i64(çarp_yüksek_u64(k.anahtar, u64(bellek_kümesi))) * boyut(ÖnbellekKümesi)));
    kısa := u32(k.anahtar & u64(0xffffffff));
    yeninesil := bellek_nesli & 255;
    tab := adres(c.kayıt);
    eş_yer := -1;
    boş_yer := -1;
    ew0 := u64(0);
    ex1 := u64(0);
    t_deep := 0;
    deep_skor := SONSUZ;
    dx0 := u64(0);
    dx1 := u64(0);
    t_rec := 2;
    rec_skor := SONSUZ;
    yinele(i := 0; i < 4; i += 1) {
        p := adres_ekle(tab, i * 16);
        x0 := u64(atomik_oku(p));
        x1 := u64(atomik_oku(adres_ekle(p, 8)));
        w0 := x0 ^ x1;
        rb := i64((x1 >> u64(24)) & u64(0xff));
        eğer (rb & 3) == 0 {
            eğer boş_yer < 0 {
                boş_yer = i;
            }
            sürdür;
        }
        eğer u32(w0 & u64(0xffffffff)) == kısa && ((x1 >> u64(40)) & u64(0xffffff)) == önbellek_tag(k.anahtar, w0 >> u64(32)) {
            eş_yer = i;
            ew0 = w0;
            ex1 = x1;
            kır;
        }
        rd := i64((x1 >> u64(16)) & u64(0xff));
        rn := i64((x1 >> u64(32)) & u64(0xff));
        yaş := (yeninesil - rn) & 255;
        eğer i < 2 {
            sk := rd * 3 + seç((rb & 3) == 1, 9, 0) + seç(((rb >> 2) & 1) != 0, 5, 0) - yaş * 15;
            eğer sk < deep_skor {
                deep_skor = sk;
                t_deep = i;
                dx0 = x0;
                dx1 = x1;
            }
        } yoksa {
            sk := rd - yaş * 12;
            eğer sk < rec_skor {
                rec_skor = sk;
                t_rec = i;
            }
        }
    }
    kder := enaz(255, ençok(d, 0));
    yeni_q := kder * 3 + seç(sınır == 1, 9, 0) + seç(pv != 0, 5, 0);
    hedef_yer := 0;
    aynı := eş_yer >= 0;
    eğer aynı {
        hedef_yer = eş_yer;
        eb := i64((ex1 >> u64(24)) & u64(0xff));
        ed := i64((ex1 >> u64(16)) & u64(0xff));
        en := i64((ex1 >> u64(32)) & u64(0xff));
        ep := i64(i16((ew0 >> u64(48)) & u64(0xffff)));
        eh := i64((ew0 >> u64(32)) & u64(0xffff));
        eski_q := ed * 3 + seç((eb & 3) == 1, 9, 0) + seç(((eb >> 2) & 1) != 0, 5, 0);
        pv_koruma := (eb & 3) == 1 && ((eb >> 2) & 1) != 0 && en == yeninesil && d < ed;
        mat_koruma := mutlak(ep) >= TB_KAZANÇ - AZAMİ_KAT && mutlak(puan) < TB_KAZANÇ - AZAMİ_KAT && d < ed;
        eğer mat_koruma || (en == yeninesil && sınır != 1 && (yeni_q + 6 < eski_q || pv_koruma)) {
            nw0 := seç(h != 0, (ew0 & ~u64(0xffff00000000)) | ((u64(h) & u64(0xffff)) << u64(32)), ew0);
            nt := önbellek_tag(k.anahtar, nw0 >> u64(32));
            nw1 := (ex1 & u64(0x00000000ffffffff)) | (u64(yeninesil) << u64(32)) | (nt << u64(40));
            pd := adres_ekle(tab, hedef_yer * 16);
            atomik_yaz(pd, i64(nw0 ^ nw1));
            atomik_yaz(adres_ekle(pd, 8), i64(nw1));
            dön 0;
        }
        eğer h == 0 {
            h = eh;
        }
    } yoksa eğer boş_yer >= 0 {
        hedef_yer = boş_yer;
    } yoksa eğer yeni_q >= deep_skor {
        pr := adres_ekle(tab, t_rec * 16);
        atomik_yaz(pr, i64(dx0));
        atomik_yaz(adres_ekle(pr, 8), i64(dx1));
        hedef_yer = t_deep;
    } yoksa {
        hedef_yer = t_rec;
    }
    eski_pv := seç(aynı, (i64((ex1 >> u64(24)) & u64(0xff)) >> 2) & 1, 0);
    kp := seç(puan > TB_KAZANÇ - AZAMİ_KAT, puan + kat, seç(puan < -(TB_KAZANÇ - AZAMİ_KAT), puan - kat, puan));
    kd := seç(değer == SONSUZ, 0, değer);
    kb := sınır | (seç(eski_pv != 0 || pv, 1, 0) << 2) | (seç(değer != SONSUZ, 1, 0) << 3);
    w0 := u64(kısa) | ((u64(h) & u64(0xffff)) << u64(32)) | (u64(i64(i16(kp)) & 0xffff) << u64(48));
    tg := önbellek_tag(k.anahtar, w0 >> u64(32));
    w1 := u64(i64(i16(kd)) & 0xffff) | (u64(kder & 0xff) << u64(16)) | (u64(kb & 0xff) << u64(24)) | (u64(yeninesil) << u64(32)) | (tg << u64(40));
    pd := adres_ekle(tab, hedef_yer * 16);
    atomik_yaz(pd, i64(w0 ^ w1));
    atomik_yaz(adres_ekle(pd, 8), i64(w1));
}

işlev önbellek_puanı(q: Önbellek, kat: i64): i64 {
    p := i64(q.puan);
    dön seç(p > TB_KAZANÇ - AZAMİ_KAT, p - kat, seç(p < -(TB_KAZANÇ - AZAMİ_KAT), p + kat, p));
}

işlev önbellek_puanı_elli(q: Önbellek, kat: i64, elli: i64): i64 {
    p := i64(q.puan);
    mp := mutlak(p);
    eğer mp <= TB_KAZANÇ - AZAMİ_KAT {
        dön p;
    }
    kalan := 100 - elli;
    taban := seç(mp > MAT - AZAMİ_KAT, MAT, TB_KAZANÇ);
    sonuç := seç(taban - mp > kalan, TB_KAZANÇ - AZAMİ_KAT - 1, mp - kat);
    dön seç(p > 0, sonuç, -sonuç);
}

işlev durum_yuvası(a: Arayıcı, kat: i64): adres {
    dön adres_ekle(a.durumlar, kat * DURUM_BOYU);
}

işlev durum(a: Arayıcı, kat: i64): adres {
    dön adres_oku(adres(a.durum_adres), kat);
}

işlev kat_alışlar(a: Arayıcı, k: Konum, l: Hamleler, ilk: i64, kat: i64) {
    eğer s8_att_etkin && a.durum_geçerli[kat] == u8(1) {
        taslak_alışlar_aralık_att(k, l, ilk, adres_ekle(durum(a, kat), s8_TRO));
    } yoksa {
        taslak_alışlar_aralık(k, l, ilk);
    }
}

işlev kat_sessizler(a: Arayıcı, k: Konum, l: Hamleler, ilk: i64, kat: i64) {
    eğer s8_att_etkin && a.durum_geçerli[kat] == u8(1) {
        taslak_sessizler_aralık_att(k, l, ilk, adres_ekle(durum(a, kat), s8_TRO));
    } yoksa {
        taslak_sessizler_aralık(k, l, ilk);
    }
}

işlev kat_yasallaştır_şahsız(a: Arayıcı, k: Konum, l: Hamleler, ilk: i64, atla: i64, çivililer: u64, kat: i64) {
    tm_var := a.th_anahtar[kat] == (k.anahtar | u64(1));
    yasallaştır_şahsız_aralık(k, l, ilk, atla, çivililer, tm_var, seç(tm_var, a.tehdit_mask[kat], u64(0)));
}

işlev kat_şahsız_yasal_var(a: Arayıcı, k: Konum, kat: i64): i64 {
    eğer a.th_anahtar[kat] == (k.anahtar | u64(1)) && (şah_alanı[k.şah[k.sıra]] & ~k.renkler[k.sıra] & ~a.tehdit_mask[kat]) != u64(0) {
        dön 1;
    }
    dön şahsız_yasal_var(k);
}

işlev s8_değeri_netv5(a: Arayıcı, k: Konum, d: adres, kat: i64): i64 {
    x := yerel_dizi(u8, 1024);
    indis := yerel_dizi(u16, 264);
    ek_ptr0 := yerel_dizi(u64, 128);
    ek_ptr1 := yerel_dizi(u64, 128);
    pw := yerel_dizi(u64, 6);
    pb := yerel_dizi(u64, 6);
    z := yerel_dizi(i32, 32);
    h1 := yerel_dizi(u8, 64);
    h2 := yerel_dizi(u8, 32);
    bk_b := s8_BK;
    ctx := s8_ctx;
    h := s8_ph;
    rk := s8_RK;
    att := adres_ekle(d, s8_TRO);
    wp := k.bit_tahtası[1];
    bp := k.bit_tahtası[7];
    p0 := ((wp << u64(7)) & u64(0x7f7f7f7f7f7f7f7f)) | ((wp << u64(9)) & u64(0xfefefefefefefefe));
    p1 := ((bp >> u64(9)) & u64(0x7f7f7f7f7f7f7f7f)) | ((bp >> u64(7)) & u64(0xfefefefefefefefe));
    mn0 := k.bit_tahtası[2] | k.bit_tahtası[3];
    r0b := k.bit_tahtası[4];
    q0b := k.bit_tahtası[5];
    hf0 := p0 | s8_saldırı_birleştir(att, mn0);
    kl0 := hf0 | s8_saldırı_birleştir(att, r0b);
    a0m := kl0 | s8_saldırı_birleştir(att, q0b) | şah_alanı[k.şah[0]];
    mn1 := k.bit_tahtası[8] | k.bit_tahtası[9];
    r1b := k.bit_tahtası[10];
    q1b := k.bit_tahtası[11];
    hf1 := p1 | s8_saldırı_birleştir(att, mn1);
    kl1 := hf1 | s8_saldırı_birleştir(att, r1b);
    a1m := kl1 | s8_saldırı_birleştir(att, q1b) | şah_alanı[k.şah[1]];
    p0s := k.sıra;
    p1s := 1 - p0s;
    eğer p0s == 0 {
        a.th_piyon[kat] = p1;
        a.th_hafif[kat] = hf1;
        a.th_kale[kat] = kl1;
        a.tehdit_mask[kat] = a1m;
    } yoksa {
        a.th_piyon[kat] = p0;
        a.th_hafif[kat] = hf0;
        a.th_kale[kat] = kl0;
        a.tehdit_mask[kat] = a0m;
    }
    a.th_anahtar[kat] = k.anahtar | u64(1);
    g01 := ((mn0 & p1) | (r0b & hf1) | (q0b & kl1)) | ((mn1 & p0) | (r1b & hf0) | (q1b & kl0));
    g23 := ((k.renkler[0] & ~k.bit_tahtası[6]) & a1m & ~a0m) | ((k.renkler[1] & ~k.bit_tahtası[12]) & a0m & ~a1m);
    as0 := g01 & k.renkler[0];
    as1 := g01 & k.renkler[1];
    gd0 := seç((as0 &(r0b | q0b)) != u64(0), 2, seç((as0 | (g23 & k.renkler[0])) != u64(0), 1, 0));
    gd1 := seç((as1 &(r1b | q1b)) != u64(0), 2, seç((as1 | (g23 & k.renkler[1])) != u64(0), 1, 0));
    a.gerilim[kat] = u8(seç(p0s == 0, gd0 | (gd1 << 2), gd1 | (gd0 << 2)));
    a.gerilim_ana[kat] = k.anahtar | u64(1);
    a0 := adres_ekle(d, p0s * bk_b);
    a1 := adres_ekle(d, p1s * bk_b);
    x0 := adres(x);
    x1 := adres_ekle(x0, 512);
    tab := adres(s8_indis_tablo);
    çev0 := (p0s * 56) ^ (i64(i32_oku(a0, ctx)) & 7);
    çev1 := (p1s * 56) ^ (i64(i32_oku(a1, ctx)) & 7);
    iki_hat := !s8_tek_hat;
    dört_hat := rk > 128;
    ne := 0;
    eğer (g01 | g23) != u64(0) {
        hb0 := adres_ekle(ağ, s8_REL + s8_HB * rk);
        pt0 := p0s * 16;
        pt1 := p1s * 16;
        rk2 := rk * 2;
        bb := g01;
        bb != u64(0) iken {
            s := ilk_bit(i64(bb));
            bb &= bb - u64(1);
            t := i64(k.tahta[s]);
            w0 := adres_ekle(hb0, (tr_s_t[pt0 + t] + (s ^ çev0)) * rk2);
            w1 := adres_ekle(hb0, (tr_s_t[pt1 + t] + (s ^ çev1)) * rk2);
            öngetir(w0);
            öngetir(w1);
            eğer iki_hat {
                öngetir(adres_ekle(w0, 64));
                öngetir(adres_ekle(w1, 64));
            }
            eğer dört_hat {
                öngetir(adres_ekle(w0, 128));
                öngetir(adres_ekle(w1, 128));
            }
            adres_yaz(adres(ek_ptr0), ne, w0);
            adres_yaz(adres(ek_ptr1), ne, w1);
            ne += 1;
        }
        hb1 := adres_ekle(hb0, rk);
        bb = g23;
        bb != u64(0) iken {
            s := ilk_bit(i64(bb));
            bb &= bb - u64(1);
            t := i64(k.tahta[s]);
            w0 := adres_ekle(hb1, (tr_s_t[pt0 + t] + (s ^ çev0)) * rk2);
            w1 := adres_ekle(hb1, (tr_s_t[pt1 + t] + (s ^ çev1)) * rk2);
            öngetir(w0);
            öngetir(w1);
            eğer iki_hat {
                öngetir(adres_ekle(w0, 64));
                öngetir(adres_ekle(w1, 64));
            }
            eğer dört_hat {
                öngetir(adres_ekle(w0, 128));
                öngetir(adres_ekle(w1, 128));
            }
            adres_yaz(adres(ek_ptr0), ne, w0);
            adres_yaz(adres(ek_ptr1), ne, w1);
            ne += 1;
        }
    }
    eğer s8_piyon_yapı {
        s8_piyon_bayrakları(wp, bp, dolu(k), adres(pw), adres(pb));
        hb5 := adres_ekle(ağ, s8_REL + s8_HB5 * rk);
        yinele(f := 0; f < 6; f += 1) {
            bb := pw[f] & u64(0x00ffffffffffff00);
            bb != u64(0) iken {
                s := ilk_bit(i64(bb));
                bb &= bb - u64(1);
                w0 := adres_ekle(hb5, ((p0s * 48 + ((s ^ çev0) - 8)) * 6 + f) * rk);
                w1 := adres_ekle(hb5, ((p1s * 48 + ((s ^ çev1) - 8)) * 6 + f) * rk);
                öngetir(w0);
                öngetir(w1);
                eğer iki_hat {
                    öngetir(adres_ekle(w0, 64));
                    öngetir(adres_ekle(w1, 64));
                }
                eğer dört_hat {
                    öngetir(adres_ekle(w0, 128));
                    öngetir(adres_ekle(w1, 128));
                }
                adres_yaz(adres(ek_ptr0), ne, w0);
                adres_yaz(adres(ek_ptr1), ne, w1);
                ne += 1;
            }
            bb = pb[f] & u64(0x00ffffffffffff00);
            bb != u64(0) iken {
                s := ilk_bit(i64(bb));
                bb &= bb - u64(1);
                w0 := adres_ekle(hb5, ((p1s * 48 + ((s ^ çev0) - 8)) * 6 + f) * rk);
                w1 := adres_ekle(hb5, ((p0s * 48 + ((s ^ çev1) - 8)) * 6 + f) * rk);
                öngetir(w0);
                öngetir(w1);
                eğer iki_hat {
                    öngetir(adres_ekle(w0, 64));
                    öngetir(adres_ekle(w1, 64));
                }
                eğer dört_hat {
                    öngetir(adres_ekle(w0, 128));
                    öngetir(adres_ekle(w1, 128));
                }
                adres_yaz(adres(ek_ptr0), ne, w0);
                adres_yaz(adres(ek_ptr1), ne, w1);
                ne += 1;
            }
        }
    }
    pc := enaz(7, (bit_say(i64(dolu(k))) - 1) >> 2);
    bk := seç(s8_yığın == 32, (seç(seç(p0s == 0, q0b, q1b) != u64(0), 2, 0) | seç(seç(p0s == 0, q1b, q0b) != u64(0), 1, 0)) * 8 + pc, pc);
    sk := s8_son_kova(k, bk);
    adet := 0;
    adet = çarp_kırp_indis4_i16_u8(adres_ekle(x0, h), adres_ekle(a0, h * 4), adres_ekle(a0, (512 + h) * 2), 512 - h, adres(indis), tab, h >> 2);
    adet += çarp_kırp_indis4_i16_u8(adres_ekle(x1, h), adres_ekle(a1, h * 4), adres_ekle(a1, (512 + h) * 2), 512 - h, adres_ekle(adres(indis), adet * 2), tab, (512 + h) >> 2);
    eğer ne != 0 {
        adet += satır_çarp_kırp_indis4_i8_i16_u8(x0, a0, h, adres_ekle(adres(indis), adet * 2), tab, 0, adres(ek_ptr0), ne);
        adet += satır_çarp_kırp_indis4_i8_i16_u8(x1, a1, h, adres_ekle(adres(indis), adet * 2), tab, 128, adres(ek_ptr1), ne);
    } yoksa {
        adet += çarp_kırp_indis4_i16_u8(x0, a0, adres_ekle(a0, h * 2), h, adres_ekle(adres(indis), adet * 2), tab, 0);
        adet += çarp_kırp_indis4_i16_u8(x1, a1, adres_ekle(a1, h * 2), h, adres_ekle(adres(indis), adet * 2), tab, 128);
    }
    eğer T_ÖNPAKET_AVX2 && s8_çift_etkin {
        seyrek_karma_indis_u8_i8_i32(adres(z), x0, adres_ekle(adres(s8_karma_ptr), bk * 2048), adres_ekle(ağ, s8_B1 + bk * 128), 1024, 32, adres(indis), adet);
        kırp_çift_i32_u8(adres(h1), adres(z), 32, 6);
        yoğun_çift_u8_i16_i32(adres(z), adres(h1), adres_ekle(adres(s8_w2ç), sk * 2048), adres_ekle(ağ, s8_B2 + sk * 64), 64, 16);
        kırp_çift_i32_u8(adres(h2), adres(z), 16, 6);
    } yoksa {
        seyrek_blok_indis_u8_i8_i32(adres(z), x0, adres_ekle(adres(s8_w1g), bk * 32768), adres_ekle(ağ, s8_B1 + bk * 128), 1024, 32, adres(indis), adet);
        kırp_çift_i32_u8(adres(h1), adres(z), 32, 6);
        eğer kn_blok_etkin {
            yoğun_blok_u8_i8_i32(adres(z), adres(h1), adres_ekle(adres(s8_w2p), sk * 1024), adres_ekle(adres(s8_b2p), sk * 64), 64, 16);
            kırp_çift_i32_u8(adres(h2), adres(z), 16, 6);
        } yoksa {
            kn_baş(adres(h2), adres(h1), adres_ekle(ağ, s8_W2 + sk * 1024), adres_ekle(ağ, s8_B2 + sk * 64), 64, 16);
        }
    }
    zv := i64(nokta_u8_i8_i32(adres(h2), adres_ekle(ağ, s8_WO + sk * 32), 32)) + i64(i32_oku(adres_ekle(ağ, s8_BO), sk)) + 32 * (i64(i32_oku(a0, 512 + bk)) - i64(i32_oku(a1, 512 + bk)));
    cp := enaz(24000, ençok(-24000, zv * 400 / (255 * 64)));
    dön enaz(24000, ençok(-24000, cp * 570 / 400));
}

işlev değerlendir_zincir(a: Arayıcı, kat: i64, q: i64) {
    k := a.konum;
    q < kat && a.izler[q].adet == 0 iken {
        adres_yaz(adres(a.durum_adres), q + 1, durum(a, q));
        a.durum_geçerli[q + 1] = u8(1);
        q += 1;
    }
    eğer q == kat {
        dön 0;
    }
    eğer q + 1 == kat {
        y := durum_yuvası(a, kat);
        adres_yaz(adres(a.durum_adres), kat, y);
        ağ_güncelle_arama(y, durum(a, q), a.izler[q], a, adres(k.tahta), adres(k.bit_tahtası));
        a.durum_geçerli[kat] = u8(1);
        dön 0;
    }
    eğer a.durum_geçerli[kat - 1] == u8(0) && s8_att_etkin {
        gm := yerel(İz);
        gm.adet = 0;
        sığdı := 1;
        yinele(m := q; m < kat; m += 1) {
            g := a.izler[m];
            yinele(i := 0; i < g.adet; i += 1) {
                sq := g.kare[i];
                ep := g.taş[i];
                yp := g.yeni[i];
                bul := -1;
                yinele(j := 0; j < gm.adet; j += 1) {
                    eğer gm.kare[j] == sq {
                        bul = j;
                        kır;
                    }
                }
                eğer bul >= 0 {
                    eğer gm.taş[bul] == yp {
                        gm.adet -= 1;
                        eğer bul < gm.adet {
                            gm.kare[bul] = gm.kare[gm.adet];
                            gm.taş[bul] = gm.taş[gm.adet];
                            gm.yeni[bul] = gm.yeni[gm.adet];
                        }
                    } yoksa {
                        gm.yeni[bul] = yp;
                    }
                } yoksa eğer gm.adet < 4 {
                    gm.kare[gm.adet] = sq;
                    gm.taş[gm.adet] = ep;
                    gm.yeni[gm.adet] = yp;
                    gm.adet += 1;
                } yoksa {
                    sığdı = 0;
                    kır;
                }
            }
            eğer !sığdı {
                kır;
            }
        }
        eğer sığdı {
            a.durum_geçerli[kat - 1] = u8(2);
            eğer gm.adet == 0 {
                adres_yaz(adres(a.durum_adres), kat, durum(a, q));
            } yoksa {
                gm.dolu = dolu(k);
                gm.şah[0] = u8(k.şah[0]);
                gm.şah[1] = u8(k.şah[1]);
                y := durum_yuvası(a, kat);
                adres_yaz(adres(a.durum_adres), kat, y);
                ağ_güncelle_arama(y, durum(a, q), gm, a, adres(k.tahta), adres(k.bit_tahtası));
            }
            a.durum_geçerli[kat] = u8(1);
            dön 0;
        }
    }
    tb := yerel_dizi(u8, 64);
    bbb := yerel_dizi(u64, 13);
    bellek_kopyala(adres(tb), adres(k.tahta), 64);
    bellek_kopyala(adres(bbb), adres(k.bit_tahtası), 104);
    yinele(m := kat - 1; m > q; m -= 1) {
        gm := a.izler[m];
        yinele(i := gm.adet - 1; i >= 0; i -= 1) {
            sq := i64(gm.kare[i]);
            yp := i64(gm.yeni[i]);
            ep := i64(gm.taş[i]);
            tb[sq] = u8(ep);
            b := bit(sq);
            eğer yp != 0 {
                bbb[yp] ^= b;
            }
            eğer ep != 0 {
                bbb[ep] ^= b;
            }
        }
    }
    q < kat iken {
        eğer a.izler[q].adet == 0 {
            adres_yaz(adres(a.durum_adres), q + 1, durum(a, q));
        } yoksa {
            y := durum_yuvası(a, q + 1);
            adres_yaz(adres(a.durum_adres), q + 1, y);
            eğer q + 1 == kat {
                ağ_güncelle_arama(y, durum(a, q), a.izler[q], a, adres(k.tahta), adres(k.bit_tahtası));
            } yoksa {
                ağ_güncelle_arama(y, durum(a, q), a.izler[q], a, adres(tb), adres(bbb));
            }
        }
        a.durum_geçerli[q + 1] = u8(1);
        q += 1;
        eğer q < kat {
            gn := a.izler[q];
            yinele(i := 0; i < gn.adet; i += 1) {
                sq := i64(gn.kare[i]);
                ep := i64(gn.taş[i]);
                yp := i64(gn.yeni[i]);
                tb[sq] = u8(yp);
                b := bit(sq);
                eğer ep != 0 {
                    bbb[ep] ^= b;
                }
                eğer yp != 0 {
                    bbb[yp] ^= b;
                }
            }
        }
    }
}

işlev değerlendir(a: Arayıcı, kat: i64): i64 {
    yer: adres := 0;
    idx := 0;
    k := a.konum;
    damga := 0;
    tag := 0;
    eğer a.değer_belleği != 0 {
        idx = i64(k.anahtar & u64(DEĞER_YUVA - 1));
        damga = değer_nesli * 4 + k.sıra + 1;
        tag = i64(((k.anahtar >> u64(56)) ^ u64(damga)) & u64(255)) | 1;
        yer = adres_ekle(a.değer_belleği, ((DEĞER_YUVA + 63) & ~63) + idx * boyut(DeğerYuva));
        eğer i64(bayt_oku(a.değer_belleği, idx)) == tag {
            e := gör(DeğerYuva, yer);
            eğer i64(e.damga) == damga {
                fil := k.bit_tahtası[3] | k.bit_tahtası[9];
                vezir := k.bit_tahtası[5] | k.bit_tahtası[11];
                şah := k.bit_tahtası[6] | k.bit_tahtası[12];
                eğer e.tahta[0] == k.renkler[1] && e.tahta[1] == (k.bit_tahtası[1] | k.bit_tahtası[7] | fil | vezir) && e.tahta[2] == (k.bit_tahtası[2] | k.bit_tahtası[8] | fil | şah) && e.tahta[3] == (k.bit_tahtası[4] | k.bit_tahtası[10] | vezir | şah) {
                    a.gerilim[kat] = e.gerilim;
                    a.gerilim_ana[kat] = k.anahtar | u64(1);
                    dön i64(e.puan);
                }
            }
        }
    }
    q := kat;
    a.durum_geçerli[q] != u8(1) iken {
        q -= 1;
    }
    eğer q + 1 == kat {
        eğer a.izler[q].adet == 0 {
            adres_yaz(adres(a.durum_adres), kat, durum(a, q));
        } yoksa {
            y := durum_yuvası(a, kat);
            adres_yaz(adres(a.durum_adres), kat, y);
            eğer s8_netv5_hızlı {
                s8_güncelle_netv5(y, durum(a, q), a.izler[q], a.yenileme, adres(k.tahta), adres(k.bit_tahtası));
            } yoksa {
                ağ_güncelle(y, durum(a, q), a.izler[q], adres(k.tahta));
            }
        }
        a.durum_geçerli[kat] = u8(1);
    } yoksa eğer q < kat {
        değerlendir_zincir(a, kat, q);
    }
    puan := seç(s8_netv5_değer, s8_değeri_netv5(a, k, durum(a, kat), kat), arama_ağ_değeri(k, durum(a, kat)));
    eğer yer != 0 {
        fil := k.bit_tahtası[3] | k.bit_tahtası[9];
        vezir := k.bit_tahtası[5] | k.bit_tahtası[11];
        şah := k.bit_tahtası[6] | k.bit_tahtası[12];
        e := gör(DeğerYuva, yer);
        e.tahta[0] = k.renkler[1];
        e.tahta[1] = k.bit_tahtası[1] | k.bit_tahtası[7] | fil | vezir;
        e.tahta[2] = k.bit_tahtası[2] | k.bit_tahtası[8] | fil | şah;
        e.tahta[3] = k.bit_tahtası[4] | k.bit_tahtası[10] | vezir | şah;
        e.damga = i32(damga);
        e.puan = i32(puan);
        e.gerilim = seç(a.gerilim_ana[kat] == (k.anahtar | u64(1)), a.gerilim[kat], u8(0));
        bayt_yaz(a.değer_belleği, idx, tag);
    }
    dön puan;
}

işlev kat_tehditte(a: Arayıcı, k: Konum, kat: i64): i64 {
    üst := (k.anahtar & ~u64(3)) | u64(2);
    v := a.şah_önbellek[kat] ^ üst;
    eğer v <= u64(1) {
        dön i64(v);
    }
    t := şah_tehditte(k);
    a.şah_önbellek[kat] = üst | u64(t);
    dön t;
}

işlev hamle_yap_sessiz(a: Arayıcı, k: Konum, h: i64, g: İz, kat: i64) {
    a.taş_izi[kat + 1] = i64(k.tahta[kaynak(h)]);
    a.önceki_av[kat + 1] = alınan_taş(k, h);
    a.önceki[kat + 1] = h;
    ilerle(k, h, g);
    eğer a.değer_belleği != 0 {
        öngetir(adres_ekle(a.değer_belleği, i64(k.anahtar & u64(DEĞER_YUVA - 1))));
    }
    a.durum_geçerli[kat + 1] = u8(0);
    a.şah_önbellek[kat + 1] = u64(0);
    a.th_anahtar[kat + 1] = u64(0);
}

işlev hamle_yap(a: Arayıcı, k: Konum, h: i64, g: İz, kat: i64) {
    a.taş_izi[kat + 1] = i64(k.tahta[kaynak(h)]);
    a.önceki_av[kat + 1] = alınan_taş(k, h);
    a.önceki[kat + 1] = h;
    ilerle(k, h, g);
    eğer a.değer_belleği != 0 {
        öngetir(adres_ekle(a.değer_belleği, i64(k.anahtar & u64(DEĞER_YUVA - 1))));
    }
    eğer a.sürek != 0 {
        öngetir(adres_ekle(adres(gör(Sürek, a.sürek).piyon), piyon_yeri(k) * 2));
    }
    a.durum_geçerli[kat + 1] = u8(0);
    a.şah_önbellek[kat + 1] = u64(0);
    a.th_anahtar[kat + 1] = u64(0);
}

işlev sessiz_ara(a: Arayıcı, alfa: i64, beta: i64, kat: i64): i64 {
    a.uzunluk[kat] = 0;
    eğer !düğüm_al(a) {
        dön 0;
    }
    eğer kat > a.seçilen_derinlik {
        a.seçilen_derinlik = kat;
    }
    alfa = ençok(alfa, -MAT + kat);
    beta = enaz(beta, MAT - kat - 1);
    eğer alfa >= beta {
        dön alfa;
    }
    k := a.konum;
    tehdit := kat_tehditte(a, k, kat);
    pv := beta - alfa > 1;
    eğer kat >= AZAMİ_KAT - 2 {
        dön seç(tehdit, 0, değerlendir(a, kat));
    }
    beraber := arama_beraberliği(a, k);
    bp := beraber_puanı(a, kat);
    eğer !tehdit && beraber {
        dön bp;
    }
    eğer budama && kat > 0 && !beraber && k.elli >= 3 && k.iz_sayısı - 4 >= k.dönüşsüz && k.geçer < 0 && alfa < bp && (bp >= beta || alfa < bp - 1) && yakın_tekrar(a, k, tehdit) {
        eğer bp >= beta {
            dön bp;
        }
        alfa = bp - 1;
    }
    q := yerel(Önbellek);
    eş := önbellekten_oku(k, q);
    tt_puan := seç(eş, seç(budama, önbellek_puanı_elli(q, kat, k.elli), önbellek_puanı(q, kat)), 0);
    tt_pv := pv || (eş && q.pv != 0);
    eğer !pv && eş && !beraber {
        eğer q.sınır == 1 || (q.sınır == 2 && tt_puan >= beta) || (q.sınır == 3 && tt_puan <= alfa) {
            dön tt_puan;
        }
    }
    öz := SONSUZ;
    eniyi := -SONSUZ;
    ham := SONSUZ;
    eğer !tehdit {
        öz = seç(eş && q.değeri_var != 0, i64(q.değer), değerlendir(a, kat));
        ham = öz;
        öz = düzelt(a, k, öz, kat);
        eğer budama && k.elli > 20 && mutlak(öz) < 24000 {
            el := k.elli - 20;
            öz = öz * (16000 - el * el) / 16000;
        }
        eniyi = öz;
        eğer eş && mutlak(tt_puan) < TB_KAZANÇ - AZAMİ_KAT && (q.sınır == 1 || (q.sınır == 2 && tt_puan > eniyi) || (q.sınır == 3 && tt_puan < eniyi)) {
            eniyi = tt_puan;
        }
        eğer eniyi >= beta {
            eğer !kat_şahsız_yasal_var(a, k, kat) {
                dön 0;
            }
            eğer budama && mutlak(eniyi) < 24000 && mutlak(beta) < 24000 {
                eniyi = (eniyi + beta) / 2;
            }
            dön eniyi;
        }
        eğer eniyi > alfa {
            alfa = eniyi;
        }
    }
    a.özdeğer[kat] = i32(öz);
    a.özgeçerli[kat] = u8(!tehdit);
    l := kat_listesi(a, kat);
    şs := liste_şs(l);
    şs.hazır = 0;
    öneri := seç(eş && (tehdit || alınan_taş(k, q.hamle) != 0 || hamle_türü(q.hamle) >= 4), q.hamle, 0);
    q_önden := 0;
    eğer tehdit {
        q_önden = öneri != 0 && tek_hamle_yasal(k, öneri, 1);
        eğer q_önden {
            l.adet = 1;
            l.hamle[0] = öneri;
            l.değer[0] = i32(100000000);
            l.alış[0] = i8(0);
            l.tehdit = 1;
        } yoksa {
            yasal_hamleler(k, l);
            eğer l.adet == 0 {
                dön - MAT + kat;
            }
            sırala(a, l, öneri, kat, 0);
        }
        eğer beraber {
            dön bp;
        }
    } yoksa {
        q_önden = öneri != 0 && tek_hamle_yasal(k, öneri, 0);
        eğer q_önden {
            av0 := alınan_taş(k, öneri);
            ht0 := hamle_türü(öneri);
            taş0 := i64(k.tahta[kaynak(öneri)]);
            l.adet = 1;
            l.hamle[0] = öneri;
            l.değer[0] = i32(100000000);
            l.alış[0] = i8(seç(av0 != 0 && ht0 < 4 && değişim_bedeli[av0] < değişim_bedeli[tür(taş0)], 1, 0));
            l.tehdit = 0;
        } yoksa {
            kat_alışlar(a, k, l, 0, kat);
            kat_yasallaştır_şahsız(a, k, l, 0, 0, şahsız_çivililer(k), kat);
            eğer l.adet == 0 && !kat_şahsız_yasal_var(a, k, kat) {
                dön 0;
            }
            sırala_alış(a, l, 0, 0);
        }
    }
    g := a.izler[kat];
    eniyi_hamle := 0;
    sayı := 0;
    önceki_hedef := seç(a.önceki[kat] != 0, hedef(a.önceki[kat]), -1);
    yinele(i := 0; i < l.adet || q_önden; i += 1) {
        eğer q_önden && i == 1 {
            q_önden = 0;
            eğer tehdit {
                yasal_hamleler(k, l);
                yinele(j := 0; j < l.adet; j += 1) {
                    eğer i64(l.hamle[j]) == öneri {
                        x := i64(l.hamle[0]);
                        l.hamle[0] = öneri;
                        l.hamle[j] = x;
                        kır;
                    }
                }
                sırala(a, l, öneri, kat, 1);
            } yoksa {
                kat_alışlar(a, k, l, 0, kat);
                kat_yasallaştır_şahsız(a, k, l, 0, 0, şahsız_çivililer(k), kat);
                yinele(j := 0; j < l.adet; j += 1) {
                    eğer i64(l.hamle[j]) == öneri {
                        x := i64(l.hamle[0]);
                        l.hamle[0] = öneri;
                        l.hamle[j] = x;
                        kır;
                    }
                }
                sırala_alış(a, l, 0, 1);
            }
        }
        eğer i >= l.adet {
            kır;
        }
        h := sıradakini_seç_tembel(k, l, i, !tehdit && budama);
        eğer h == 0 {
            kır;
        }
        av := alınan_taş(k, h);
        ht := hamle_türü(h);
        eğer eniyi > -29000 && budama {
            eğer tehdit {
                eğer av == 0 && ht < 4 {
                    eğer sayı >= 1 {
                        a.budadı[0] += 1;
                        sürdür;
                    }
                    sayı += 1;
                }
            } yoksa {
                sayı += 1;
                şv_q := şah_sorgusu(k, şs, h);
                eğer !şv_q && ht < 4 && hedef(h) != önceki_hedef {
                    eğer sayı > seç(alfa - öz > ay[47], 3, 2) {
                        a.budadı[0] += 1;
                        sürdür;
                    }
                    sınır := öz + değişim_bedeli[av] * 12 / 5 + ay[34];
                    eğer sınır <= alfa {
                        eğer eniyi < sınır {
                            eniyi = sınır;
                        }
                        a.budadı[0] += 1;
                        sürdür;
                    }
                    q_eşik := (alfa - öz - ay[34]) * 5 / 12;
                    eğer q_eşik > 0 && !değişim_eşik(k, h, q_eşik) {
                        yn := enaz(alfa, öz + ay[34]);
                        eğer eniyi < yn {
                            eniyi = yn;
                        }
                        a.budadı[0] += 1;
                        sürdür;
                    }
                }
                eğer i64(l.alış[i]) < 0 {
                    a.budadı[0] += 1;
                    sürdür;
                }
            }
        }
        kh := kaynak(h);
        hh := hedef(h);
        tt := tür(i64(k.tahta[kh]));
        hamle_yap_sessiz(a, k, h, g, kat);
        eğer ht == 0 && şs.hazır && !şs.özel {
            şv := (şs.hedef[tt] & bit(hh)) != u64(0) || ((şs.açan & bit(kh)) != u64(0) && (aynı_hat[şs.şah * 64 + kh] & bit(hh)) == u64(0));
            a.şah_önbellek[kat + 1] = (k.anahtar & ~u64(3)) | u64(2 | şv);
        }
        puan := -sessiz_ara(a, -beta, -alfa, kat + 1);
        geri(k, g);
        eğer atomik_oku(&dur) {
            dön 0;
        }
        eğer puan > eniyi {
            eniyi = puan;
            eğer puan > alfa {
                eniyi_hamle = h;
                eğer puan >= beta {
                    eğer pv || mutlak(puan) >= MAT - AZAMİ_KAT {
                        varyantı_yaz(a, kat, h);
                    }
                    kır;
                }
                alfa = puan;
                varyantı_yaz(a, kat, h);
            }
        }
    }
    eğer budama && eniyi > beta && mutlak(eniyi) < 24000 && mutlak(beta) < 24000 {
        eniyi = (eniyi + beta) / 2;
    }
    eğer budama && !tehdit && k.elli <= 24 && mutlak(eniyi) < TB_KAZANÇ - AZAMİ_KAT && !(eniyi_hamle != 0 && (alınan_taş(k, eniyi_hamle) != 0 || hamle_türü(eniyi_hamle) >= 4)) && !(eniyi >= beta && eniyi <= öz) && !(eniyi_hamle == 0 && eniyi >= öz) {
        düzeltme_yaz(a, k, eniyi - öz, 1, kat);
    }
    önbelleğe_yaz(a, k, 0, seç(eniyi >= beta, 2, 3), eniyi, eniyi_hamle, ham, kat, tt_pv);
    dön eniyi;
}

işlev ara_probcut(a: Arayıcı, beta: i64, pc_beta: i64, öz: i64, ham: i64, öneri: i64, pak: i64): i64 {
    kat := pak & 255;
    derinlik := (pak >> 8) & 255;
    kesen := (pak >> 16) & 1;
    tt_alış := (pak >> 17) & 1;
    tt_pv := (pak >> 18) & 1;
    gelişen := (pak >> 19) & 1;
    k := a.konum;
    pc_d := ençok(0, derinlik - 4 - seç(derinlik >= 14, 1, 0) + seç(!gelişen && !kesen, 1, 0));
    pl := kat_listesi(a, kat);
    pg := a.izler[kat];
    pc_eşik := (pc_beta - öz) * 5 / 12;
    pc_önden := tt_alış && tek_hamle_yasal(k, öneri, 0);
    eğer pc_önden {
        pl.adet = 1;
        pl.hamle[0] = öneri;
        pl.değer[0] = i32(100000000);
        pl.alış[0] = i8(0);
    } yoksa {
        kat_alışlar(a, k, pl, 0, kat);
        kat_yasallaştır_şahsız(a, k, pl, 0, 0, şahsız_çivililer(k), kat);
        sırala_alış(a, pl, 0, 0);
    }
    yinele(i := 0; i < pl.adet || pc_önden; i += 1) {
        eğer pc_önden && i == 1 {
            pc_önden = 0;
            kat_alışlar(a, k, pl, 0, kat);
            kat_yasallaştır_şahsız(a, k, pl, 0, 0, şahsız_çivililer(k), kat);
            yinele(j := 0; j < pl.adet; j += 1) {
                eğer i64(pl.hamle[j]) == öneri {
                    x := i64(pl.hamle[0]);
                    pl.hamle[0] = öneri;
                    pl.hamle[j] = x;
                    kır;
                }
            }
            sırala_alış(a, pl, 0, 1);
        }
        eğer i >= pl.adet {
            kır;
        }
        h := sıradakini_seç_tembel(k, pl, i, 0);
        eğer !değişim_eşik(k, h, pc_eşik) {
            sürdür;
        }
        hamle_yap(a, k, h, pg, kat);
        puan := -sessiz_ara(a, -pc_beta, -pc_beta + 1, kat + 1);
        eğer puan >= pc_beta && pc_d > 0 && !atomik_oku(&dur) {
            puan = -ara(a, pc_d, -pc_beta, -pc_beta + 1, kat + 1, !kesen);
        }
        geri(k, pg);
        a.uzunluk[kat] = 0;
        eğer atomik_oku(&dur) {
            dön 0;
        }
        eğer puan >= pc_beta {
            önbelleğe_yaz(a, k, ençok(1, pc_d), 2, puan, h, ham, kat, tt_pv);
            a.budadı[7] += 1;
            dön seç(mutlak(puan) < 24000, beta + (puan - pc_beta) * 9 / 10, puan);
        }
    }
    dön SONSUZ;
}

işlev ara_tt_kes(a: Arayıcı, k: Konum, kat: i64, derinlik: i64, beta: i64, öneri: i64, tehdit: i64, tt_puan: i64): i64 {
    eğer tt_puan >= beta {
        eğer öneri != 0 && alınan_taş(k, öneri) == 0 && hamle_türü(öneri) < 4 && tek_hamle_yasal(k, öneri, tehdit) {
            tt_öd := enaz(1050, derinlik * 95 + 65);
            tt_t := i64(k.tahta[kaynak(öneri)]);
            eğer a.th_anahtar[kat] != (k.anahtar | u64(1)) {
                tehdit_doldur(a, k, kat);
            }
            geçmiş_yaz_tm(a, k.sıra, öneri, a.tehdit_mask[kat], tt_öd);
            sürek_yaz(a, kat, tt_t, hedef(öneri), tt_öd / 2);
            piyon_yaz(a, k, tt_t, hedef(öneri), tt_öd / 2);
        }
        eğer kat >= 2 && a.önceki[kat] != 0 && a.önceki_av[kat] == 0 && hamle_türü(a.önceki[kat]) < 4 {
            dno := i64(a.deneme_no[kat - 1]);
            eğer dno >= 1 && dno <= enaz(4, derinlik) {
                sürek_yaz(a, kat - 1, a.taş_izi[kat], hedef(a.önceki[kat]), -(5 - dno) * 210);
            }
        }
    }
    dön 1;
}

işlev ara_tb(a: Arayıcı, k: Konum, kat: i64, derinlik: i64, alfa_p: adres, beta: i64, pv: i64, tt_pv: i64): i64 {
    wdl := tb_wdl(k);
    eğer wdl == 3 {
        dön SONSUZ;
    }
    atomik_ekle(&tb_isabet, 1);
    tb_puan := seç(wdl < -1, -TB_KAZANÇ + kat, seç(wdl > 1, TB_KAZANÇ - kat, 2 * wdl));
    tb_sınır := seç(wdl < -1, 3, seç(wdl > 1, 2, 1));
    alfa := i64_oku(alfa_p, 0);
    eğer tb_sınır == 1 || (tb_sınır == 2 && tb_puan >= beta) || (tb_sınır == 3 && tb_puan <= alfa) {
        önbelleğe_yaz(a, k, enaz(AZAMİ_KAT, derinlik + 8), tb_sınır, tb_puan, 0, SONSUZ, kat, tt_pv);
        dön tb_puan;
    }
    eğer pv && tb_sınır == 2 {
        i64_yaz(alfa_p, 0, ençok(alfa, tb_puan));
    }
    dön SONSUZ;
}

işlev ara_tekil(a: Arayıcı, k: Konum, beta: i64, öneri: i64, tt_puan: i64, öz: i64, düz_fark: i64, pak: i64, u_out: adres): i64 {
    kat := pak & 255;
    derinlik := (pak >> 8) & 255;
    pv := (pak >> 16) & 1;
    tt_pv := (pak >> 17) & 1;
    tt_alış := (pak >> 18) & 1;
    kesen := (pak >> 19) & 1;
    tehdit := (pak >> 20) & 1;
    sd_ara := ençok(1, (derinlik * 48) / 100);
    tekil_beta := tt_puan - derinlik * ay[10] / 70 - seç(tt_pv && !pv, derinlik * 4 / 5, 0);
    a.hariç[kat] = öneri;
    tekil := ara(a, sd_ara, tekil_beta - 1, tekil_beta, kat, kesen);
    a.hariç[kat] = 0;
    a.uzunluk[kat] = 0;
    eğer atomik_oku(&dur) {
        dön 0;
    }
    uzat := 0;
    d_ek := 0;
    eğer tekil < tekil_beta {
        s_fark := tekil_beta - tekil;
        b_pay := seç(pv, 145, -12) - seç(!tt_alış, 94, 0) - seç(kat > a.derinlik, 25, 0) - enaz(35, düz_fark / 4) - enaz(35, ençok(-35, a.tt_güven / 14));
        adim := seç(tt_alış, 95, 88) + seç(tt_pv, 52, 0);
        uzat = 1 + seç(s_fark > b_pay, 1, 0) + seç(!tt_alış && s_fark > b_pay + adim, 1, 0);
        d_ek = seç(derinlik < AZAMİ_KAT - 4, 1, 0);
    } yoksa eğer tekil >= beta && tekil < 29000 {
        pfz := enaz(3, ençok(0, (bit_say(i64(dolu(k))) - 6) / 6));
        a.tg_faz[pfz] = ençok(-500, a.tg_faz[pfz] * 27 / 32 - 40);
        a.tt_güven = ençok(-500, a.tt_güven * 27 / 32 - 40);
        eğer !tehdit && k.elli <= 24 && tekil > öz {
            düzeltme_yaz(a, k, tekil - öz, sd_ara, kat);
        }
        a.budadı[3] += 1;
        dön (tekil * 3 + beta * 2) / 5;
    } yoksa eğer tt_puan >= beta {
        uzat = -enaz(4, ençok(2, (derinlik + 1) / 3));
    } yoksa eğer kesen {
        uzat = -enaz(4, ençok(2, (derinlik + 3) / 4));
    }
    i64_yaz(u_out, 0, uzat);
    i64_yaz(u_out, 1, d_ek);
    dön SONSUZ;
}

işlev ara_av_kur(a: Arayıcı, k: Konum, kat: i64, av_t: adres) {
    asü := gör(Sürek, a.sürek);
    asf := adres(asü.sıfır);
    u64_yaz(av_t, 0, adres_bitleri(adres_ekle(adres(asü.piyon), piyon_yeri(k) * 2)));
    asy1 := sürek_yeri(a, kat, 1);
    asy2 := sürek_yeri(a, kat, 2);
    asy4 := sürek_yeri(a, kat, 4);
    u64_yaz(av_t, 1, adres_bitleri(seç(asy1 >= 0, adres_ekle(adres(asü.v1), asy1 * 2), asf)));
    u64_yaz(av_t, 2, adres_bitleri(seç(asy2 >= 0, adres_ekle(adres(asü.v2), asy2 * 2), asf)));
    u64_yaz(av_t, 3, adres_bitleri(seç(asy4 >= 0, adres_ekle(adres(asü.v4), asy4 * 2), asf)));
    eğer a.th_anahtar[kat] != (k.anahtar | u64(1)) {
        tehdit_doldur(a, k, kat);
    }
    u64_yaz(av_t, 4, a.tehdit_mask[kat]);
}

işlev ara_sonuç_yaz(a: Arayıcı, k: Konum, l: Hamleler, av_t: adres, eniyi: i64, beta: i64, öz: i64, pak: i64): i64 {
    kat := pak & 255;
    ilk_d := (pak >> 8) & 255;
    pv := (pak >> 16) & 1;
    tehdit := (pak >> 17) & 1;
    hariç_var := (pak >> 18) & 1;
    tt_pv := (pak >> 19) & 1;
    eniyi_hamle := (pak >> 20) & 65535;
    öneri := (pak >> 36) & 65535;
    denenen_sayı := i64(u64_oku(av_t, 5));
    alış_sayı := i64(u64_oku(av_t, 6));
    ilk_alfa := i64(u64_oku(av_t, 7));
    ham := i64(u64_oku(av_t, 8));
    ödül := enaz(2200, 14 * ilk_d * ilk_d + 80 * ilk_d) + seç(eniyi_hamle == öneri, 200, 0);
    eğer !pv {
        ödül += ödül * (denenen_sayı + alış_sayı) / 160;
    }
    ceza_taban := enaz(2200, 12 * ilk_d * ilk_d + 100 * ilk_d);
    eğer eniyi_hamle != 0 {
        tg_h := seç(eniyi_hamle == öneri, 500, -500);
        tg_w := enaz(6, ençok(1, ilk_d / 3));
        pfz := enaz(3, ençok(0, (bit_say(i64(dolu(k))) - 6) / 6));
        a.tg_faz[pfz] = (a.tg_faz[pfz] * (32 - tg_w) + tg_h * tg_w) / 32;
        a.tt_güven = (a.tt_güven * (32 - tg_w) + tg_h * tg_w) / 32;
        ht := hamle_türü(eniyi_hamle);
        av := alınan_taş(k, eniyi_hamle);
        taş := i64(k.tahta[kaynak(eniyi_hamle)]);
        b := hedef(eniyi_hamle);
        eğer av == 0 && ht < 4 {
            avp := adres_ekle(0, i64(u64_oku(av_t, 0)));
            av1 := adres_ekle(0, i64(u64_oku(av_t, 1)));
            av2 := adres_ekle(0, i64(u64_oku(av_t, 2)));
            av4 := adres_ekle(0, i64(u64_oku(av_t, 3)));
            tm_a := u64_oku(av_t, 4);
            sü := gör(Sürek, a.sürek);
            eğer eniyi >= beta && a.katiller[kat * 2] != eniyi_hamle {
                a.katiller[kat * 2 + 1] = a.katiller[kat * 2];
                a.katiller[kat * 2] = eniyi_hamle;
            }
            geçmiş_yaz_tm(a, k.sıra, eniyi_hamle, tm_a, ödül);
            yakın_yaz(a, kat, eniyi_hamle, ödül / 2);
            sürek_ptr_yaz(sü, av1, av2, av4, taş * 64 + b, ödül);
            piyon_ptr_yaz(avp, taş * 64 + b, ödül);
            önceki := a.önceki[kat];
            eğer eniyi >= beta && önceki != 0 {
                a.karşılık[k.sıra * 4096 + kaynak(önceki) * 64 + hedef(önceki)] = i32(eniyi_hamle);
            }
            cz := ceza_taban;
            yinele(j := 0; j < denenen_sayı; j += 1) {
                d := i64(l.denenen[j]);
                eğer d == eniyi_hamle {
                    sürdür;
                }
                dt := i64(k.tahta[kaynak(d)]);
                dh := hedef(d);
                dsj := dt * 64 + dh;
                geçmiş_yaz_tm(a, k.sıra, d, tm_a, -cz);
                yakın_yaz(a, kat, d, -cz / 2);
                sürek_ptr_yaz(sü, av1, av2, av4, dsj, -cz);
                piyon_ptr_yaz(avp, dsj, -cz / 2);
                cz = cz * 15 / 16;
            }
        } yoksa {
            alış_geçmişi_yaz(a, taş, b, av, ödül * 5 / 4);
        }
        eğer eniyi >= beta && kat >= 2 && a.önceki[kat] != 0 && a.önceki_av[kat] == 0 && hamle_türü(a.önceki[kat]) < 4 && i64(a.deneme_no[kat - 1]) == 2 {
            sürek_yaz(a, kat - 1, a.taş_izi[kat], hedef(a.önceki[kat]), -ceza_taban / 2);
        }
        yinele(j := 0; j < alış_sayı; j += 1) {
            d := i64(l.alışlar[j]);
            eğer d == eniyi_hamle {
                sürdür;
            }
            alış_geçmişi_yaz(a, i64(k.tahta[kaynak(d)]), hedef(d), alınan_taş(k, d), -ceza_taban * 5 / 4);
        }
    } yoksa eğer eniyi <= ilk_alfa && kat >= 1 && a.önceki[kat] != 0 {
        önceki := a.önceki[kat];
        eğer a.önceki_av[kat] == 0 && hamle_türü(önceki) < 4 {
            öt_f := a.taş_izi[kat];
            eğer kat >= 2 {
                sürek_yaz(a, kat - 1, öt_f, hedef(önceki), ödül * 3 / 4);
            }
            geçmiş_yaz_tm(a, 1 - k.sıra, önceki, a.tehdit_mask[kat - 1], ödül / 2);
            eğer tür(öt_f) >= 2 {
                piyon_yaz(a, k, öt_f, hedef(önceki), ödül * 3 / 4);
            }
        } yoksa eğer a.önceki_av[kat] != 0 {
            alış_geçmişi_yaz(a, a.taş_izi[kat], hedef(önceki), a.önceki_av[kat], 500);
        }
    }
    eğer !tehdit && hariç_var == 0 && k.elli <= 24 && mutlak(eniyi) < TB_KAZANÇ - AZAMİ_KAT && !(eniyi_hamle != 0 && alınan_taş(k, eniyi_hamle) != 0) && !(eniyi >= beta && eniyi <= öz) && !(eniyi_hamle == 0 && eniyi >= öz) {
        düzeltme_yaz(a, k, eniyi - öz, ilk_d, kat);
    }
    eğer hariç_var == 0 {
        önbelleğe_yaz(a, k, ilk_d, seç(eniyi >= beta, 2, seç(eniyi <= ilk_alfa, 3, 1)), eniyi, eniyi_hamle, ham, kat, tt_pv);
    }
    dön eniyi;
}

işlev ara(a: Arayıcı, derinlik: i64, alfa: i64, beta: i64, kat: i64, kesen: i64): i64 {
    eğer derinlik <= 0 {
        dön sessiz_ara(a, alfa, beta, kat);
    }
    a.uzunluk[kat] = 0;
    eğer !düğüm_al(a) {
        dön 0;
    }
    eğer kat > a.seçilen_derinlik {
        a.seçilen_derinlik = kat;
    }
    alfa = ençok(alfa, -MAT + kat);
    beta = enaz(beta, MAT - kat - 1);
    eğer alfa >= beta {
        dön alfa;
    }
    k := a.konum;
    tehdit := kat_tehditte(a, k, kat);
    pv := beta - alfa > 1;
    hariç := a.hariç[kat];
    eğer kat >= AZAMİ_KAT - 2 {
        dön seç(tehdit, 0, değerlendir(a, kat));
    }
    beraber := arama_beraberliği(a, k);
    bp := beraber_puanı(a, kat);
    eğer !tehdit && beraber {
        dön bp;
    }
    eğer budama && kat > 0 && hariç == 0 && !beraber && k.elli >= 3 && k.iz_sayısı - 4 >= k.dönüşsüz && k.geçer < 0 && alfa < bp && (bp >= beta || alfa < bp - 1) && yakın_tekrar(a, k, tehdit) {
        eğer bp >= beta {
            dön bp;
        }
        alfa = bp - 1;
    }
    a.kesme[kat + 2] = 0;
    q := yerel(Önbellek);
    eş := önbellekten_oku(k, q);
    tt_puan := seç(eş, seç(budama, önbellek_puanı_elli(q, kat, k.elli), önbellek_puanı(q, kat)), 0);
    öneri := seç(eş, q.hamle, 0);
    tt_pv := seç(hariç != 0, i64(a.kat_ttpv[kat]), pv || (eş && q.pv != 0));
    a.kat_ttpv[kat] = u8(tt_pv);
    tt_derinlik := seç(eş, i64(q.derinlik), -1);
    eğer !pv && hariç == 0 && !beraber && kat >= a.boş_alt_kat && eş && k.elli < 88 {
        tt_ek := seç(budama && !kesen && q.sınır == 2 && tt_puan >= beta, 1, 0);
        eğer tt_derinlik >= derinlik + tt_ek && (q.sınır == 1 || (q.sınır == 2 && tt_puan >= beta) || (q.sınır == 3 && tt_puan <= alfa)) {
            eğer !budama || tt_puan < beta {
                dön tt_puan;
            }
            ara_tt_kes(a, k, kat, derinlik, beta, öneri, tehdit, tt_puan);
            dön tt_puan;
        }
    }
    eğer tb_sayısı > 0 && !elo_sınırlı && hariç == 0 && k.rok == 0 && k.elli == 0 && derinlik >= tb_sonda_derinliği && bit_say(dolu(k)) <= tb_en_büyük {
        tb_ap := yerel_dizi(i64, 1);
        tb_ap[0] = alfa;
        tb_s := ara_tb(a, k, kat, derinlik, adres(tb_ap), beta, pv, tt_pv);
        eğer tb_s != SONSUZ {
            dön tb_s;
        }
        alfa = tb_ap[0];
    }
    öz := SONSUZ;
    eğer tehdit {
        öz = SONSUZ;
    } yoksa eğer hariç != 0 {
        öz = i64(a.özdeğer[kat]);
    } yoksa {
        öz = seç(eş && q.değeri_var != 0, i64(q.değer), değerlendir(a, kat));
    }
    ham := öz;
    düz_fark := 0;
    eğer !tehdit && hariç == 0 {
        öz = düzelt(a, k, öz, kat);
        düz_fark = mutlak(öz - ham);
        eğer budama && k.elli > 20 && mutlak(öz) < 24000 {
            el := k.elli - 20;
            öz = öz * (16000 - el * el) / 16000;
        }
    }
    a.özdeğer[kat] = i32(öz);
    a.özgeçerli[kat] = u8(!tehdit);
    gv := seç(!tehdit && a.gerilim_ana[kat] == (k.anahtar | u64(1)), i64(a.gerilim[kat]), 0);
    g_biz := gv & 3;
    g_rak := (gv >> 2) & 3;
    tahmin := öz;
    eğer !tehdit && eş && (q.sınır == 1 || (q.sınır == 2 && tt_puan > öz) || (q.sınır == 3 && tt_puan < öz)) {
        tahmin = tt_puan;
    }
    gelişme := 0;
    eğer !tehdit {
        eğer kat >= 2 && a.özgeçerli[kat - 2] != u8(0) {
            gelişme = öz - i64(a.özdeğer[kat - 2]);
        } yoksa eğer kat >= 4 && a.özgeçerli[kat - 4] != u8(0) {
            gelişme = öz - i64(a.özdeğer[kat - 4]);
        }
    }
    gelişen := gelişme > 0;
    eğer budama && !tehdit && hariç == 0 && kat >= 1 && a.önceki[kat] != 0 && a.önceki_av[kat] == 0 && hamle_türü(a.önceki[kat]) < 4 && a.özgeçerli[kat - 1] != u8(0) {
        ed := -(i64(a.özdeğer[kat - 1]) + öz);
        eğer mutlak(ed) > 18 {
            öh := a.önceki[kat];
            sürpriz := ed * 660 / (mutlak(ed) + 160) + 55;
            geçmiş_yaz_tm(a, 1 - k.sıra, öh, a.tehdit_mask[kat - 1], sürpriz);
            öt := a.taş_izi[kat];
            eğer !eş && tür(öt) >= 2 {
                piyon_yaz(a, k, öt, hedef(öh), sürpriz);
            }
        }
    }
    eğer budama && (pv || kesen) && ((öneri == 0 && derinlik >= ay[70]) || (eş && derinlik >= 6 && tt_derinlik + 4 < derinlik)) {
        derinlik -= 1;
    }
    dost_np := k.bit_tahtası[k.sıra * 6 + 2] | k.bit_tahtası[k.sıra * 6 + 3] | k.bit_tahtası[k.sıra * 6 + 4] | k.bit_tahtası[k.sıra * 6 + 5];
    zz_yok := (k.bit_tahtası[k.sıra * 6 + 4] | k.bit_tahtası[k.sıra * 6 + 5]) != u64(0) || (dost_np &(dost_np - u64(1))) != u64(0);
    tt_alış := öneri != 0 && (alınan_taş(k, öneri) != 0 || hamle_türü(öneri) >= 4);
    nmp_tehlike := 0;
    eğer !pv && !tehdit && hariç == 0 && budama {
        raz_m := ençok((ay[92] * derinlik) / 2, ay[92] * derinlik + ay[93] * derinlik * derinlik);
        eğer derinlik <= ay[15] && tahmin < alfa - raz_m && alfa > -29000 && alfa < 24000 && mat_sınırı == 0 {
            puan := sessiz_ara(a, alfa, beta, kat);
            eğer atomik_oku(&dur) {
                dön 0;
            }
            eğer puan <= alfa {
                a.budadı[6] += 1;
                dön puan;
            }
            a.uzunluk[kat] = 0;
        }
        rfp_birim := ay[87] + derinlik * ay[88] / (derinlik + 7) - seç(!eş, 14, 0);
        rfp_trend := seç(gelişme > 0, enaz(rfp_birim, rfp_birim / 2 + gelişme / 2), 0);
        rfp_marj := ençok(24, rfp_birim * derinlik - rfp_trend) + düz_fark / 4;
        eğer !tt_pv && derinlik <= ay[2] && (!eş || öneri == 0 || tt_alış || derinlik <= 6) && tahmin - rfp_marj >= beta && tahmin < 29000 && beta > -29000 {
            eğer !kat_şahsız_yasal_var(a, k, kat) {
                dön 0;
            }
            a.budadı[1] += 1;
            dön (tahmin * 3 + beta * 2) / 5;
        }
        nmp_g := seç(g_biz == 2, ay[43], seç(g_biz == 0 && g_rak == 0, ay[44], 0));
        nmp_alt := beta + seç(kesen, ençok(0, 115 - 14 * derinlik - seç(gelişen, 35, 0)), ençok(0, 200 - 12 * derinlik)) + nmp_g;
        eğer !tt_pv && a.önceki[kat] != 0 && öz >= beta && tahmin >= nmp_alt && kat >= a.boş_alt_kat && zz_yok && beta > -29000 && tahmin < 29000 {
            eski_ep := k.geçer;
            eski_anahtar := k.anahtar;
            eski_yol := k.yol;
            eski_sınır := k.dönüşsüz;
            eğer k.geçer >= 0 && geçer_yasal(k) {
                k.anahtar ^= geçer_anahtarı[k.geçer % 8];
            }
            k.geçer = -1;
            k.sıra = 1 - k.sıra;
            k.anahtar ^= sıra_anahtarı;
            tt_öngetir(k.anahtar);
            eğer a.değer_belleği != 0 {
                öngetir(adres_ekle(a.değer_belleği, i64(k.anahtar & u64(DEĞER_YUVA - 1))));
            }
            k.dönüşsüz = k.iz_sayısı;
            k.yol = döndür_sola(eski_yol, 11) ^ k.anahtar ^ u64(0x4e554c4c);
            nmp_fark := ençok(0, tahmin - beta);
            nmp_d := seç(derinlik < 256, i64(nmp_d_tablo[derinlik]), (derinlik * ay[6]) / 100);
            nmp_ek := enaz(4, nmp_fark / ençok(1, ay[7]));
            azalt := ençok(3, 4 + nmp_d + nmp_ek + seç(g_biz == 0 && g_rak == 0 && derinlik >= 8, 1, seç(g_biz == 2, -1, 0)));
            a.önceki[kat + 1] = 0;
            a.taş_izi[kat + 1] = 0;
            a.önceki_av[kat + 1] = 0;
            a.izler[kat].adet = 0;
            a.durum_geçerli[kat + 1] = u8(0);
            a.şah_önbellek[kat + 1] = u64(0);
            a.th_anahtar[kat + 1] = u64(0);
            puan := -ara(a, derinlik - azalt, -beta, -beta + 1, kat + 1, 0);
            k.sıra = 1 - k.sıra;
            k.geçer = eski_ep;
            k.anahtar = eski_anahtar;
            k.yol = eski_yol;
            k.dönüşsüz = eski_sınır;
            a.uzunluk[kat] = 0;
            eğer atomik_oku(&dur) {
                dön 0;
            }
            eğer puan < beta - ay[76] && puan > -24000 {
                nmp_tehlike = 1;
            }
            eğer puan >= beta && puan < 29000 {
                eğer !kat_şahsız_yasal_var(a, k, kat) {
                    dön 0;
                }
                eğer a.boş_alt_kat > 0 || derinlik < ay[39] {
                    a.budadı[2] += 1;
                    dön puan;
                }
                a.boş_alt_kat = kat + ençok(1, (derinlik - azalt) * 3 / 5);
                doğrulama := ara(a, derinlik - azalt, beta - 1, beta, kat, 0);
                a.boş_alt_kat = 0;
                a.uzunluk[kat] = 0;
                eğer atomik_oku(&dur) {
                    dön 0;
                }
                eğer doğrulama >= beta {
                    a.budadı[2] += 1;
                    dön puan;
                }
            }
        }
        eğer öz >= beta {
            gelişen = 1;
        }
        pc_beta := beta + ay[8] - seç(gelişen, ay[9], 0) - enaz(60, ençok(-60, (öz - beta) / 4));
        eğer derinlik >= 5 && beta < 29000 && !(eş && mutlak(tt_puan) < 29000 && tt_puan < pc_beta) {
            pc_son := ara_probcut(a, beta, pc_beta, öz, ham, öneri, kat | (derinlik << 8) | (kesen << 16) | (tt_alış << 17) | (tt_pv << 18) | (gelişen << 19));
            eğer pc_son != SONSUZ {
                dön pc_son;
            }
        }
    }
    eğer !pv && !tt_pv && hariç == 0 && budama && eş && q.sınır == 2 && ((tt_derinlik + 3 >= derinlik && tt_puan >= beta + ay[48]) || (tt_derinlik + 4 >= derinlik && tt_puan >= beta + ay[48] + ay[79])) && mutlak(tt_puan) < 24000 && mutlak(beta) < 24000 {
        a.budadı[7] += 1;
        dön beta + (tt_puan - beta) * ay[49] / 100;
    }
    uzat := 0;
    mekik := öneri != 0 && !tt_alış && k.elli >= 12 && kat >= 14 && ((a.önceki[kat - 1] != 0 && kaynak(öneri) == hedef(a.önceki[kat - 1]) && hedef(öneri) == kaynak(a.önceki[kat - 1])) || (a.önceki[kat - 3] != 0 && kaynak(öneri) == hedef(a.önceki[kat - 3]) && hedef(öneri) == kaynak(a.önceki[kat - 3])));
    eğer budama && hariç == 0 && öneri != 0 && !mekik && derinlik >= 7 - seç(!tt_pv && !pv, 1, 0) && eş && q.sınır != 3 && tt_derinlik * 5 >= derinlik * 4 - 8 && tt_puan < 29000 && tt_puan > -29000 && kat < AZAMİ_KAT - 8 && tek_hamle_yasal(k, öneri, tehdit) {
        u_out := yerel_dizi(i64, 2);
        tek_son := ara_tekil(a, k, beta, öneri, tt_puan, öz, düz_fark, kat | (derinlik << 8) | (pv << 16) | (tt_pv << 17) | (tt_alış << 18) | (kesen << 19) | (tehdit << 20), adres(u_out));
        eğer tek_son != SONSUZ {
            dön tek_son;
        }
        derinlik += u_out[1];
        uzat = u_out[0] - u_out[1];
    }
    l := kat_listesi(a, kat);
    şs := liste_şs(l);
    şs.hazır = 0;
    önden := öneri != 0 && öneri != hariç && tek_hamle_yasal(k, öneri, tehdit);
    av_t := yerel_dizi(u64, 10);
    av_t[0] = u64(0);
    av_t[5] = u64(0);
    av_t[6] = u64(0);
    av_t[9] = u64(0);
    aşama := 0;
    eğer önden {
        l.adet = 1;
        l.hamle[0] = öneri;
        l.değer[0] = i32(100000000);
        l.alış[0] = i8(0);
        l.tehdit = tehdit;
        aşama = 0;
    } yoksa eğer tehdit {
        yasal_hamleler(k, l);
        eğer l.adet == 0 {
            eğer hariç != 0 {
                dön alfa;
            }
            dön - MAT + kat;
        }
        sırala(a, l, öneri, kat, 0);
        aşama = 3;
    } yoksa {
        av_t[9] = şahsız_çivililer(k);
        kat_alışlar(a, k, l, 0, kat);
        kat_yasallaştır_şahsız(a, k, l, 0, 0, av_t[9], kat);
        sırala_alış(a, l, 0, 0);
        aşama = 1;
    }
    eğer beraber {
        dön bp;
    }
    av_t[7] = u64(alfa);
    av_t[8] = u64(ham);
    ilk_d := derinlik;
    eniyi := -SONSUZ;
    eniyi_hamle := 0;
    aranan := 0;
    sayılan := 0;
    sessizleri_atla := 0;
    g := a.izler[kat];
    lmp_sınır := seç(derinlik < 256, i64(lmp_tablo[gelişen * 256 + derinlik]), derinlik * derinlik);
    eğer nmp_tehlike {
        lmp_sınır = lmp_sınır * ay[95] / 100;
    }
    yinele(i := 0; i < 512; i += 1) {
        eğer aşama == 0 && i == 1 {
            eğer tehdit {
                yasal_hamleler(k, l);
                yinele(j := 0; j < l.adet; j += 1) {
                    eğer i64(l.hamle[j]) == öneri {
                        x := i64(l.hamle[0]);
                        l.hamle[0] = öneri;
                        l.hamle[j] = x;
                        kır;
                    }
                }
                sırala(a, l, öneri, kat, 1);
                aşama = 3;
            } yoksa {
                av_t[9] = şahsız_çivililer(k);
                kat_alışlar(a, k, l, 1, kat);
                kat_yasallaştır_şahsız(a, k, l, 1, öneri, av_t[9], kat);
                sırala_alış(a, l, 0, 1);
                aşama = 1;
            }
        }
        h := 0;
        eğer aşama == 1 {
            eğer i < l.adet {
                h = sıradakini_seç_tembel(k, l, i, 1);
            }
            eğer h == 0 {
                aşama = 2;
                eğer !sessizleri_atla {
                    eğer eniyi > -29000 && alfa < 29000 && mat_sınırı == 0 && dost_np != u64(0) && budama && sayılan >= lmp_sınır {
                        sessizleri_atla = 1;
                        a.budadı[5] += 1;
                    } yoksa {
                        ilk_s := l.adet;
                        kat_sessizler(a, k, l, ilk_s, kat);
                        eğer l.adet > ilk_s && a.th_anahtar[kat] != (k.anahtar | u64(1)) {
                            tehdit_doldur(a, k, kat);
                        }
                        kat_yasallaştır_şahsız(a, k, l, ilk_s, seç(önden, öneri, 0), av_t[9], kat);
                        eğer l.adet > ilk_s {
                            eğer av_t[0] == u64(0) {
                                ara_av_kur(a, k, kat, adres(av_t));
                            }
                            sırala_sessiz(a, l, kat, ilk_s, adres_ekle(0, i64(av_t[0])), adres_ekle(0, i64(av_t[1])), adres_ekle(0, i64(av_t[2])), adres_ekle(0, i64(av_t[3])));
                        }
                    }
                }
            }
        }
        eğer h == 0 {
            eğer i >= l.adet {
                kır;
            }
            eğer aşama == 0 {
                h = öneri;
            } yoksa {
                h = sıradakini_seç_tembel(k, l, i, seç(aşama == 2, 2, 0));
            }
        }
        eğer h == hariç {
            sürdür;
        }
        kh := kaynak(h);
        av := alınan_taş(k, h);
        ht := hamle_türü(h);
        sessiz := av == 0 && ht < 4;
        taş := i64(k.tahta[kh]);
        b := hedef(h);
        eğer sessizleri_atla && sessiz {
            sürdür;
        }
        geçmiş := 0;
        ana_g := 0;
        eğer sessiz {
            eğer av_t[0] == u64(0) {
                ara_av_kur(a, k, kat, adres(av_t));
            }
            asj := taş * 64 + b;
            ana_g = i64(a.geçmiş[geçmiş_indis(k.sıra, h, av_t[4])]);
            geçmiş = ana_g + i64(i16_oku(adres_ekle(0, i64(av_t[0])), asj)) + i64(i16_oku(adres_ekle(0, i64(av_t[1])), asj)) + i64(i16_oku(adres_ekle(0, i64(av_t[2])), asj)) + i64(i16_oku(adres_ekle(0, i64(av_t[3])), asj));
        } yoksa {
            geçmiş = değişim_bedeli[av] * 6 + i64(a.alış_geçmişi[alış_yeri(taş, b, av)]);
        }
        sayılan += 1;
        a.deneme_no[kat] = i32(sayılan);
        t_idx := seç(sessiz, 4096, 0) + enaz(63, derinlik) * 64 + enaz(63, sayılan);
        r_taban := i64(lmr_tablo[t_idx]);
        b_ind := i64(buda_tablo[t_idx]);
        b_milli := derinlik * 1000 - 1000 - b_ind - seç(!gelişen, (b_ind - 935) * 3 / 10 + 625, 0) - seç(tt_pv, 750, 0) + geçmiş * ay[86] / 1000;
        p_d := (b_milli + 64000) / 1000 - 64;
        pr_d := ençok(0, p_d);
        pat_riski := alfa < 25 && (dost_np &(dost_np - u64(1))) == u64(0);
        eğer eniyi > -29000 && alfa < 29000 && mat_sınırı == 0 && !tehdit && dost_np != u64(0) && budama {
            eğer sessiz {
                eğer sayılan >= lmp_sınır {
                    sessizleri_atla = 1;
                    a.budadı[5] += 1;
                    y := i + 1;
                    yinele(j := i + 1; j < l.adet; j += 1) {
                        hj := i64(l.hamle[j]);
                        eğer alınan_taş(k, hj) != 0 || hamle_türü(hj) >= 4 {
                            l.hamle[y] = hj;
                            l.değer[y] = i32(l.değer[j]);
                            l.alış[y] = i8(l.alış[j]);
                            y += 1;
                        }
                    }
                    l.adet = y;
                    sürdür;
                }
                eğer !pv && !şah_sorgusu(k, şs, h) {
                    eğer (p_d <= 5 && geçmiş < -(ay[21] * derinlik + ay[81] * derinlik * derinlik)) || (geçmiş - ana_g < -(3200 * derinlik + 85 * derinlik * derinlik)) {
                        a.budadı[5] += 1;
                        sürdür;
                    }
                    eğer p_d <= 10 {
                        ufuk_değer := öz + ay[22] + ay[23] * p_d + enaz(60, ençok(-60, gelişme / 3)) + enaz(70, ençok(-70, geçmiş / 180));
                        eğer ufuk_değer <= alfa {
                            eğer eniyi < ufuk_değer && ufuk_değer < 24000 {
                                eniyi = ufuk_değer;
                            }
                            a.budadı[4] += 1;
                            sürdür;
                        }
                    }
                    eğer !pat_riski && p_d <= 8 && !değişim_eşik(k, h, -ay[24] * pr_d * (pr_d + 1)) {
                        a.budadı[7] += 1;
                        sürdür;
                    }
                } yoksa eğer !pv && !pat_riski && derinlik <= 8 && !değişim_eşik(k, h, -ay[25] * derinlik) {
                    a.budadı[7] += 1;
                    sürdür;
                }
            } yoksa {
                alış := i64(l.alış[i]);
                al_geç := i64(a.alış_geçmişi[alış_yeri(taş, b, av)]);
                c_eşik := -ay[26] * derinlik - al_geç / 128;
                eğer !pat_riski && derinlik <= 8 && (alış < 0 || c_eşik > 0) && !değişim_eşik(k, h, c_eşik) {
                    a.budadı[7] += 1;
                    sürdür;
                }
                eğer p_d <= 8 && ht < 6 && öz + ay[27] + ay[28] * pr_d + değişim_bedeli[av] * 12 / 5 + al_geç / 16 <= alfa && !şah_sorgusu(k, şs, h) {
                    a.budadı[0] += 1;
                    sürdür;
                }
            }
        }
        tt_taş := tür(taş);
        hamle_yap(a, k, h, g, kat);
        şah_verdi := 0;
        şah_bilindi := 0;
        eğer ht == 0 && şs.hazır && !şs.özel {
            şah_verdi = (şs.hedef[tt_taş] & bit(b)) != u64(0) || ((şs.açan & bit(kh)) != u64(0) && (aynı_hat[şs.şah * 64 + kh] & bit(b)) == u64(0));
            a.şah_önbellek[kat + 1] = (k.anahtar & ~u64(3)) | u64(2 | şah_verdi);
            şah_bilindi = 1;
        }
        r := r_taban + ay[82];
        eğer !gelişen {
            r += ay[83];
        }
        eğer !pv && !kesen {
            r += ay[14];
        }
        eğer sessiz {
            r += seç(g_biz == 2, -ay[72], seç(g_biz == 0 && g_rak == 0, ay[73], 0));
        }
        eğer nmp_tehlike && sessiz {
            r -= ay[75];
        }
        eğer kesen {
            r += ay[84] + seç(öneri == 0, 875, 0);
        }
        eğer tt_pv {
            r -= ay[85] + seç(pv, 940, 0) + seç(eş && q.sınır == 1, 880, 0);
        }
        km := a.kesme[kat + 1];
        eğer km > 0 {
            r += enaz(2400, km * km * ay[80] + seç(!pv && !kesen && km > 1, 620, 0));
        }
        eğer h == öneri {
            pfz := enaz(3, ençok(0, (bit_say(i64(dolu(k))) - 6) / 6));
            r -= 1800 + (a.tt_güven + a.tg_faz[pfz]) * ay[94] / 200;
        }
        eğer tt_alış && sessiz {
            r += ay[35];
        }
        r -= sayılan * ay[68] + enaz(312, düz_fark * 2) + geçmiş * ay[86] / 1000;
        yeni_d := derinlik - 1 + seç(h == öneri, uzat, 0);
        puan := 0;
        eğer işçi_sayısı > 1 && a.kimlik > 0 && sessiz && !pv {
            r += (a.kimlik & 3) * 65 - 95;
        }
        eğer budama && derinlik >= 2 && aranan >= 1 {
            eğer !şah_bilindi {
                şah_verdi = kat_tehditte(a, k, kat + 1);
            }
            eğer şah_verdi {
                r -= ay[37];
            }
            d_azalt := ençok(1, enaz(yeni_d + 1, yeni_d - r / 1000)) + seç(pv, 1, 0);
            a.indirgeme[kat + 1] = i32(ençok(0, yeni_d - d_azalt));
            puan = -ara(a, d_azalt, -alfa - 1, -alfa, kat + 1, 1);
            a.indirgeme[kat + 1] = i32(0);
            eğer !atomik_oku(&dur) && puan > alfa && d_azalt < yeni_d {
                fa := puan - alfa;
                hedef_d := yeni_d + seç(fa > ay[33] + yeni_d * 4, 1, 0) - seç(fa <= 12 && yeni_d > d_azalt + 1, 1, 0);
                eğer hedef_d > d_azalt {
                    puan = -ara(a, hedef_d, -alfa - 1, -alfa, kat + 1, !kesen);
                }
                eğer !atomik_oku(&dur) && sessiz {
                    lmr_fb := seç(puan > alfa, enaz(1400, ay[77] * yeni_d + 120), -enaz(800, ay[78] * yeni_d + 60));
                    sürek_ptr_yaz(gör(Sürek, a.sürek), adres_ekle(0, i64(av_t[1])), adres_ekle(0, i64(av_t[2])), adres_ekle(0, i64(av_t[3])), taş * 64 + b, lmr_fb);
                }
            }
        } yoksa eğer !pv || aranan >= 1 {
            d0 := yeni_d - seç(budama && !pv && aranan >= 1 && yeni_d >= 2 && r >= 4500, 1, 0);
            puan = -ara(a, d0, -alfa - 1, -alfa, kat + 1, !kesen);
        }
        eğer pv && !atomik_oku(&dur) && (aranan == 0 || puan > alfa) {
            pv_d := ilk_d - 1 + seç(h == öneri, uzat, 0);
            eğer budama && h == öneri && pv_d <= 0 && tt_derinlik >= 2 {
                pv_d = 1;
            }
            puan = -ara(a, pv_d, -beta, -alfa, kat + 1, 0);
        }
        geri(k, g);
        eğer atomik_oku(&dur) {
            dön 0;
        }
        aranan += 1;
        eğer puan > eniyi {
            eniyi = puan;
            eğer puan > alfa {
                eniyi_hamle = h;
                eğer puan >= beta {
                    eğer pv || mutlak(puan) >= MAT - AZAMİ_KAT {
                        varyantı_yaz(a, kat, h);
                    }
                    a.kesme[kat] += 1;
                    kır;
                }
                eğer budama && derinlik == ilk_d && ilk_d >= 5 && aranan >= 2 && mutlak(puan) < 24000 {
                    derinlik = ençok(2, ilk_d - 1);
                }
                alfa = puan;
                varyantı_yaz(a, kat, h);
            }
        }
        eğer sessiz {
            ds := i64(av_t[5]);
            eğer ds < 64 {
                l.denenen[ds] = u16(h);
                av_t[5] = u64(ds + 1);
            }
        } yoksa {
            as := i64(av_t[6]);
            eğer as < 64 {
                l.alışlar[as] = u16(h);
                av_t[6] = u64(as + 1);
            }
        }
    }
    eğer aranan == 0 {
        eğer hariç != 0 {
            dön alfa;
        }
        dön seç(tehdit, -MAT + kat, 0);
    }
    eğer budama && eniyi >= beta && mutlak(eniyi) < 24000 && mutlak(alfa) < 24000 {
        eniyi = (eniyi * 3 + beta) / 4;
    }
    dön ara_sonuç_yaz(a, k, l, adres(av_t), eniyi, beta, öz, kat | (ilk_d << 8) | (pv << 16) | (tehdit << 17) | (seç(hariç != 0, 1, 0) << 18) | (tt_pv << 19) | (eniyi_hamle << 20) | (öneri << 36));
}

işlev kök_hamlesini_ara(a: Arayıcı, i: i64, ilk: i64, n: i64, koru: i64) {
    k := a.konum;
    g := a.izler[0];
    sonuç := a.kök[i];
    h := sonuç.hamle;
    alt := seç(etkin_varyant > 1, -SONSUZ, a.alt);
    üst := seç(etkin_varyant > 1, SONSUZ, a.üst);
    eğer alt >= üst {
        dön 0;
    }
    etkin_d := seç(ilk || etkin_varyant > 1, a.derinlik, ençok(2, a.derinlik - a.kök_kıs));
    azalt := 0;
    önce := a.sayaç;
    eğer budama && !ilk && etkin_varyant == 1 && etkin_d >= 3 && n >= 1 {
        av_k := alınan_taş(k, h);
        ht_k := hamle_türü(h);
        sessiz_k := av_k == 0 && ht_k < 4;
        şv_k := şah_verir(k, h);
        iyi_k := !sessiz_k && değişim_eşik(k, h, -45) != 0;
        rk := i64(lmr_tablo[seç(iyi_k, 0, 4096) + enaz(63, etkin_d) * 64 + enaz(63, n + 1)]);
        rk -= 375 + seç(koru, 1250, 0) + seç(şv_k, 1000, 0);
        tk := i64(k.tahta[kaynak(h)]);
        eğer sessiz_k {
            gk := i64(a.geçmiş[geçmiş_indis(k.sıra, h, a.tehdit_mask[0])]) + sürek_oku(a, 0, tk, hedef(h)) + piyon_oku(a, k, tk, hedef(h));
            rk -= gk * 125 / 1000;
        } yoksa eğer iyi_k {
            rk -= 1250 + i64(a.alış_geçmişi[alış_yeri(tk, hedef(h), av_k)]) / 8;
        } yoksa {
            rk += 750;
        }
        azalt = enaz(etkin_d - 2, ençok(0, rk / 1000));
    }
    hamle_yap(a, k, h, g, 0);
    puan := 0;
    kesin := 0;
    eğer ilk || etkin_varyant > 1 {
        puan = -ara(a, a.derinlik - 1, -üst, -alt, 1, 0);
        kesin = puan > alt && puan < üst;
    } yoksa {
        puan = -ara(a, etkin_d - 1 - azalt, -alt - 1, -alt, 1, 1);
        eğer azalt > 0 && !atomik_oku(&dur) && puan > alt {
            puan = -ara(a, etkin_d - 1, -alt - 1, -alt, 1, 1);
        }
        eğer !atomik_oku(&dur) && puan > alt {
            puan = -ara(a, a.derinlik - 1, -üst, -alt, 1, 0);
            kesin = puan > alt && puan < üst;
        }
    }
    geri(k, g);
    eğer atomik_oku(&dur) {
        dön 0;
    }
    a.kök_düğüm[i] = a.sayaç - önce;
    sonuç.puan = puan;
    sonuç.kesin = kesin;
    sonuç.uzunluk = a.uzunluk[1] + 1;
    sonuç.yol[0] = h;
    yinele(j := 0; j < a.uzunluk[1]; j += 1) {
        sonuç.yol[j + 1] = a.yol[128 + j];
    }
    sonuç.bitti = 1;
    eğer etkin_varyant == 1 {
        eğer budama && puan > a.alt && puan < üst && mutlak(puan) < 24000 && a.derinlik >= 5 && a.derinlik <= 11 {
            a.kök_kıs = 2;
        }
        a.alt = ençok(a.alt, puan);
    }
}

işlev önbellek_doluluğu(): i64 {
    dolu_adet := 0;
    örnek := 0;
    gn := bellek_nesli & 255;
    yinele(i := 0; i < enaz(250, bellek_kümesi); i += 1) {
        c := gör(ÖnbellekKümesi, adres_ekle(ortak_bellek, i * boyut(ÖnbellekKümesi)));
        yinele(j := 0; j < 4; j += 1) {
            w1 := u64(atomik_oku(adres_ekle(adres(c.kayıt), j * 16 + 8)));
            bilgi := i64((w1 >> u64(24)) & u64(0xff));
            nesil := i64((w1 >> u64(32)) & u64(0xff));
            eğer (bilgi & 3) != 0 && nesil == gn {
                dolu_adet += 1;
            }
            örnek += 1;
        }
    }
    dön seç(örnek == 0, 0, dolu_adet * 1000 / örnek);
}
genel ham_puan: i64 = 0;
genel wdl_göster: i64 = 0;
tablo wdl_a_tablo: i64[62] = {
    31144, 31076, 31003, 30925, 30842, 30755, 30663, 30567, 30468, 30365, 30259, 30150, 30039, 29924,
    29808, 29690, 29570, 29449, 29327, 29204, 29080, 28956, 28832, 28708, 28585, 28462, 28340, 28219,
    28100, 27983, 27868, 27755, 27644, 27536, 27432, 27330, 27233, 27139, 27049, 26963, 26883, 26807,
    26736, 26670, 26611, 26557, 26509, 26468, 26433, 26406, 26385, 26373, 26367, 26370, 26382, 26401,
    26430, 26467, 26514, 26571, 26637, 26713
};
tablo wdl_b_tablo: i64[62] = {
    5380, 5507, 5626, 5738, 5843, 5941, 6033, 6118, 6198, 6272, 6341, 6406, 6465, 6521, 6573, 6621,
    6666, 6708, 6747, 6784, 6819, 6853, 6885, 6916, 6947, 6977, 7007, 7038, 7069, 7101, 7134, 7169,
    7206, 7245, 7287, 7331, 7379, 7430, 7485, 7544, 7608, 7676, 7750, 7829, 7913, 8004, 8101, 8205,
    8316, 8434, 8560, 8694, 8837, 8987, 9147, 9317, 9495, 9684, 9883, 10093, 10313, 10545
};

işlev wdl_malzeme(): i64 {
    m := bit_say(i64(kök_konum.bit_tahtası[1] | kök_konum.bit_tahtası[7])) + 3 * bit_say(i64(kök_konum.bit_tahtası[2] | kök_konum.bit_tahtası[8] | kök_konum.bit_tahtası[3] | kök_konum.bit_tahtası[9])) + 5 * bit_say(i64(kök_konum.bit_tahtası[4] | kök_konum.bit_tahtası[10])) + 9 * bit_say(i64(kök_konum.bit_tahtası[5] | kök_konum.bit_tahtası[11]));
    dön enaz(61, ençok(0, m - 17));
}

işlev yuvarla(v: f64): i64 {
    dön seç(v < 0.0, 0 - i64(aşağı_yuvarla(0.5 - v)), i64(aşağı_yuvarla(v + 0.5)));
}

işlev gösterilen_cp(puan: i64): i64 {
    eğer ham_puan != 0 || mutlak(puan) >= TB_KAZANÇ - AZAMİ_KAT {
        dön puan;
    }
    dön yuvarla(10000.0 * f64(puan) / f64(wdl_a_tablo[wdl_malzeme()]));
}

işlev wdl_yaz(puan: i64) {
    w := 0;
    l := 0;
    eğer puan >= TB_KAZANÇ - AZAMİ_KAT {
        w = 1000;
    } yoksa eğer puan <= AZAMİ_KAT - TB_KAZANÇ {
        l = 1000;
    } yoksa {
        mi := wdl_malzeme();
        a := f64(wdl_a_tablo[mi]) / 100.0;
        b := f64(wdl_b_tablo[mi]) / 100.0;
        w = yuvarla(1000.0 / (1.0 + üstel((a - f64(puan)) / b)));
        l = yuvarla(1000.0 / (1.0 + üstel((a + f64(puan)) / b)));
    }
    yaz(" wdl ");
    rakam(w);
    harf_yaz(32);
    rakam(1000 - w - l);
    harf_yaz(32);
    rakam(l);
}
sabit ELO_ENAZ = 400;
sabit ELO_ENÇOK = 2800;
tablo elo_derinlik_tablo: i64[13] = { 1, 1, 1, 1, 3, 3, 5, 5, 5, 6, 6, 8, 10 };
tablo elo_düğüm_tablo: i64[13] = {
    4000, 4000, 4000, 4000, 12000, 16000, 30000, 45000, 60000, 95000, 135000, 320000, 900000
};
tablo elo_aday_tablo: i64[13] = { 30, 24, 19, 15, 9, 8, 7, 6, 5, 5, 4, 3, 2 };
tablo elo_sıcaklık_tablo: i64[13] = { 340, 245, 180, 125, 52, 35, 25, 17, 15, 11, 8, 4, 1 };
tablo elo_tavan_tablo: i64[13] = { 880, 700, 540, 420, 215, 165, 125, 98, 88, 68, 52, 30, 10 };

işlev elo_profil(elo: i64, kod: i64): i64 {
    e := enaz(ELO_ENÇOK, ençok(ELO_ENAZ, elo)) - ELO_ENAZ;
    i := e / 200;
    r := e % 200;
    j := enaz(12, i + 1);
    v0 := 0;
    v1 := 0;
    eğer kod == 0 {
        v0 = elo_derinlik_tablo[i];
        v1 = elo_derinlik_tablo[j];
    } yoksa eğer kod == 1 {
        v0 = elo_düğüm_tablo[i];
        v1 = elo_düğüm_tablo[j];
    } yoksa eğer kod == 2 {
        v0 = elo_aday_tablo[i];
        v1 = elo_aday_tablo[j];
    } yoksa eğer kod == 3 {
        v0 = elo_sıcaklık_tablo[i];
        v1 = elo_sıcaklık_tablo[j];
    } yoksa {
        v0 = elo_tavan_tablo[i];
        v1 = elo_tavan_tablo[j];
    }
    dön v0 + (v1 - v0) * r / 200;
}

işlev elo_beklenen_skor(puan: i64): f64 {
    eğer puan > 29000 {
        hm := ençok(1, (MAT - puan + 1) / 2);
        dön 1.0 + 0.12 / f64(hm);
    }
    eğer puan < -29000 {
        hm := ençok(1, (MAT + puan + 1) / 2);
        dön - 0.12 / f64(hm);
    }
    eğer puan >= TB_KAZANÇ - AZAMİ_KAT {
        dön 0.999;
    }
    eğer puan <= AZAMİ_KAT - TB_KAZANÇ {
        dön 0.001;
    }
    mi := wdl_malzeme();
    a := f64(wdl_a_tablo[mi]) / 100.0;
    b := f64(wdl_b_tablo[mi]) / 100.0;
    w := 1.0 / (1.0 + üstel((a - f64(puan)) / b));
    l := 1.0 / (1.0 + üstel((a + f64(puan)) / b));
    dön 0.5 * (1.0 + w - l);
}

işlev elo_hamle_seç(): i64 {
    n := son_rapor_sayısı;
    eğer n <= 1 {
        dön 0;
    }
    en_puan := son_raporlar[0].puan;
    eğer en_puan >= MAT - 2 {
        eğer hedef_elo >= 1000 {
            dön 0;
        }
        elo_çağrı += u64(1);
        eğer elo_tohum == u64(0) {
            elo_tohum = u64(zaman_ns()) ^ u64(0x9e3779b97f4a7c15);
        }
        tm: u64 := elo_tohum ^ kök_konum.anahtar ^ (elo_çağrı * u64(0xbf58476d1ce4e5b9));
        rm := i64(rastgele64(&tm) % u64(750));
        elo_tohum = tm;
        eğer rm < hedef_elo - 250 {
            dön 0;
        }
    }
    en_skor := elo_beklenen_skor(en_puan);
    sıcaklık := f64(ençok(1, elo_profil(hedef_elo, 3))) / 1000.0;
    tavan := f64(elo_profil(hedef_elo, 4)) / 1000.0;
    ağırlık := yerel_dizi(i64, 256);
    toplam := 0;
    yinele(i := 0; i < n; i += 1) {
        r := son_raporlar[i];
        eğer !r.bitti || !r.kesin {
            ağırlık[i] = 0;
            sürdür;
        }
        fark := en_skor - elo_beklenen_skor(r.puan);
        eğer fark < 0.0 {
            fark = 0.0;
        }
        eğer i > 0 && fark > tavan {
            ağırlık[i] = 0;
            sürdür;
        }
        u := fark / sıcaklık;
        enerji := u + 0.35 * u * u;
        eğer enerji > 20.0 {
            ağırlık[i] = 0;
            sürdür;
        }
        w := yuvarla(üstel(-enerji) * 1000000000.0);
        eğer w < 0 {
            w = 0;
        }
        ağırlık[i] = w;
        toplam += w;
    }
    eğer toplam <= 0 {
        dön 0;
    }
    elo_çağrı += u64(1);
    eğer elo_tohum == u64(0) {
        elo_tohum = u64(zaman_ns()) ^ u64(0x9e3779b97f4a7c15);
    }
    t: u64 := elo_tohum ^ kök_konum.anahtar ^ (elo_çağrı * u64(0xbf58476d1ce4e5b9));
    hedef := i64(rastgele64(&t) % u64(toplam));
    elo_tohum = t;
    birik := 0;
    yinele(i := 0; i < n; i += 1) {
        birik += ağırlık[i];
        eğer birik > hedef {
            dön i;
        }
    }
    dön 0;
}

işlev arama_bilgisi(derinlik: i64, puan: i64, yol: adres, n: i64, varyant: i64) {
    eğer tb_kök_puanı != SONSUZ && mutlak(puan) < TB_KAZANÇ - AZAMİ_KAT {
        puan = tb_kök_puanı;
    }
    kilit_al(&çıktı_kilidi);
    yaz("info depth ");
    rakam(derinlik);
    seçilen := son_rapor_seçilen;
    yaz(" seldepth ");
    rakam(seçilen);
    yaz(" multipv ");
    rakam(varyant);
    yaz(" score ");
    eğer puan > 29000 || puan < -29000 {
        yaz("mate ");
        rakam(seç(puan > 0, (MAT - puan + 1) / 2, -(MAT + puan + 1) / 2));
    } yoksa {
        yaz("cp ");
        rakam(gösterilen_cp(puan));
    }
    eğer wdl_göster != 0 {
        wdl_yaz(puan);
    }
    düğüm := atomik_oku(&düğümler);
    us := ençok(1, (zaman_ns() - arama_başlangıcı) / 1000);
    ms := ençok(1, us / 1000);
    eğer düğüm_sınırı > 0 {
        düğüm = enaz(düğüm, düğüm_sınırı);
    }
    son_rapor_düğümü = düğüm;
    yaz(" nodes ");
    rakam(düğüm);
    yaz(" time ");
    rakam(ms);
    yaz(" nps ");
    rakam(düğüm * 1000000 / us);
    yaz(" hashfull ");
    rakam(önbellek_doluluğu());
    yaz(" tbhits ");
    rakam(atomik_oku(&tb_isabet));
    yaz(" pv");
    b := dizi(8);
    yinele(i := 0; i < n; i += 1) {
        harf_yaz(32);
        hamle_metni(sayı_oku(yol, i), kök_konum, b);
        yaz(b);
    }
    satır_sonu();
    kilit_bırak(&çıktı_kilidi);
}

işlev eniyi_yaz(h: i64) {
    kilit_al(&çıktı_kilidi);
    yaz("bestmove ");
    b := dizi(8);
    eğer h == 0 {
        yaz("0000");
    } yoksa {
        hamle_metni(h, kök_konum, b);
        yaz(b);
    }
    eğer h != 0 && son_rapor_sayısı > 0 && son_raporlar[0].uzunluk >= 2 && son_raporlar[0].yol[0] == h {
        yaz(" ponder ");
        hamle_metni(son_raporlar[0].yol[1], kök_konum, b);
        yaz(b);
    }
    satır_sonu();
    kilit_bırak(&çıktı_kilidi);
}

işlev periyodik_raporla(şimdi: i64) {
    hedef := atomik_oku(&sonraki_rapor_ns);
    eğer hedef <= 0 || şimdi < hedef {
        dön 0;
    }
    eğer atomik_kıyas_değiştir(&sonraki_rapor_ns, hedef, şimdi + 500000000) != hedef {
        dön 0;
    }
    kilit_al(&rapor_kilidi);
    yinele(i := 0; i < enaz(çoklu_varyant, son_rapor_sayısı); i += 1) {
        r := son_raporlar[i];
        arama_bilgisi(son_rapor_derinliği, r.puan, adres(r.yol), r.uzunluk, i + 1);
    }
    kilit_bırak(&rapor_kilidi);
}

işlev sonucu_beklet() {
    atomik_oku(&sonuç_beklesin) && !atomik_oku(&kullanıcı_durdu) iken {
        periyodik_raporla(zaman_ns());
        uyu_ns(1000000);
    }
}

işlev sonuç_işçisini_seç(): i64 {
    matçı := -1;
    derin := 0;
    yinele(i := 0; i < işçi_sayısı; i += 1) {
        a := arayıcılar[i];
        eğer a.biten_derinlik == 0 {
            sürdür;
        }
        r := a.biten[0];
        eğer !r.bitti || !r.kesin {
            sürdür;
        }
        derin = ençok(derin, a.biten_derinlik);
        eğer r.puan > 29000 && (matçı < 0 || r.puan > arayıcılar[matçı].biten[0].puan || (r.puan == arayıcılar[matçı].biten[0].puan && a.biten_derinlik > arayıcılar[matçı].biten_derinlik)) {
            matçı = i;
        }
    }
    eğer matçı >= 0 {
        dön matçı;
    }
    seçilen := -1;
    enoy := -1;
    enpuan := -SONSUZ;
    yinele(i := 0; i < işçi_sayısı; i += 1) {
        a := arayıcılar[i];
        eğer a.biten_derinlik == derin && derin > 0 && a.biten[0].bitti && a.biten[0].kesin {
            enpuan = ençok(enpuan, a.biten[0].puan);
        }
    }
    yinele(i := 0; i < işçi_sayısı; i += 1) {
        a := arayıcılar[i];
        eğer a.biten_derinlik != derin || derin == 0 {
            sürdür;
        }
        r := a.biten[0];
        eğer !r.bitti || !r.kesin {
            sürdür;
        }
        eğer r.puan < -29000 && (enpuan >= -29000 || r.puan < enpuan) {
            sürdür;
        }
        ana := arayıcılar[0];
        eğer ana.biten_derinlik == derin && r.puan < ana.biten[0].puan {
            sürdür;
        }
        oy := 0;
        yinele(j := 0; j < işçi_sayısı; j += 1) {
            v := arayıcılar[j];
            eğer v.biten_derinlik == derin && v.biten[0].bitti && v.biten[0].kesin && v.biten[0].hamle == r.hamle {
                oy += 1;
            }
        }
        eğer seçilen < 0 || oy > enoy || (oy == enoy && r.puan > arayıcılar[seçilen].biten[0].puan) {
            seçilen = i;
            enoy = oy;
        }
    }
    eğer seçilen >= 0 {
        taban_p := arayıcılar[seçilen].biten[0].puan;
        eğer taban_p > -29000 && taban_p < 29000 {
            en_fark := 0;
            sıçrayan := -1;
            yinele(i := 0; i < işçi_sayısı; i += 1) {
                a := arayıcılar[i];
                d_fark := derin - a.biten_derinlik;
                eğer a.biten_derinlik < 12 || d_fark <= 0 {
                    sürdür;
                }
                r := a.biten[0];
                eğer !r.bitti || !r.kesin || r.puan >= 29000 {
                    sürdür;
                }
                fazla := r.puan -(taban_p + d_fark * 35 + 150);
                eğer fazla > en_fark {
                    en_fark = fazla;
                    sıçrayan = i;
                }
            }
            eğer sıçrayan >= 0 {
                seçilen = sıçrayan;
            }
        }
    }
    dön seçilen;
}

işlev sonuçları_yayımla(son: i64) {
    kim := sonuç_işçisini_seç();
    eğer kim < 0 {
        dön 0;
    }
    a := arayıcılar[kim];
    adet := enaz(etkin_varyant, kök_sayısı);
    aynı := son_rapor_derinliği == a.biten_derinlik && son_rapor_sayısı == adet;
    eğer aynı {
        yinele(i := 0; i < son_rapor_sayısı; i += 1) {
            r := a.biten[i];
            t := son_raporlar[i];
            eğer r.puan != t.puan || r.uzunluk != t.uzunluk {
                aynı = 0;
                kır;
            }
            yinele(j := 0; j < r.uzunluk; j += 1) {
                eğer r.yol[j] != t.yol[j] {
                    aynı = 0;
                    kır;
                }
            }
        }
    }
    eğer aynı && (!son || son_rapor_düğümü == atomik_oku(&düğümler)) {
        dön 0;
    }
    son_rapor_derinliği = a.biten_derinlik;
    son_rapor_seçilen = a.biten_seçilen;
    son_rapor_sayısı = adet;
    göster := enaz(çoklu_varyant, adet);
    yinele(i := 0; i < son_rapor_sayısı; i += 1) {
        r := a.biten[i];
        bellek_kopyala(adres(son_raporlar[i]), adres(r), boyut(Kök));
        eğer i < göster {
            arama_bilgisi(son_rapor_derinliği, r.puan, adres(r.yol), r.uzunluk, i + 1);
        }
    }
}

işlev bağımsız_işçi(veri: adres): i64 {
    a := gör(Arayıcı, veri);
    önceki_puan := 0;
    önceki_tur := 0;
    ön := yerel(Önbellek);
    ön_h := seç(önbellekten_oku(a.konum, ön), ön.hamle, 0);
    eğer !kök_kısıtlı && kök_sayısı > 1 {
        kl := kat_listesi(a, 0);
        kl.adet = kök_sayısı;
        kl.tehdit = şah_tehditte(a.konum);
        yinele(i := 0; i < kök_sayısı; i += 1) {
            kl.hamle[i] = a.kök[i].hamle;
        }
        sırala(a, kl, ön_h, 0, 0);
        yinele(i := 0; i < kök_sayısı; i += 1) {
            sh := sıradakini_seç_tembel(a.konum, kl, i, 0);
            bul := i;
            yinele(j := 0; j < kök_sayısı; j += 1) {
                eğer a.kök[j].hamle == sh {
                    bul = j;
                    kır;
                }
            }
            a.sıra[i] = bul;
        }
    } yoksa {
        yinele(i := 0; i < kök_sayısı; i += 1) {
            a.sıra[i] = (i + a.kimlik * ay[42]) % kök_sayısı;
        }
        eğer ön_h != 0 {
            yinele(i := 0; i < kök_sayısı; i += 1) {
                eğer a.kök[a.sıra[i]].hamle == ön_h {
                    x := a.sıra[0];
                    a.sıra[0] = a.sıra[i];
                    a.sıra[i] = x;
                    kır;
                }
            }
        }
    }
    yinele(d := 1; d <= derinlik_sınırı; d += 1) {
        eğer işçi_sayısı > 1 && a.kimlik > 0 && d >= 7 && ((d + a.kimlik) % 4 == 0) && derinlik_sınırı > d {
            sürdür;
        }
        eğer atomik_oku(&dur) {
            kır;
        }
        tur_başı := zaman_ns();
        a.derinlik = d;
        asp_sal := seç(d >= 6 && a.kimlik == 0, enaz(18, puan_salınım / 5), 0);
        pay := seç(d >= 4 && etkin_varyant == 1, ay[29] + asp_sal, SONSUZ);
        a.kesme[1] = 0;
        a.kesme[2] = 0;
        a.beraber_eğim = seç(budama && etkin_varyant == 1 && d >= 5 && önceki_puan > 100, 6, 0);
        merkez := önceki_puan;
        eğer d >= 4 && etkin_varyant == 1 && kök_sayısı > 0 && a.kök_ort_var[a.sıra[0]] != u8(0) && mutlak(önceki_puan) < 24000 {
            merkez = i64(a.kök_ort[a.sıra[0]]);
        }
        alt := ençok(-SONSUZ, merkez - pay);
        üst := enaz(SONSUZ, merkez + pay);
        kazanan := -1;
        taşma := 0;
        !atomik_oku(&dur) iken {
            a.alt = alt;
            a.üst = üst;
            a.derinlik = ençok(1, d - taşma);
            a.kök_kıs = 0;
            a.kat_ttpv[0] = u8(1);
            yinele(i := 0; i < kök_sayısı; i += 1) {
                a.kök[i].bitti = 0;
                a.kök[i].kesin = 0;
            }
            fh_yer := -1;
            yinele(i := 0; i < kök_sayısı; i += 1) {
                eğer atomik_oku(&dur) || (etkin_varyant == 1 && a.alt >= üst) {
                    kır;
                }
                ki := a.sıra[i];
                koru := i64(a.son_pv[ki]) > 0 && d - i64(a.son_pv[ki]) <= 3;
                kök_hamlesini_ara(a, ki, i == 0, i, koru);
                eğer etkin_varyant == 1 && a.alt >= üst {
                    fh_yer = i;
                    kır;
                }
            }
            eğer atomik_oku(&dur) {
                kır;
            }
            yüksek := a.alt >= üst;
            tamam := 1;
            kazanan = -1;
            yinele(i := 0; i < kök_sayısı; i += 1) {
                r := a.kök[i];
                eğer !r.bitti {
                    tamam = 0;
                }
                eğer r.bitti && r.kesin && (kazanan < 0 || r.puan > a.kök[kazanan].puan) {
                    kazanan = i;
                }
            }
            eğer etkin_varyant == 1 && (yüksek || kazanan < 0) {
                eğer !yüksek && !tamam {
                    kır;
                }
                pay = enaz(SONSUZ, pay * 3 / 2 + 2);
                eğer yüksek {
                    eğer fh_yer > 0 {
                        x := a.sıra[fh_yer];
                        yinele(k := fh_yer; k > 0; k -= 1) {
                            a.sıra[k] = a.sıra[k - 1];
                        }
                        a.sıra[0] = x;
                    }
                    üst = seç(a.alt > 29000, SONSUZ, enaz(SONSUZ, üst + pay));
                    taşma = enaz(3, taşma + 1);
                } yoksa {
                    eğer mutlak(üst) < 29000 && mutlak(alt) < 29000 {
                        üst = (alt + üst) / 2;
                    }
                    alt = seç(a.alt < -29000, -SONSUZ, ençok(-SONSUZ, alt - pay));
                    taşma = 0;
                }
                sürdür;
            }
            eğer !tamam {
                kazanan = -1;
            }
            kır;
        }
        düğümleri_aktar(a);
        eğer atomik_oku(&dur) || kazanan < 0 {
            kır;
        }
        önceki_puan_eski := önceki_puan;
        önceki_puan = a.kök[kazanan].puan;
        eğer mutlak(önceki_puan) < 24000 {
            eğer a.kök_ort_var[kazanan] == u8(0) {
                a.kök_ort[kazanan] = i32(önceki_puan);
                a.kök_ort_var[kazanan] = u8(1);
            } yoksa {
                a.kök_ort[kazanan] = i32((önceki_puan * 5 + i64(a.kök_ort[kazanan]) * 3) / 8);
            }
        }
        yumuşak_dur := 0;
        eğer a.kimlik == 0 && saat_yönetimi && !atomik_oku(&rakip_sırası) {
            şimdi := zaman_ns();
            baş := atomik_oku(&başlangıç_zamanı);
            tur := ençok(0, (şimdi - ençok(tur_başı, baş)) / 1000000);
            geçen := ençok(0, (şimdi - baş) / 1000000);
            top_d := 0;
            yinele(i := 0; i < kök_sayısı; i += 1) {
                top_d += a.kök_düğüm[i];
            }
            yumuşak_dur = saat_turu_bitti(d, a.kök[kazanan].hamle, önceki_puan_eski, önceki_puan, geçen, tur, önceki_tur, seç(top_d > 0, a.kök_düğüm[kazanan] * 1000 / ençok(1, top_d), -1));
            önceki_tur = tur;
        }
        eğer !kök_kısıtlı {
            önbelleğe_yaz(a, a.konum, a.derinlik, 1, önceki_puan, a.kök[kazanan].hamle, SONSUZ, 0, 1);
        }
        sıra := yerel_dizi(i64, 512);
        yinele(i := 0; i < kök_sayısı; i += 1) {
            sıra[i] = i;
        }
        kilit_al(&rapor_kilidi);
        yinele(i := 0; i < enaz(etkin_varyant, kök_sayısı); i += 1) {
            enüst := i;
            yinele(j := i + 1; j < kök_sayısı; j += 1) {
                aday := a.kök[sıra[j]];
                şimdiki := a.kök[sıra[enüst]];
                eğer aday.kesin && (!şimdiki.kesin || aday.puan > şimdiki.puan) {
                    enüst = j;
                }
            }
            x := sıra[i];
            sıra[i] = sıra[enüst];
            sıra[enüst] = x;
            bellek_kopyala(adres(a.biten[i]), adres(a.kök[sıra[i]]), boyut(Kök));
        }
        a.biten_derinlik = d;
        a.biten_seçilen = a.seçilen_derinlik;
        sonuçları_yayımla(0);
        kilit_bırak(&rapor_kilidi);
        eğer yumuşak_dur {
            eğer mutlak(önceki_puan) < 24000 {
                önceki_tur_puanı = önceki_puan;
            }
            atomik_yaz(&dur, 1);
            kır;
        }
        a.son_pv[kazanan] = i32(d);
        yinele(i := 0; i < kök_sayısı; i += 1) {
            eğer a.sıra[i] == kazanan {
                eğer d >= 3 && i > 0 {
                    kh_w := a.kök[kazanan].hamle;
                    köd := enaz(1400, d * 110);
                    eğer alınan_taş(a.konum, kh_w) == 0 && hamle_türü(kh_w) < 4 {
                        kt_w := i64(a.konum.tahta[kaynak(kh_w)]);
                        geçmiş_yaz_tm(a, a.konum.sıra, kh_w, a.tehdit_mask[0], köd);
                        piyon_yaz(a, a.konum, kt_w, hedef(kh_w), köd);
                        yinele(m := 0; m < i; m += 1) {
                            kh_m := a.kök[a.sıra[m]].hamle;
                            eğer alınan_taş(a.konum, kh_m) == 0 && hamle_türü(kh_m) < 4 {
                                kt_m := i64(a.konum.tahta[kaynak(kh_m)]);
                                geçmiş_yaz_tm(a, a.konum.sıra, kh_m, a.tehdit_mask[0], -köd / 2);
                                piyon_yaz(a, a.konum, kt_m, hedef(kh_m), -köd / 4);
                            }
                        }
                    }
                }
                yinele(k := i; k > 0; k -= 1) {
                    a.sıra[k] = a.sıra[k - 1];
                }
                a.sıra[0] = kazanan;
                kır;
            }
        }
        eğer !kök_kısıtlı {
            yinele(i := 0; i < kök_sayısı; i += 1) {
                dn := a.kök_düğüm[i];
                eğer d >= 4 && dn <= 4 && a.kök_liyakat[i] > 0 {
                    a.kök_liyakat[i] = (a.kök_liyakat[i] * 3) / 4;
                } yoksa {
                    a.kök_liyakat[i] = a.kök_liyakat[i] / 2 + dn;
                }
            }
            yinele(i := 2; i < kök_sayısı; i += 1) {
                x := a.sıra[i];
                j := i - 1;
                j >= 1 && a.kök_liyakat[a.sıra[j]] < a.kök_liyakat[x] iken {
                    a.sıra[j + 1] = a.sıra[j];
                    j -= 1;
                }
                a.sıra[j + 1] = x;
            }
        }
        eğer mat_sınırı > 0 && önceki_puan > 29000 && MAT - önceki_puan <= 2 * mat_sınırı {
            atomik_yaz(&dur, 1);
            kır;
        }
    }
    düğümleri_aktar(a);
    dön 0;
}

işlev havuz_işçisi(veri: adres): i64 {
    v := i64(adres_bitleri(veri));
    kimlik := v & 65535;
    görülen := v >> 16;
    mutex_al(adres(havuz_mutex));
    1 iken {
        !havuz_kapat && (havuz_tur == görülen || kimlik >= havuz_hedef) iken {
            eğer havuz_tur != görülen && kimlik >= havuz_hedef {
                görülen = havuz_tur;
            }
            koşul_bekle(adres(havuz_başla_koşul), adres(havuz_mutex));
        }
        eğer havuz_kapat {
            mutex_bırak(adres(havuz_mutex));
            kır;
        }
        görülen = havuz_tur;
        mutex_bırak(adres(havuz_mutex));
        bağımsız_işçi(adres(arayıcılar[kimlik]));
        mutex_al(adres(havuz_mutex));
        havuz_kalan -= 1;
        eğer havuz_kalan == 0 {
            koşul_uyandır(adres(havuz_bitti_koşul));
        }
    }
    dön 0;
}

işlev arama_hesapla(): i64 {
    eniyi := seç(kök_sayısı == 0, 0, kökler[0].hamle);
    eğer arayıcı_kapasite < işçi_sayısı {
        yeni_d := yeni_dizi(Arayıcı, işçi_sayısı);
        eğer adres(yeni_d) == 0 {
            hata("isci bellegi ayrilamadi");
            dön eniyi;
        }
        bellek_sıfırla(adres(yeni_d), işçi_sayısı * boyut(Arayıcı));
        eğer adres(arayıcılar) != 0 {
            bellek_kopyala(adres(yeni_d), adres(arayıcılar), arayıcı_kapasite * boyut(Arayıcı));
            sil(arayıcılar);
        }
        arayıcılar = yeni_d;
        arayıcı_kapasite = işçi_sayısı;
    }
    eğer işçi_sayısı > en_çok_işçi {
        en_çok_işçi = işçi_sayısı;
    }
    yinele(i := 0; i < işçi_sayısı; i += 1) {
        a := arayıcılar[i];
        sıfır_boy := i64(adres_bitleri(&a.sıfır_sonu)) - i64(adres_bitleri(&a.sıfır_başı));
        bellek_sıfırla(&a.sıfır_başı, sıfır_boy);
        a.kimlik = i;
        yinele(hj := 0; hj < 32768; hj += 1) {
            a.geçmiş[hj] = i16((i64(a.geçmiş[hj]) * 3) >> 2);
        }
    }
    bitiş := atomik_oku(&son_zaman);
    eğer bitiş > 0 && zaman_ns() >= bitiş {
        sonucu_beklet();
        dön eniyi;
    }
    eğer kök_sayısı == 0 || beraberlik(kök_konum) {
        kilit_al(&rapor_kilidi);
        son_rapor_sayısı = 1;
        son_raporlar[0].puan = seç(kök_sayısı == 0 && şah_tehditte(kök_konum), -MAT, 0);
        son_raporlar[0].uzunluk = seç(eniyi == 0, 0, 1);
        son_raporlar[0].yol[0] = eniyi;
        arama_bilgisi(0, son_raporlar[0].puan, adres(son_raporlar[0].yol), son_raporlar[0].uzunluk, 1);
        kilit_bırak(&rapor_kilidi);
        sonucu_beklet();
        dön eniyi;
    }
    eğer !önbelleği_kur() {
        hata("ortak TT ayrilamadi");
        dön eniyi;
    }
    başarısız := 0;
    yinele(i := 0; i < işçi_sayısı; i += 1) {
        a := arayıcılar[i];
        eğer adres(a.konum) == 0 {
            a.konum = yeni(Konum);
        }
        eğer adres(a.kök) == 0 {
            a.kök = yeni_dizi(Kök, 512);
        }
        eğer adres(a.biten) == 0 {
            a.biten = yeni_dizi(Kök, 256);
        }
        a.değer_belleği = 0;
        eğer ağ_türü == 2 {
            a.değer_belleği = kalıcı_değer_al(i);
        }
        eğer ağ_türü == 2 && s8_toplu_etkin {
            gerek := yenileme_bayt();
            eğer a.yenileme == 0 || yenileme_kap[i] < gerek {
                eğer a.yenileme != 0 {
                    hizalı_bırak(a.yenileme);
                }
                a.yenileme = hizalı_ayır(gerek, 64);
                yenileme_kap[i] = seç(a.yenileme != 0, gerek, 0);
                eğer a.yenileme != 0 {
                    bellek_sıfırla(a.yenileme, gerek);
                }
            }
        }
        eğer a.durumlar == 0 {
            a.durumlar = büyük_ayır(DURUM_BOYU * AZAMİ_KAT);
        }
        eğer adres(a.izler) == 0 {
            a.izler = yeni_dizi(İz, AZAMİ_KAT);
        }
        eğer a.listeler == 0 {
            a.listeler = kalıcı_liste_al(i);
        }
        eğer a.sürek == 0 {
            a.sürek = kalıcı_sürek_al(i);
        }
        eğer adres(a.konum) == 0 || adres(a.kök) == 0 || adres(a.biten) == 0 || a.durumlar == 0 || adres(a.izler) == 0 || a.listeler == 0 || a.sürek == 0 || (ağ_türü == 2 && s8_toplu_etkin && a.yenileme == 0) {
            başarısız = 1;
            kır;
        }
        bellek_kopyala(adres(a.konum), adres(kök_konum), boyut(Konum));
        a.konum.ağ_etkin = 0;
        bellek_kopyala(a.durumlar, adres(kök_konum.öz), DURUM_BOYU);
        a.durum_geçerli[0] = u8(1);
        yinele(j := 0; j < AZAMİ_KAT; j += 1) {
            adres_yaz(adres(a.durum_adres), j, durum_yuvası(a, j));
        }
        a.kök_iz = kök_konum.iz_sayısı;
        bellek_kopyala(adres(a.kök), adres(kökler), boyut(Kök) * kök_sayısı);
        bellek_sıfırla(adres(a.biten), boyut(Kök) * enaz(etkin_varyant, kök_sayısı));
    }
    eğer başarısız {
        hata("arama bellegi ayrilamadi");
    } yoksa {
        yardımcı := 0;
        eğer işçi_sayısı > 1 && !elo_sınırlı {
            eğer !havuz_hazır {
                mutex_kur(adres(havuz_mutex));
                koşul_kur(adres(havuz_başla_koşul));
                koşul_kur(adres(havuz_bitti_koşul));
                havuz_sayısı = 0;
                havuz_hedef = 0;
                havuz_tur = 0;
                havuz_kalan = 0;
                havuz_kapat = 0;
                havuz_hazır = 1;
            }
            mutex_al(adres(havuz_mutex));
            havuz_sayısı < işçi_sayısı - 1 iken {
                yk := havuz_sayısı + 1;
                eğer iş_başlat_boy(&iş_kayıtları[yk], işlev_adresi(havuz_işçisi), adres_ekle(0, (havuz_tur << 16) | yk), 4194304) != 0 {
                    kır;
                }
                havuz_sayısı += 1;
            }
            aktif := enaz(işçi_sayısı, havuz_sayısı + 1);
            yardımcı = aktif - 1;
            eğer yardımcı > 0 {
                havuz_hedef = aktif;
                havuz_kalan = yardımcı;
                havuz_tur += 1;
                koşul_hepsini_uyandır(adres(havuz_başla_koşul));
            }
            mutex_bırak(adres(havuz_mutex));
        }
        bağımsız_işçi(adres(arayıcılar[0]));
        atomik_yaz(&dur, 1);
        eğer yardımcı > 0 {
            mutex_al(adres(havuz_mutex));
            havuz_kalan > 0 iken {
                koşul_bekle(adres(havuz_bitti_koşul), adres(havuz_mutex));
            }
            mutex_bırak(adres(havuz_mutex));
        }
        kilit_al(&rapor_kilidi);
        sonuçları_yayımla(1);
        eğer elo_sınırlı && son_rapor_sayısı > 1 {
            si := elo_hamle_seç();
            eğer si > 0 {
                geç_k := yerel(Kök);
                bellek_kopyala(adres(geç_k), adres(son_raporlar[0]), boyut(Kök));
                bellek_kopyala(adres(son_raporlar[0]), adres(son_raporlar[si]), boyut(Kök));
                bellek_kopyala(adres(son_raporlar[si]), adres(geç_k), boyut(Kök));
                arama_bilgisi(son_rapor_derinliği, son_raporlar[0].puan, adres(son_raporlar[0].yol), son_raporlar[0].uzunluk, 1);
            }
        }
        eğer son_rapor_sayısı > 0 {
            eniyi = son_raporlar[0].hamle;
        }
        kilit_bırak(&rapor_kilidi);
    }
    sonucu_beklet();
    dön eniyi;
}

işlev arama_yürüt(veri: adres): i64 {
    son_rapor_sayısı = 0;
    son_rapor_derinliği = 0;
    son_rapor_seçilen = 0;
    son_rapor_düğümü = 0;
    atomik_yaz(&sonraki_rapor_ns, arama_başlangıcı + 500000000);
    eniyi := arama_hesapla();
    atomik_yaz(&sonraki_rapor_ns, 0);
    eniyi_yaz(eniyi);
    dön 0;
}

işlev koord_döngüsü(veri: adres): i64 {
    görülen := 0;
    mutex_al(adres(koord_mutex));
    1 iken {
        koord_tur == görülen && !koord_kapat iken {
            koşul_bekle(adres(koord_başla_koşul), adres(koord_mutex));
        }
        eğer koord_kapat && koord_tur == görülen {
            mutex_bırak(adres(koord_mutex));
            kır;
        }
        görülen = koord_tur;
        mutex_bırak(adres(koord_mutex));
        arama_yürüt(0);
        mutex_al(adres(koord_mutex));
        koord_biten = görülen;
        koşul_hepsini_uyandır(adres(koord_bitti_koşul));
    }
    dön 0;
}

işlev koord_bekle() {
    eğer !arama_açık {
        dön 0;
    }
    mutex_al(adres(koord_mutex));
    koord_biten < koord_tur iken {
        koşul_bekle(adres(koord_bitti_koşul), adres(koord_mutex));
    }
    mutex_bırak(adres(koord_mutex));
    arama_açık = 0;
}

işlev aramayı_durdur() {
    eğer arama_açık {
        atomik_yaz(&kullanıcı_durdu, 1);
        atomik_yaz(&dur, 1);
        koord_bekle();
    }
}

işlev havuzu_kapat() {
    aramayı_durdur();
    eğer koord_hazır {
        mutex_al(adres(koord_mutex));
        koord_kapat = 1;
        koşul_hepsini_uyandır(adres(koord_başla_koşul));
        mutex_bırak(adres(koord_mutex));
        iş_bekle(adres(arama_kaydı));
        koşul_sil(adres(koord_bitti_koşul));
        koşul_sil(adres(koord_başla_koşul));
        mutex_sil(adres(koord_mutex));
        koord_hazır = 0;
    }
    eğer havuz_hazır {
        mutex_al(adres(havuz_mutex));
        havuz_kapat = 1;
        koşul_hepsini_uyandır(adres(havuz_başla_koşul));
        mutex_bırak(adres(havuz_mutex));
        yinele(i := 1; i <= havuz_sayısı; i += 1) {
            iş_bekle(&iş_kayıtları[i]);
        }
        koşul_sil(adres(havuz_bitti_koşul));
        koşul_sil(adres(havuz_başla_koşul));
        mutex_sil(adres(havuz_mutex));
        havuz_hazır = 0;
        havuz_sayısı = 0;
    }
}

işlev arayıcıları_bırak() {
    havuzu_kapat();
    eğer adres(arayıcılar) != 0 {
        yinele(i := 0; i < arayıcı_kapasite; i += 1) {
            a := arayıcılar[i];
            eğer adres(a.konum) != 0 {
                sil(a.konum);
            }
            eğer adres(a.kök) != 0 {
                sil(a.kök);
            }
            eğer adres(a.biten) != 0 {
                sil(a.biten);
            }
            eğer a.durumlar != 0 {
                hizalı_bırak(a.durumlar);
            }
            eğer a.yenileme != 0 {
                hizalı_bırak(a.yenileme);
            }
            eğer adres(a.izler) != 0 {
                sil(a.izler);
            }
        }
        sil(arayıcılar);
        arayıcılar = dizi_gör(Arayıcı, 0);
        arayıcı_kapasite = 0;
    }
    eğer kalıcı_sürek != 0 {
        yinele(i := 0; i < AZAMİ_İŞÇİ; i += 1) {
            p := adres_oku(kalıcı_sürek, i);
            eğer p != 0 {
                hizalı_bırak(p);
            }
        }
        bellek_bırak(kalıcı_sürek);
        kalıcı_sürek = 0;
    }
    eğer kalıcı_liste != 0 {
        yinele(i := 0; i < AZAMİ_İŞÇİ; i += 1) {
            p := adres_oku(kalıcı_liste, i);
            eğer p != 0 {
                hizalı_bırak(p);
            }
        }
        bellek_bırak(kalıcı_liste);
        kalıcı_liste = 0;
    }
    eğer kalıcı_değer != 0 {
        yinele(i := 0; i < AZAMİ_İŞÇİ; i += 1) {
            p := adres_oku(kalıcı_değer, i);
            eğer p != 0 {
                hizalı_bırak(p);
            }
        }
        bellek_bırak(kalıcı_değer);
        kalıcı_değer = 0;
    }
}

işlev aramayı_başlat(s: adres, n: i64) {
    go_başı := zaman_ns();
    aramayı_durdur();
    başlangıç_zamanı = go_başı;
    arama_başlangıcı = go_başı;
    eğer başlangıç_zamanı < 0 {
        hata("monoton saat okunamadi");
        eniyi_yaz(0);
        dön 0;
    }
    eğer ağ == 0 || (deneme_ağı && !deneme_izni) {
        hata("gecerli ag gerekli; HCE degerlendirmesi yok");
        eniyi_yaz(0);
        dön 0;
    }
    derinlik_sınırı = 126;
    mat_sınırı = 0;
    düğüm_sınırı = 0;
    son_zaman = 0;
    süre := -1;
    kalan := -1;
    rakip_kalan := -1;
    ek := 0;
    hamle_kaldı := 0;
    sonsuz := 0;
    seçilen := 0;
    rakip_sırası = 0;
    l := yerel(Hamleler);
    yasal_hamleler(oyun, l);
    kök_sayısı = l.adet;
    yinele(i := 0; i < l.adet; i += 1) {
        kökler[i].hamle = i64(l.hamle[i]);
    }
    i := 1;
    geçerli := 1;
    i < n iken {
        m := adres_oku(s, i);
        i += 1;
        eğer metin_eşit(m, "infinite") {
            sonsuz = 1;
        } yoksa eğer metin_eşit(m, "ponder") {
            rakip_sırası = 1;
        } yoksa eğer metin_eşit(m, "searchmoves") {
            seçilen = 1;
            kök_sayısı = 0;
            i < n iken {
                h := hamle_oku(oyun, adres_oku(s, i));
                eğer h == 0 {
                    kır;
                }
                i += 1;
                var := 0;
                yinele(j := 0; j < kök_sayısı; j += 1) {
                    eğer kökler[j].hamle == h {
                        var = 1;
                    }
                }
                eğer !var {
                    kökler[kök_sayısı].hamle = h;
                    kök_sayısı += 1;
                }
            }
        } yoksa {
            eğer i == n {
                geçerli = 0;
                kır;
            }
            v := tamsayı(adres_oku(s, i));
            i += 1;
            eğer v < 0 {
                geçerli = 0;
                kır;
            }
            eğer metin_eşit(m, "depth") {
                eğer v < 1 || v > 126 {
                    geçerli = 0;
                    kır;
                }
                derinlik_sınırı = v;
            } yoksa eğer metin_eşit(m, "nodes") {
                eğer v < 1 {
                    geçerli = 0;
                    kır;
                }
                düğüm_sınırı = v;
            } yoksa eğer metin_eşit(m, "movetime") {
                süre = v;
            } yoksa eğer metin_eşit(m, "wtime") {
                eğer oyun.sıra == 0 {
                    kalan = v;
                } yoksa {
                    rakip_kalan = v;
                }
            } yoksa eğer metin_eşit(m, "btime") {
                eğer oyun.sıra == 1 {
                    kalan = v;
                } yoksa {
                    rakip_kalan = v;
                }
            } yoksa eğer metin_eşit(m, "winc") {
                eğer oyun.sıra == 0 {
                    ek = v;
                }
            } yoksa eğer metin_eşit(m, "binc") {
                eğer oyun.sıra == 1 {
                    ek = v;
                }
            } yoksa eğer metin_eşit(m, "movestogo") {
                eğer v < 1 {
                    geçerli = 0;
                    kır;
                }
                hamle_kaldı = v;
            } yoksa eğer metin_eşit(m, "mate") {
                eğer v < 1 || v > 63 {
                    geçerli = 0;
                    kır;
                }
                mat_sınırı = v;
            } yoksa {
                geçerli = 0;
                kır;
            }
        }
    }
    eğer !geçerli || (seçilen && kök_sayısı == 0) {
        hata("gecersiz veya desteklenmeyen go siniri");
        eniyi_yaz(0);
        dön 0;
    }
    eğer kitap_açık && !sonsuz && !rakip_sırası && !seçilen && oyun.tam <= kitap_derinlik {
        kh := kitap_hamlesi(oyun);
        eğer kh != 0 {
            kilit_al(&çıktı_kilidi);
            metin_satırı("info string kitap hamlesi");
            dosya_boşalt(çıktı);
            kilit_bırak(&çıktı_kilidi);
            eniyi_yaz(kh);
            dön 0;
        }
    }
    atomik_yaz(&tb_isabet, 0);
    tb_kök_puanı = SONSUZ;
    eğer !seçilen && !elo_sınırlı && tb_kök_kısıtla() {
        seçilen = 1;
    }
    kök_kısıtlı = seçilen;
    etkin_varyant = çoklu_varyant;
    eğer elo_sınırlı {
        ed := elo_profil(hedef_elo, 0);
        en := elo_profil(hedef_elo, 1);
        ea := elo_profil(hedef_elo, 2);
        eğer derinlik_sınırı > ed {
            derinlik_sınırı = ed;
        }
        eğer en > 0 && (düğüm_sınırı == 0 || düğüm_sınırı > en) {
            düğüm_sınırı = en;
        }
        etkin_varyant = enaz(256, enaz(ençok(1, kök_sayısı), ençok(çoklu_varyant, ea)));
    }
    süre_optimum = -1;
    süre_azami = -1;
    kararlı_hamle = 0;
    kararlı_sayı = 0;
    saat_yönetimi = 0;
    eğer süre >= 0 {
        süre_optimum = süre;
        süre_azami = süre;
    } yoksa eğer !sonsuz && kalan >= 0 {
        saat_yönetimi = 1;
        saat_bütçesi(kalan, ek, hamle_kaldı, rakip_kalan);
        süre = süre_azami;
    }
    düşünme_süresi = süre;
    atomik_yaz(&sonuç_beklesin, sonsuz || rakip_sırası);
    eğer süre >= 0 && !rakip_sırası {
        son_zaman = başlangıç_zamanı + ençok(1, süre) * 1000000;
    }
    bellek_kopyala(adres(kök_konum), adres(oyun), boyut(Konum));
    atomik_yaz(&kullanıcı_durdu, 0);
    atomik_yaz(&dur, 0);
    atomik_yaz(&düğümler, 0);
    eğer !koord_hazır {
        mutex_kur(adres(koord_mutex));
        koşul_kur(adres(koord_başla_koşul));
        koşul_kur(adres(koord_bitti_koşul));
        koord_tur = 0;
        koord_biten = 0;
        koord_kapat = 0;
        eğer iş_başlat_boy(adres(arama_kaydı), işlev_adresi(koord_döngüsü), 0, 4194304) != 0 {
            koşul_sil(adres(koord_bitti_koşul));
            koşul_sil(adres(koord_başla_koşul));
            mutex_sil(adres(koord_mutex));
            hata("arama iscisi baslatilamadi");
            eniyi_yaz(0);
            dön 0;
        }
        koord_hazır = 1;
    }
    mutex_al(adres(koord_mutex));
    koord_tur += 1;
    koşul_uyandır(adres(koord_başla_koşul));
    mutex_bırak(adres(koord_mutex));
    arama_açık = 1;
}
sabit TB_TAŞ = 7;
tablo tb_üçgen: i64[64] = {
    6, 0, 1, 2, 2, 1, 0, 6, 0, 7, 3, 4, 4, 3, 7, 0,
    1, 3, 8, 5, 5, 8, 3, 1, 2, 4, 5, 9, 9, 5, 4, 2,
    2, 4, 5, 9, 9, 5, 4, 2, 1, 3, 8, 5, 5, 8, 3, 1,
    0, 7, 3, 4, 4, 3, 7, 0, 6, 0, 1, 2, 2, 1, 0, 6
};
tablo tb_alt: i64[64] = {
    28, 0, 1, 2, 3, 4, 5, 6, 0, 29, 7, 8, 9, 10, 11, 12,
    1, 7, 30, 13, 14, 15, 16, 17, 2, 8, 13, 31, 18, 19, 20, 21,
    3, 9, 14, 18, 32, 22, 23, 24, 4, 10, 15, 19, 22, 33, 25, 26,
    5, 11, 16, 20, 23, 25, 34, 27, 6, 12, 17, 21, 24, 26, 27, 35
};
tablo tb_köşegen: i64[64] = {
    0, 0, 0, 0, 0, 0, 0, 8, 0, 1, 0, 0, 0, 0, 9, 0,
    0, 0, 2, 0, 0, 10, 0, 0, 0, 0, 0, 3, 11, 0, 0, 0,
    0, 0, 0, 12, 4, 0, 0, 0, 0, 0, 13, 0, 0, 5, 0, 0,
    0, 14, 0, 0, 0, 0, 6, 0, 15, 0, 0, 0, 0, 0, 0, 7
};
tablo tb_kanat: i64[64] = {
    0, 0, 0, 0, 0, 0, 0, 0, 0, 6, 12, 18, 18, 12, 6, 0,
    1, 7, 13, 19, 19, 13, 7, 1, 2, 8, 14, 20, 20, 14, 8, 2,
    3, 9, 15, 21, 21, 15, 9, 3, 4, 10, 16, 22, 22, 16, 10, 4,
    5, 11, 17, 23, 23, 17, 11, 5, 0, 0, 0, 0, 0, 0, 0, 0
};
tablo tb_burgu: i64[64] = {
    0, 0, 0, 0, 0, 0, 0, 0, 47, 35, 23, 11, 10, 22, 34, 46,
    45, 33, 21, 9, 8, 20, 32, 44, 43, 31, 19, 7, 6, 18, 30, 42,
    41, 29, 17, 5, 4, 16, 28, 40, 39, 27, 15, 3, 2, 14, 26, 38,
    37, 25, 13, 1, 0, 12, 24, 36, 0, 0, 0, 0, 0, 0, 0, 0
};
tablo tb_terskanat: i64[24] = {
    8, 16, 24, 32, 40, 48, 9, 17, 25, 33, 41, 49, 10, 18, 26, 34,
    42, 50, 11, 19, 27, 35, 43, 51
};
tablo tb_dosya: i64[8] = { 0, 1, 2, 3, 3, 2, 1, 0 };
tablo tb_kk: i64[640] = {
    -1, -1, -1, 0, 1, 2, 3, 4, -1, -1, -1, 5, 6, 7, 8, 9,
    10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25,
    26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41,
    42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57,
    58, -1, -1, -1, 59, 60, 61, 62, 63, -1, -1, -1, 64, 65, 66, 67,
    68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83,
    84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99,
    100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115,
    116, 117, -1, -1, -1, 118, 119, 120, 121, 122, -1, -1, -1, 123, 124, 125,
    126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141,
    142, 143, 144, 145, 146, 147, 148, 149, 150, 151, 152, 153, 154, 155, 156, 157,
    158, 159, 160, 161, 162, 163, 164, 165, 166, 167, 168, 169, 170, 171, 172, 173,
    174, -1, -1, -1, 175, 176, 177, 178, 179, -1, -1, -1, 180, 181, 182, 183,
    184, -1, -1, -1, 185, 186, 187, 188, 189, 190, 191, 192, 193, 194, 195, 196,
    197, 198, 199, 200, 201, 202, 203, 204, 205, 206, 207, 208, 209, 210, 211, 212,
    213, 214, 215, 216, 217, 218, 219, 220, 221, 222, 223, 224, 225, 226, 227, 228,
    229, 230, -1, -1, -1, 231, 232, 233, 234, 235, -1, -1, -1, 236, 237, 238,
    239, 240, -1, -1, -1, 241, 242, 243, 244, 245, 246, 247, 248, 249, 250, 251,
    252, 253, 254, 255, 256, 257, 258, 259, 260, 261, 262, 263, 264, 265, 266, 267,
    268, 269, 270, 271, 272, 273, 274, 275, 276, 277, 278, 279, 280, 281, 282, 283,
    284, 285, 286, 287, 288, 289, 290, 291, 292, 293, -1, -1, -1, 294, 295, 296,
    297, 298, -1, -1, -1, 299, 300, 301, 302, 303, -1, -1, -1, 304, 305, 306,
    307, 308, 309, 310, 311, 312, 313, 314, 315, 316, 317, 318, 319, 320, 321, 322,
    323, 324, 325, 326, 327, 328, 329, 330, 331, 332, 333, 334, 335, 336, 337, 338,
    -1, -1, 339, 340, 341, 342, 343, 344, -1, -1, 345, 346, 347, 348, 349, 350,
    -1, -1, 441, 351, 352, 353, 354, 355, -1, -1, -1, 442, 356, 357, 358, 359,
    -1, -1, -1, -1, 443, 360, 361, 362, -1, -1, -1, -1, -1, 444, 363, 364,
    -1, -1, -1, -1, -1, -1, 445, 365, -1, -1, -1, -1, -1, -1, -1, 446,
    -1, -1, -1, 366, 367, 368, 369, 370, -1, -1, -1, 371, 372, 373, 374, 375,
    -1, -1, -1, 376, 377, 378, 379, 380, -1, -1, -1, 447, 381, 382, 383, 384,
    -1, -1, -1, -1, 448, 385, 386, 387, -1, -1, -1, -1, -1, 449, 388, 389,
    -1, -1, -1, -1, -1, -1, 450, 390, -1, -1, -1, -1, -1, -1, -1, 451,
    452, 391, 392, 393, 394, 395, 396, 397, -1, -1, -1, -1, 398, 399, 400, 401,
    -1, -1, -1, -1, 402, 403, 404, 405, -1, -1, -1, -1, 406, 407, 408, 409,
    -1, -1, -1, -1, 453, 410, 411, 412, -1, -1, -1, -1, -1, 454, 413, 414,
    -1, -1, -1, -1, -1, -1, 455, 415, -1, -1, -1, -1, -1, -1, -1, 456,
    457, 416, 417, 418, 419, 420, 421, 422, -1, 458, 423, 424, 425, 426, 427, 428,
    -1, -1, -1, -1, -1, 429, 430, 431, -1, -1, -1, -1, -1, 432, 433, 434,
    -1, -1, -1, -1, -1, 435, 436, 437, -1, -1, -1, -1, -1, 459, 438, 439,
    -1, -1, -1, -1, -1, -1, 460, 440, -1, -1, -1, -1, -1, -1, -1, 461
};
tablo tb_wdl_harita: i64[5] = { 1, 3, 0, 2, 0 };
tablo tb_pa_bayrak: i64[5] = { 8, 0, 0, 0, 4 };
genel tb_binom: i64[512];
genel tb_piyonidx: i64[120];
genel tb_pçarpan: i64[20];
genel tb_hazır: i64 = 0;

yapı Tablo {
    anahtar: u64;
    ayna: u64;
    num: i64;
    piyonlu: i64;
    piyon0: i64;
    piyon1: i64;
    kodlama: i64;
    simetrik: i64;
    dtz: i64;
    yol: adres;
    veri: adres;
    boyut: i64;
    eşlenmiş: i64;
    hazır: i64;
    dosyalar: i64;
    bölünmüş: i64;
    parça: u8[56];
    norm: u8[56];
    çarpan: i64[56];
    boy: i64[8];
    büyüklük: i64[24];
    cyer: adres;
    c_taban: u64[512];
    bayrak: i64[4];
    harita: adres;
    harita_idx: i64[16];
}
genel tb_tablolar: Tablo[];
genel tb_sayısı: i64 = 0;
genel tb_kilit: i64 = 0;
genel tb_en_büyük: i64 = 0;
genel tb_yol: adres = 0;
genel tb_sonda_derinliği: i64 = 1;
genel tb_elli_kuralı: i64 = 1;
genel tb_isabet: i64 = 0;
genel tb_kök_puanı: i64 = SONSUZ;
sabit TB_KAZANÇ = 25000;

işlev tb_binom_al(x: i64, y: i64): i64 {
    eğer x < 0 || y < 0 || y > 7 || x > 63 || y > x {
        dön 0;
    }
    dön tb_binom[x * 8 + y];
}

işlev tb_sabitleri_kur() {
    eğer tb_hazır {
        dön 0;
    }
    yinele(x := 0; x < 64; x += 1) {
        yinele(y := 0; y < 8; y += 1) {
            v := 1;
            eğer y > x {
                v = 0;
            } yoksa {
                yinele(i := 0; i < y; i += 1) {
                    v = v * (x - i) / (i + 1);
                }
            }
            tb_binom[x * 8 + y] = v;
        }
    }
    yinele(i := 0; i < 5; i += 1) {
        j := 0;
        yinele(f := 0; f < 4; f += 1) {
            s := 0;
            j < 6 * (f + 1) iken {
                tb_piyonidx[i * 24 + j] = s;
                s += seç(i == 0, 1, tb_binom_al(tb_burgu[tb_terskanat[j]], i));
                j += 1;
            }
            tb_pçarpan[i * 4 + f] = s;
        }
    }
    tb_hazır = 1;
    dön 0;
}

işlev tb_altçarpan(k: i64, n: i64): i64 {
    f := n;
    l := 1;
    yinele(i := 1; i < k; i += 1) {
        f *= n - i;
        l *= i + 1;
    }
    dön f / l;
}

işlev tb_köşedışı(s: i64): i64 {
    dön s / 8 - s % 8;
}

işlev tb_köşegen_çevir(s: i64): i64 {
    dön ((s >> 3) | (s << 3)) & 63;
}

işlev tb_u16(p: adres): i64 {
    dön bayt_oku(p, 0) | (bayt_oku(p, 1) << 8);
}

işlev tb_u32(p: adres): i64 {
    dön bayt_oku(p, 0) | (bayt_oku(p, 1) << 8) | (bayt_oku(p, 2) << 16) | (bayt_oku(p, 3) << 24);
}

işlev tb_u32be(p: adres): u64 {
    dön (u64(bayt_oku(p, 0)) << u64(24)) | (u64(bayt_oku(p, 1)) << u64(16)) | (u64(bayt_oku(p, 2)) << u64(8)) | u64(bayt_oku(p, 3));
}

işlev tb_u64be(p: adres): u64 {
    dön (tb_u32be(p) << u64(32)) | tb_u32be(adres_ekle(p, 4));
}

işlev tb_anahtar_ekle(anahtar: u64, renk: i64, tür: i64, adet: i64): u64 {
    dön anahtar + (u64(adet) << u64(4 * (renk * 6 + tür - 1)));
}

işlev tb_konum_anahtarı(k: Konum): u64 {
    a: u64 := u64(0);
    yinele(r := 0; r < 2; r += 1) {
        yinele(t := 1; t <= 6; t += 1) {
            a = tb_anahtar_ekle(a, r, t, bit_say(k.bit_tahtası[r * 6 + t]));
        }
    }
    dön a;
}

işlev tb_anahtar_ayna(a: u64): u64 {
    dön ((a & u64(0xffffff)) << u64(24)) | (a >> u64(24));
}

işlev tb_parça_anahtarı(t: Tablo, yuva: i64, ayna: i64): u64 {
    a: u64 := u64(0);
    yinele(i := 0; i < t.num; i += 1) {
        pc := i64(t.parça[yuva * 7 + i]);
        r := (pc >> 3) ^ ayna;
        a = tb_anahtar_ekle(a, r, pc & 7, 1);
    }
    dön a;
}

işlev ça(t: Tablo, j: i64, i: i64): adres {
    dön adres_oku(t.cyer, j * 16 + i);
}

işlev çs(t: Tablo, j: i64, i: i64): i64 {
    dön sayı_oku(t.cyer, j * 16 + i);
}

işlev ça_yaz(t: Tablo, j: i64, i: i64, v: adres) {
    adres_yaz(t.cyer, j * 16 + i, v);
}

işlev çs_yaz(t: Tablo, j: i64, i: i64, v: i64) {
    sayı_yaz(t.cyer, j * 16 + i, v);
}

işlev tb_çiftleri_kur(t: Tablo, j: i64, p: adres, tb_boyut: i64, byuva: i64, wdl: i64): adres {
    b0 := bayt_oku(p, 0);
    eğer (b0 & 0x80) != 0 {
        çs_yaz(t, j, 7, 0);
        çs_yaz(t, j, 8, seç(wdl, bayt_oku(p, 1), 0));
        t.büyüklük[byuva] = 0;
        t.büyüklük[byuva + 1] = 0;
        t.büyüklük[byuva + 2] = 0;
        dön adres_ekle(p, 2);
    }
    çs_yaz(t, j, 6, bayt_oku(p, 1));
    çs_yaz(t, j, 7, bayt_oku(p, 2));
    gerçek_blok := tb_u32(adres_ekle(p, 4));
    blok_sayısı := gerçek_blok + bayt_oku(p, 3);
    en_çok := bayt_oku(p, 8);
    en_az := bayt_oku(p, 9);
    h := en_çok - en_az + 1;
    sim_sayısı := tb_u16(adres_ekle(p, 10 + 2 * h));
    uz := adres_ekle(p, 10);
    ça_yaz(t, j, 3, uz);
    çs_yaz(t, j, 9, h);
    çs_yaz(t, j, 8, en_az);
    sl := bellek_ayır(2 * (h * 8 + sim_sayısı + 8));
    bellek_sıfırla(sl, 2 * (h * 8 + sim_sayısı + 8));
    ça_yaz(t, j, 4, sl);
    ça_yaz(t, j, 5, adres_ekle(p, 12 + 2 * h));
    sonraki := adres_ekle(p, 12 + 2 * h + 3 * sim_sayısı + (sim_sayısı & 1));
    idxbit := bayt_oku(p, 2);
    indeks_sayısı := (tb_boyut + (1 << idxbit) - 1) >> idxbit;
    t.büyüklük[byuva] = 6 * indeks_sayısı;
    t.büyüklük[byuva + 1] = 2 * blok_sayısı;
    t.büyüklük[byuva + 2] = (1 << bayt_oku(p, 1)) * gerçek_blok;
    işaret := bellek_ayır(sim_sayısı + 8);
    bellek_sıfırla(işaret, sim_sayısı + 8);
    yinele(i := 0; i < sim_sayısı; i += 1) {
        eğer bayt_oku(işaret, i) == 0 {
            tb_simuzunluk(t, j, i, işaret);
        }
    }
    bellek_bırak(işaret);
    t.c_taban[j * 64 + h - 1] = u64(0);
    yinele(i := h - 2; i >= 0; i -= 1) {
        v := i64(t.c_taban[j * 64 + i + 1]) + tb_u16(adres_ekle(uz, i * 2)) - tb_u16(adres_ekle(uz, i * 2 + 2));
        t.c_taban[j * 64 + i] = u64(v / 2);
    }
    yinele(i := 0; i < h; i += 1) {
        t.c_taban[j * 64 + i] = t.c_taban[j * 64 + i] << u64(64 -(en_az + i));
    }
    ça_yaz(t, j, 3, adres_ekle(uz, -2 * en_az));
    dön sonraki;
}

işlev tb_simuzunluk(t: Tablo, j: i64, s: i64, işaret: adres) {
    sl := ça(t, j, 4);
    w := adres_ekle(ça(t, j, 5), 3 * s);
    s2 := (bayt_oku(w, 2) << 4) | (bayt_oku(w, 1) >> 4);
    eğer s2 == 0xfff {
        u16_yaz(sl, s, u16(0));
    } yoksa {
        s1 := ((bayt_oku(w, 1) & 0xf) << 8) | bayt_oku(w, 0);
        eğer bayt_oku(işaret, s1) == 0 {
            tb_simuzunluk(t, j, s1, işaret);
        }
        eğer bayt_oku(işaret, s2) == 0 {
            tb_simuzunluk(t, j, s2, işaret);
        }
        u16_yaz(sl, s, u16(i64(u16_oku(sl, s1)) + i64(u16_oku(sl, s2)) + 1));
    }
    bayt_yaz(işaret, s, 1);
}

işlev tb_norm_taş(t: Tablo, yuva: i64) {
    b := yuva * 7;
    yinele(i := 0; i < t.num; i += 1) {
        t.norm[b + i] = u8(0);
    }
    t.norm[b] = u8(seç(t.kodlama == 0, 3, 2));
    i := i64(t.norm[b]);
    i < t.num iken {
        j := i;
        j < t.num && t.parça[b + j] == t.parça[b + i] iken {
            t.norm[b + i] = u8(i64(t.norm[b + i]) + 1);
            j += 1;
        }
        i += i64(t.norm[b + i]);
    }
}

işlev tb_çarpan_taş(t: Tablo, yuva: i64, sıra: i64): i64 {
    b := yuva * 7;
    n := 64 - i64(t.norm[b]);
    f := 1;
    i := i64(t.norm[b]);
    k := 0;
    i < t.num || k == sıra iken {
        eğer k == sıra {
            t.çarpan[b] = f;
            f *= seç(t.kodlama == 0, 31332, 462);
        } yoksa {
            t.çarpan[b + i] = f;
            f *= tb_altçarpan(i64(t.norm[b + i]), n);
            n -= i64(t.norm[b + i]);
            i += i64(t.norm[b + i]);
        }
        k += 1;
    }
    dön f;
}

işlev tb_norm_piyon(t: Tablo, yuva: i64) {
    b := yuva * 7;
    yinele(i := 0; i < t.num; i += 1) {
        t.norm[b + i] = u8(0);
    }
    t.norm[b] = u8(t.piyon0);
    eğer t.piyon1 != 0 {
        t.norm[b + t.piyon0] = u8(t.piyon1);
    }
    i := t.piyon0 + t.piyon1;
    i < t.num iken {
        j := i;
        j < t.num && t.parça[b + j] == t.parça[b + i] iken {
            t.norm[b + i] = u8(i64(t.norm[b + i]) + 1);
            j += 1;
        }
        i += i64(t.norm[b + i]);
    }
}

işlev tb_çarpan_piyon(t: Tablo, yuva: i64, sıra: i64, sıra2: i64, f: i64): i64 {
    b := yuva * 7;
    i := i64(t.norm[b]);
    eğer sıra2 < 0xf {
        i += i64(t.norm[b + i]);
    }
    n := 64 - i;
    fac := 1;
    k := 0;
    i < t.num || k == sıra || k == sıra2 iken {
        eğer k == sıra {
            t.çarpan[b] = fac;
            fac *= tb_pçarpan[(i64(t.norm[b]) - 1) * 4 + f];
        } yoksa eğer k == sıra2 {
            t.çarpan[b + i64(t.norm[b])] = fac;
            fac *= tb_altçarpan(i64(t.norm[b + i64(t.norm[b])]), 48 - i64(t.norm[b]));
        } yoksa {
            t.çarpan[b + i] = fac;
            fac *= tb_altçarpan(i64(t.norm[b + i]), n);
            n -= i64(t.norm[b + i]);
            i += i64(t.norm[b + i]);
        }
        k += 1;
    }
    dön fac;
}

işlev tb_piyon_dosyası(t: Tablo, pos: adres): i64 {
    yinele(i := 1; i < t.piyon0; i += 1) {
        eğer tb_kanat[sayı_oku(pos, 0)] > tb_kanat[sayı_oku(pos, i)] {
            x := sayı_oku(pos, 0);
            sayı_yaz(pos, 0, sayı_oku(pos, i));
            sayı_yaz(pos, i, x);
        }
    }
    dön tb_dosya[sayı_oku(pos, 0) & 7];
}

işlev tb_grupları_kodla(t: Tablo, yuva: i64, pos: adres, i: i64, idx: i64): i64 {
    b := yuva * 7;
    n := t.num;
    i < n iken {
        tt := i64(t.norm[b + i]);
        yinele(j := i; j < i + tt; j += 1) {
            yinele(k := j + 1; k < i + tt; k += 1) {
                eğer sayı_oku(pos, j) > sayı_oku(pos, k) {
                    x := sayı_oku(pos, j);
                    sayı_yaz(pos, j, sayı_oku(pos, k));
                    sayı_yaz(pos, k, x);
                }
            }
        }
        s := 0;
        yinele(m := i; m < i + tt; m += 1) {
            p := sayı_oku(pos, m);
            j := 0;
            yinele(l := 0; l < i; l += 1) {
                eğer p > sayı_oku(pos, l) {
                    j += 1;
                }
            }
            s += tb_binom_al(p - j, m - i + 1);
        }
        idx += s * t.çarpan[b + i];
        i += tt;
    }
    dön idx;
}

işlev tb_taş_kodla(t: Tablo, yuva: i64, pos: adres): i64 {
    n := t.num;
    b := yuva * 7;
    eğer (sayı_oku(pos, 0) & 4) != 0 {
        yinele(i := 0; i < n; i += 1) {
            sayı_yaz(pos, i, sayı_oku(pos, i) ^ 7);
        }
    }
    eğer (sayı_oku(pos, 0) & 0x20) != 0 {
        yinele(i := 0; i < n; i += 1) {
            sayı_yaz(pos, i, sayı_oku(pos, i) ^ 0x38);
        }
    }
    i := 0;
    i < n && tb_köşedışı(sayı_oku(pos, i)) == 0 iken {
        i += 1;
    }
    eğer i < seç(t.kodlama == 0, 3, 2) && i < n && tb_köşedışı(sayı_oku(pos, i)) > 0 {
        yinele(j := 0; j < n; j += 1) {
            sayı_yaz(pos, j, tb_köşegen_çevir(sayı_oku(pos, j)));
        }
    }
    idx := 0;
    eğer t.kodlama == 0 {
        p0 := sayı_oku(pos, 0);
        p1 := sayı_oku(pos, 1);
        p2 := sayı_oku(pos, 2);
        i1 := seç(p1 > p0, 1, 0);
        j := seç(p2 > p0, 1, 0) + seç(p2 > p1, 1, 0);
        eğer tb_köşedışı(p0) != 0 {
            idx = tb_üçgen[p0] * 63 * 62 + (p1 - i1) * 62 + (p2 - j);
        } yoksa eğer tb_köşedışı(p1) != 0 {
            idx = 6 * 63 * 62 + tb_köşegen[p0] * 28 * 62 + tb_alt[p1] * 62 + p2 - j;
        } yoksa eğer tb_köşedışı(p2) != 0 {
            idx = 6 * 63 * 62 + 4 * 28 * 62 + tb_köşegen[p0] * 7 * 28 + (tb_köşegen[p1] - i1) * 28 + tb_alt[p2];
        } yoksa {
            idx = 6 * 63 * 62 + 4 * 28 * 62 + 4 * 7 * 28 + tb_köşegen[p0] * 7 * 6 + (tb_köşegen[p1] - i1) * 6 + (tb_köşegen[p2] - j);
        }
        i = 3;
    } yoksa {
        idx = tb_kk[tb_üçgen[sayı_oku(pos, 0)] * 64 + sayı_oku(pos, 1)];
        i = 2;
    }
    idx *= t.çarpan[b];
    dön tb_grupları_kodla(t, yuva, pos, i, idx);
}

işlev tb_piyon_kodla(t: Tablo, yuva: i64, pos: adres): i64 {
    n := t.num;
    b := yuva * 7;
    eğer (sayı_oku(pos, 0) & 4) != 0 {
        yinele(i := 0; i < n; i += 1) {
            sayı_yaz(pos, i, sayı_oku(pos, i) ^ 7);
        }
    }
    yinele(i := 1; i < t.piyon0; i += 1) {
        yinele(j := i + 1; j < t.piyon0; j += 1) {
            eğer tb_burgu[sayı_oku(pos, i)] < tb_burgu[sayı_oku(pos, j)] {
                x := sayı_oku(pos, i);
                sayı_yaz(pos, i, sayı_oku(pos, j));
                sayı_yaz(pos, j, x);
            }
        }
    }
    tt := t.piyon0 - 1;
    idx := tb_piyonidx[tt * 24 + tb_kanat[sayı_oku(pos, 0)]];
    yinele(i := tt; i > 0; i -= 1) {
        idx += tb_binom_al(tb_burgu[sayı_oku(pos, i)], tt - i + 1);
    }
    idx *= t.çarpan[b];
    i := t.piyon0;
    son := i + t.piyon1;
    eğer son > i {
        yinele(j := i; j < son; j += 1) {
            yinele(k := j + 1; k < son; k += 1) {
                eğer sayı_oku(pos, j) > sayı_oku(pos, k) {
                    x := sayı_oku(pos, j);
                    sayı_yaz(pos, j, sayı_oku(pos, k));
                    sayı_yaz(pos, k, x);
                }
            }
        }
        s := 0;
        yinele(m := i; m < son; m += 1) {
            p := sayı_oku(pos, m);
            j := 0;
            yinele(k := 0; k < i; k += 1) {
                eğer p > sayı_oku(pos, k) {
                    j += 1;
                }
            }
            s += tb_binom_al(p - j - 8, m - i + 1);
        }
        idx += s * t.çarpan[b + i];
        i = son;
    }
    dön tb_grupları_kodla(t, yuva, pos, i, idx);
}

işlev tb_çöz(t: Tablo, j: i64, idx: i64): i64 {
    idxbit := çs(t, j, 7);
    m := çs(t, j, 8);
    eğer idxbit == 0 {
        dön m;
    }
    indeks := ça(t, j, 0);
    boyutlar := ça(t, j, 1);
    uzaklık := ça(t, j, 3);
    sl := ça(t, j, 4);
    simpat := ça(t, j, 5);
    ana := idx >> idxbit;
    lit := (idx &((1 << idxbit) - 1)) -(1 << (idxbit - 1));
    blok := tb_u32(adres_ekle(indeks, 6 * ana));
    lit += tb_u16(adres_ekle(indeks, 6 * ana + 4));
    eğer lit < 0 {
        lit < 0 iken {
            blok -= 1;
            lit += tb_u16(adres_ekle(boyutlar, 2 * blok)) + 1;
        }
    } yoksa {
        lit > tb_u16(adres_ekle(boyutlar, 2 * blok)) iken {
            lit -= tb_u16(adres_ekle(boyutlar, 2 * blok)) + 1;
            blok += 1;
        }
    }
    p := adres_ekle(ça(t, j, 2), blok << çs(t, j, 6));
    kod: u64 := tb_u64be(p);
    p = adres_ekle(p, 8);
    bitsay := 0;
    sim := 0;
    1 iken {
        l := m;
        kod < t.c_taban[j * 64 + l - m] iken {
            l += 1;
        }
        sim = tb_u16(adres_ekle(uzaklık, l * 2));
        sim += i64((kod - t.c_taban[j * 64 + l - m]) >> u64(64 - l));
        eğer lit < i64(u16_oku(sl, sim)) + 1 {
            kır;
        }
        lit -= i64(u16_oku(sl, sim)) + 1;
        kod = kod << u64(l);
        bitsay += l;
        eğer bitsay >= 32 {
            bitsay -= 32;
            kod = kod | (tb_u32be(p) << u64(bitsay));
            p = adres_ekle(p, 4);
        }
    }
    i64(u16_oku(sl, sim)) != 0 iken {
        w := adres_ekle(simpat, 3 * sim);
        s1 := ((bayt_oku(w, 1) & 0xf) << 8) | bayt_oku(w, 0);
        eğer lit < i64(u16_oku(sl, s1)) + 1 {
            sim = s1;
        } yoksa {
            lit -= i64(u16_oku(sl, s1)) + 1;
            sim = (bayt_oku(w, 2) << 4) | (bayt_oku(w, 1) >> 4);
        }
    }
    w := adres_ekle(simpat, 3 * sim);
    eğer t.dtz {
        dön ((bayt_oku(w, 1) & 0xf) << 8) | bayt_oku(w, 0);
    }
    dön bayt_oku(w, 0);
}

işlev tb_dosya_oku(yol: adres, boyut: adres): adres {
    utf := dizi(131080);
    f := dosya_aç_utf8(yol, "rb", utf, 131080);
    eğer f == 0 {
        dön 0;
    }
    dosya_konumla(f, 0, 2);
    n := dosya_konumu(f);
    dosya_konumla(f, 0, 0);
    eğer n <= 64 || n % 64 != 16 {
        dosya_kapat(f);
        dön 0;
    }
    p := dosya_eşle(f, n);
    eğer p == 0 {
        p = bellek_ayır(n);
        eğer p == 0 {
            dosya_kapat(f);
            dön 0;
        }
        eğer dosya_oku(p, n, f) != n {
            bellek_bırak(p);
            dosya_kapat(f);
            dön 0;
        }
        sayı_yaz(boyut, 0, -n);
    } yoksa {
        sayı_yaz(boyut, 0, n);
    }
    dosya_kapat(f);
    dön p;
}

işlev tb_tablo_hazırla(t: Tablo): i64 {
    eğer t.hazır {
        dön 1;
    }
    boy := yerel_dizi(i64, 1);
    p := tb_dosya_oku(t.yol, adres(boy));
    eğer p == 0 {
        t.hazır = -1;
        dön 0;
    }
    t.veri = p;
    t.eşlenmiş = seç(boy[0] > 0, 1, 0);
    t.boyut = mutlak(boy[0]);
    sihir := tb_u32(p);
    eğer (t.dtz == 0 && sihir != 0x5d23e871) || (t.dtz != 0 && sihir != 0xa50c66d7) {
        t.hazır = -1;
        dön 0;
    }
    t.bölünmüş = bayt_oku(p, 4) & 1;
    t.dosyalar = seç((bayt_oku(p, 4) & 2) != 0, 4, 1);
    d := adres_ekle(p, 5);
    q: adres := 0;
    eğer t.piyonlu == 0 {
        yinele(i := 0; i < t.num; i += 1) {
            v := bayt_oku(d, i + 1);
            t.parça[i] = u8(v & 0xf);
            t.parça[7 + i] = u8(v >> 4);
        }
        sıra0 := bayt_oku(d, 0) & 0xf;
        sıra1 := bayt_oku(d, 0) >> 4;
        tb_norm_taş(t, 0);
        t.boy[0] = tb_çarpan_taş(t, 0, sıra0);
        eğer t.dtz == 0 {
            tb_norm_taş(t, 1);
            t.boy[1] = tb_çarpan_taş(t, 1, sıra1);
        }
        d = adres_ekle(d, t.num + 1);
        eğer (t.num + 1 + 5) % 2 == 1 {
            d = adres_ekle(d, 1);
        }
        q = tb_çiftleri_kur(t, 0, d, t.boy[0], 0, seç(t.dtz == 0, 1, 0));
        t.bayrak[0] = bayt_oku(d, 0);
        d = q;
        eğer t.dtz == 0 && t.bölünmüş {
            q = tb_çiftleri_kur(t, 1, d, t.boy[1], 3, 1);
            d = q;
        }
        eğer t.dtz != 0 {
            t.harita = d;
            eğer (t.bayrak[0] & 2) != 0 {
                eğer (t.bayrak[0] & 16) == 0 {
                    yinele(i := 0; i < 4; i += 1) {
                        t.harita_idx[i] = (i64(adres_bitleri(d)) - i64(adres_bitleri(t.harita))) + 1;
                        d = adres_ekle(d, 1 + bayt_oku(d, 0));
                    }
                } yoksa {
                    yinele(i := 0; i < 4; i += 1) {
                        t.harita_idx[i] = ((i64(adres_bitleri(d)) - i64(adres_bitleri(t.harita))) + 2) / 2;
                        d = adres_ekle(d, 2 + 2 * tb_u16(d));
                    }
                }
            }
            eğer (i64(adres_bitleri(d)) - i64(adres_bitleri(p))) % 2 == 1 {
                d = adres_ekle(d, 1);
            }
        }
        ça_yaz(t, 0, 0, d);
        d = adres_ekle(d, t.büyüklük[0]);
        eğer t.dtz == 0 && t.bölünmüş {
            ça_yaz(t, 1, 0, d);
            d = adres_ekle(d, t.büyüklük[3]);
        }
        ça_yaz(t, 0, 1, d);
        d = adres_ekle(d, t.büyüklük[1]);
        eğer t.dtz == 0 && t.bölünmüş {
            ça_yaz(t, 1, 1, d);
            d = adres_ekle(d, t.büyüklük[4]);
        }
        d = adres_ekle(p, ((i64(adres_bitleri(d)) - i64(adres_bitleri(p))) + 63) & ~63);
        ça_yaz(t, 0, 2, d);
        d = adres_ekle(d, t.büyüklük[2]);
        eğer t.dtz == 0 && t.bölünmüş {
            d = adres_ekle(p, ((i64(adres_bitleri(d)) - i64(adres_bitleri(p))) + 63) & ~63);
            ça_yaz(t, 1, 2, d);
        }
        t.anahtar = tb_parça_anahtarı(t, 0, 0);
        t.ayna = tb_parça_anahtarı(t, 0, 1);
    } yoksa {
        s := 1 + seç(t.piyon1 > 0, 1, 0);
        yinele(f := 0; f < 4; f += 1) {
            sıra0 := bayt_oku(d, 0) & 0xf;
            sıra20 := seç(t.piyon1 != 0, bayt_oku(d, 1) & 0xf, 0xf);
            sıra1 := bayt_oku(d, 0) >> 4;
            sıra21 := seç(t.piyon1 != 0, bayt_oku(d, 1) >> 4, 0xf);
            yinele(i := 0; i < t.num; i += 1) {
                v := bayt_oku(d, i + s);
                t.parça[(f * 2) * 7 + i] = u8(v & 0xf);
                t.parça[(f * 2 + 1) * 7 + i] = u8(v >> 4);
            }
            tb_norm_piyon(t, f * 2);
            t.boy[f * 2] = tb_çarpan_piyon(t, f * 2, sıra0, sıra20, f);
            eğer t.dtz == 0 {
                tb_norm_piyon(t, f * 2 + 1);
                t.boy[f * 2 + 1] = tb_çarpan_piyon(t, f * 2 + 1, sıra1, sıra21, f);
            }
            d = adres_ekle(d, t.num + s);
        }
        eğer (i64(adres_bitleri(d)) - i64(adres_bitleri(p))) % 2 == 1 {
            d = adres_ekle(d, 1);
        }
        yinele(f := 0; f < t.dosyalar; f += 1) {
            q = tb_çiftleri_kur(t, f * 2, d, t.boy[f * 2], 6 * f, seç(t.dtz == 0, 1, 0));
            t.bayrak[f] = bayt_oku(d, 0);
            d = q;
            eğer t.dtz == 0 && t.bölünmüş {
                q = tb_çiftleri_kur(t, f * 2 + 1, d, t.boy[f * 2 + 1], 6 * f + 3, 1);
                d = q;
            }
        }
        eğer t.dtz != 0 {
            t.harita = d;
            yinele(f := 0; f < t.dosyalar; f += 1) {
                eğer (t.bayrak[f] & 2) != 0 {
                    eğer (t.bayrak[f] & 16) == 0 {
                        yinele(i := 0; i < 4; i += 1) {
                            t.harita_idx[f * 4 + i] = (i64(adres_bitleri(d)) - i64(adres_bitleri(t.harita))) + 1;
                            d = adres_ekle(d, 1 + bayt_oku(d, 0));
                        }
                    } yoksa {
                        eğer (i64(adres_bitleri(d)) - i64(adres_bitleri(p))) % 2 == 1 {
                            d = adres_ekle(d, 1);
                        }
                        yinele(i := 0; i < 4; i += 1) {
                            t.harita_idx[f * 4 + i] = ((i64(adres_bitleri(d)) - i64(adres_bitleri(t.harita))) + 2) / 2;
                            d = adres_ekle(d, 2 + 2 * tb_u16(d));
                        }
                    }
                }
            }
            eğer (i64(adres_bitleri(d)) - i64(adres_bitleri(p))) % 2 == 1 {
                d = adres_ekle(d, 1);
            }
        }
        yinele(f := 0; f < t.dosyalar; f += 1) {
            ça_yaz(t, f * 2, 0, d);
            d = adres_ekle(d, t.büyüklük[6 * f]);
            eğer t.dtz == 0 && t.bölünmüş {
                ça_yaz(t, f * 2 + 1, 0, d);
                d = adres_ekle(d, t.büyüklük[6 * f + 3]);
            }
        }
        yinele(f := 0; f < t.dosyalar; f += 1) {
            ça_yaz(t, f * 2, 1, d);
            d = adres_ekle(d, t.büyüklük[6 * f + 1]);
            eğer t.dtz == 0 && t.bölünmüş {
                ça_yaz(t, f * 2 + 1, 1, d);
                d = adres_ekle(d, t.büyüklük[6 * f + 4]);
            }
        }
        yinele(f := 0; f < t.dosyalar; f += 1) {
            d = adres_ekle(p, ((i64(adres_bitleri(d)) - i64(adres_bitleri(p))) + 63) & ~63);
            ça_yaz(t, f * 2, 2, d);
            d = adres_ekle(d, t.büyüklük[6 * f + 2]);
            eğer t.dtz == 0 && t.bölünmüş {
                d = adres_ekle(p, ((i64(adres_bitleri(d)) - i64(adres_bitleri(p))) + 63) & ~63);
                ça_yaz(t, f * 2 + 1, 2, d);
                d = adres_ekle(d, t.büyüklük[6 * f + 5]);
            }
        }
    }
    t.hazır = 1;
    dön 1;
}

işlev tb_tablo_bul(anahtar: u64, dtz: i64): i64 {
    yinele(i := 0; i < tb_sayısı; i += 1) {
        t := tb_tablolar[i];
        eğer t.dtz == dtz && (t.anahtar == anahtar || t.ayna == anahtar) {
            dön i;
        }
    }
    dön - 1;
}

işlev tb_taşları_diz(k: Konum, t: Tablo, yuva: i64, başla: i64, cayna: i64, ayna: i64, pos: adres): i64 {
    i := başla;
    i < t.num iken {
        pc := i64(t.parça[yuva * 7 + i]);
        tür_ := pc & 7;
        renk_ := ((pc ^ cayna) >> 3) & 1;
        bb: u64 := k.bit_tahtası[renk_ * 6 + tür_];
        bb != u64(0) iken {
            s := ilk_bit(bb);
            bb = bb &(bb - u64(1));
            sayı_yaz(pos, i, s ^ ayna);
            i += 1;
        }
    }
    dön i;
}

işlev tb_taraf_seç(k: Konum, t: Tablo, anahtar: u64, cayna: adres, ayna: adres): i64 {
    eğer !t.simetrik {
        eğer anahtar != t.anahtar {
            sayı_yaz(cayna, 0, 8);
            sayı_yaz(ayna, 0, 0x38);
            dön seç(k.sıra == 0, 1, 0);
        }
        sayı_yaz(cayna, 0, 0);
        sayı_yaz(ayna, 0, 0);
        dön seç(k.sıra != 0, 1, 0);
    }
    sayı_yaz(cayna, 0, seç(k.sıra == 0, 0, 8));
    sayı_yaz(ayna, 0, seç(k.sıra == 0, 0, 0x38));
    dön 0;
}

işlev tb_wdl_tablo(k: Konum): i64 {
    eğer bit_say(dolu(k)) == 2 {
        dön 0;
    }
    anahtar := tb_konum_anahtarı(k);
    ti := tb_tablo_bul(anahtar, 0);
    eğer ti < 0 {
        dön 3;
    }
    t := tb_tablolar[ti];
    eğer !t.hazır {
        kilit_al(&tb_kilit);
        tb_tablo_hazırla(t);
        kilit_bırak(&tb_kilit);
    }
    eğer t.hazır < 0 {
        dön 3;
    }
    cayna := yerel_dizi(i64, 1);
    ayna := yerel_dizi(i64, 1);
    pos := yerel_dizi(i64, 8);
    taraf := tb_taraf_seç(k, t, anahtar, adres(cayna), adres(ayna));
    eğer t.piyonlu == 0 {
        tb_taşları_diz(k, t, taraf, 0, cayna[0], 0, adres(pos));
        idx := tb_taş_kodla(t, taraf, adres(pos));
        dön tb_çöz(t, taraf, idx) - 2;
    }
    pc := i64(t.parça[0]) ^ cayna[0];
    bb: u64 := k.bit_tahtası[((pc >> 3) & 1) * 6 + (pc & 7)];
    i := 0;
    bb != u64(0) iken {
        s := ilk_bit(bb);
        bb = bb &(bb - u64(1));
        pos[i] = s ^ ayna[0];
        i += 1;
    }
    f := tb_piyon_dosyası(t, adres(pos));
    yuva := f * 2 + taraf;
    tb_taşları_diz(k, t, yuva, i, cayna[0], ayna[0], adres(pos));
    idx := tb_piyon_kodla(t, yuva, adres(pos));
    dön tb_çöz(t, yuva, idx) - 2;
}

işlev tb_dtz_tablo(k: Konum, wdl: i64, başarı: adres): i64 {
    anahtar := tb_konum_anahtarı(k);
    ti := tb_tablo_bul(anahtar, 1);
    eğer ti < 0 {
        sayı_yaz(başarı, 0, -2);
        dön 0;
    }
    t := tb_tablolar[ti];
    eğer !t.hazır {
        kilit_al(&tb_kilit);
        tb_tablo_hazırla(t);
        kilit_bırak(&tb_kilit);
    }
    eğer t.hazır < 0 {
        sayı_yaz(başarı, 0, -2);
        dön 0;
    }
    cayna := yerel_dizi(i64, 1);
    ayna := yerel_dizi(i64, 1);
    pos := yerel_dizi(i64, 8);
    taraf := tb_taraf_seç(k, t, anahtar, adres(cayna), adres(ayna));
    sonuç := 0;
    f := 0;
    eğer t.piyonlu == 0 {
        eğer (t.bayrak[0] & 1) != taraf && !t.simetrik {
            sayı_yaz(başarı, 0, -1);
            dön 0;
        }
        tb_taşları_diz(k, t, 0, 0, cayna[0], 0, adres(pos));
        idx := tb_taş_kodla(t, 0, adres(pos));
        sonuç = tb_çöz(t, 0, idx);
    } yoksa {
        pc := i64(t.parça[0]) ^ cayna[0];
        bb: u64 := k.bit_tahtası[((pc >> 3) & 1) * 6 + (pc & 7)];
        i := 0;
        bb != u64(0) iken {
            s := ilk_bit(bb);
            bb = bb &(bb - u64(1));
            pos[i] = s ^ ayna[0];
            i += 1;
        }
        f = tb_piyon_dosyası(t, adres(pos));
        eğer (t.bayrak[f] & 1) != taraf {
            sayı_yaz(başarı, 0, -1);
            dön 0;
        }
        tb_taşları_diz(k, t, f * 2, i, cayna[0], ayna[0], adres(pos));
        idx := tb_piyon_kodla(t, f * 2, adres(pos));
        sonuç = tb_çöz(t, f * 2, idx);
    }
    bayrak := t.bayrak[f];
    eğer (bayrak & 2) != 0 {
        hi := t.harita_idx[f * 4 + tb_wdl_harita[wdl + 2]];
        eğer (bayrak & 16) == 0 {
            sonuç = bayt_oku(t.harita, hi + sonuç);
        } yoksa {
            sonuç = tb_u16(adres_ekle(t.harita, 2 * (hi + sonuç)));
        }
    }
    eğer (bayrak & tb_pa_bayrak[wdl + 2]) == 0 || (wdl & 1) != 0 {
        sonuç *= 2;
    }
    sayı_yaz(başarı, 0, 1);
    dön sonuç;
}

işlev tb_wdl_ab(k: Konum, alfa: i64, beta: i64, başarı: adres): i64 {
    l := yerel(Hamleler);
    yasal_alışlar(k, l);
    g := yerel(İz);
    alt := yerel_dizi(i64, 1);
    yinele(i := 0; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        eğer hamle_türü(h) == GEÇERKEN || alınan_taş(k, h) == 0 {
            sürdür;
        }
        ilerle(k, h, g);
        v := -tb_wdl_ab(k, -beta, -alfa, adres(alt));
        geri(k, g);
        eğer v == -3 || v == 3 {
            dön 3;
        }
        eğer v > alfa {
            eğer v >= beta {
                sayı_yaz(başarı, 0, 2);
                dön v;
            }
            alfa = v;
        }
    }
    v := tb_wdl_tablo(k);
    eğer v == 3 {
        dön 3;
    }
    eğer alfa >= v {
        sayı_yaz(başarı, 0, 1 + seç(alfa > 0, 1, 0));
        dön alfa;
    }
    sayı_yaz(başarı, 0, 1);
    dön v;
}

işlev tb_geçerken_var(k: Konum): i64 {
    l := yerel(Hamleler);
    yasal_hamleler(k, l);
    yinele(i := 0; i < l.adet; i += 1) {
        eğer hamle_türü(i64(l.hamle[i])) == GEÇERKEN {
            dön 1;
        }
    }
    dön 0;
}

işlev tb_wdl(k: Konum): i64 {
    eğer k.rok != 0 {
        dön 3;
    }
    eğer bit_say(dolu(k)) > tb_en_büyük + 1 {
        dön 3;
    }
    eğer bit_say(dolu(k)) == 2 {
        dön 0;
    }
    başarı := yerel_dizi(i64, 1);
    v := tb_wdl_ab(k, -2, 2, adres(başarı));
    eğer v == 3 {
        dön 3;
    }
    eğer k.geçer < 0 {
        dön v;
    }
    l := yerel(Hamleler);
    yasal_hamleler(k, l);
    g := yerel(İz);
    v1 := -3;
    başka := 0;
    yinele(i := 0; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        eğer hamle_türü(h) != GEÇERKEN {
            başka = 1;
            sürdür;
        }
        ilerle(k, h, g);
        v0 := -tb_wdl_ab(k, -2, 2, adres(başarı));
        geri(k, g);
        eğer v0 == -3 || v0 == 3 {
            dön 3;
        }
        eğer v0 > v1 {
            v1 = v0;
        }
    }
    eğer v1 > -3 {
        eğer v1 >= v {
            v = v1;
        } yoksa eğer v == 0 && !başka {
            v = v1;
        }
    }
    dön v;
}

işlev tb_sıfırlama_öncesi(wdl: i64): i64 {
    dön seç(wdl > 0, 1, seç(wdl < 0, -1, 0)) * seç(mutlak(wdl) == 2, 1, 101);
}

işlev tb_mat_mı(k: Konum): i64 {
    l := yerel(Hamleler);
    yasal_hamleler(k, l);
    dön l.adet == 0 && şah_tehditte(k);
}

işlev tb_dtz_geçerkensiz(k: Konum): i64 {
    başarı := yerel_dizi(i64, 1);
    wdl := tb_wdl_ab(k, -2, 2, adres(başarı));
    eğer wdl == 3 {
        dön 0x7fff;
    }
    eğer wdl == 0 {
        dön 0;
    }
    dost_piyonsuz := (k.renkler[k.sıra] & ~k.bit_tahtası[k.sıra * 6 + 1]) == u64(0);
    eğer başarı[0] == 2 || dost_piyonsuz {
        dön tb_sıfırlama_öncesi(wdl);
    }
    l := yerel(Hamleler);
    g := yerel(İz);
    eğer wdl > 0 {
        yasal_hamleler(k, l);
        yinele(i := 0; i < l.adet; i += 1) {
            h := i64(l.hamle[i]);
            eğer tür(i64(k.tahta[kaynak(h)])) != 1 || alınan_taş(k, h) != 0 || hamle_türü(h) == GEÇERKEN {
                sürdür;
            }
            ilerle(k, h, g);
            v := -tb_wdl(k);
            geri(k, g);
            eğer v == -3 || v == 3 {
                dön 0x7fff;
            }
            eğer v == wdl {
                dön seç(v == 2, 1, 101);
            }
        }
    }
    ok := yerel_dizi(i64, 1);
    dtz := tb_dtz_tablo(k, wdl, adres(ok));
    eğer ok[0] == -2 {
        dön 0x7fff;
    }
    eğer ok[0] >= 0 {
        dön tb_sıfırlama_öncesi(wdl) + seç(wdl > 0, dtz, -dtz);
    }
    yasal_hamleler(k, l);
    eğer wdl > 0 {
        eniyi := 0xffff;
        yinele(i := 0; i < l.adet; i += 1) {
            h := i64(l.hamle[i]);
            eğer tür(i64(k.tahta[kaynak(h)])) == 1 || alınan_taş(k, h) != 0 || hamle_türü(h) == GEÇERKEN {
                sürdür;
            }
            ilerle(k, h, g);
            v := -tb_dtz(k);
            mat := v == 1 && tb_mat_mı(k);
            geri(k, g);
            eğer v == -0x7fff || v == 0x7fff {
                dön 0x7fff;
            }
            eğer mat {
                eniyi = 1;
            } yoksa eğer v > 0 && v + 1 < eniyi {
                eniyi = v + 1;
            }
        }
        dön eniyi;
    }
    eniyi := -1;
    yinele(i := 0; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        ilerle(k, h, g);
        v := 0;
        eğer k.elli == 0 {
            eğer wdl == -2 {
                v = -1;
            } yoksa {
                w := tb_wdl_ab(k, 1, 2, adres(başarı));
                eğer w == 3 {
                    geri(k, g);
                    dön 0x7fff;
                }
                v = seç(w == 2, 0, -101);
            }
        } yoksa {
            d := tb_dtz(k);
            eğer d == 0x7fff || d == -0x7fff {
                geri(k, g);
                dön 0x7fff;
            }
            v = -d - 1;
        }
        geri(k, g);
        eğer v < eniyi {
            eniyi = v;
        }
    }
    dön eniyi;
}

işlev tb_dtz(k: Konum): i64 {
    eğer k.rok != 0 || bit_say(dolu(k)) > tb_en_büyük {
        dön 0x7fff;
    }
    v := tb_dtz_geçerkensiz(k);
    eğer v == 0x7fff || k.geçer < 0 {
        dön v;
    }
    l := yerel(Hamleler);
    yasal_hamleler(k, l);
    g := yerel(İz);
    başarı := yerel_dizi(i64, 1);
    v1 := -3;
    başka := 0;
    yinele(i := 0; i < l.adet; i += 1) {
        h := i64(l.hamle[i]);
        eğer hamle_türü(h) != GEÇERKEN {
            başka = 1;
            sürdür;
        }
        ilerle(k, h, g);
        v0 := -tb_wdl_ab(k, -2, 2, adres(başarı));
        geri(k, g);
        eğer v0 == -3 || v0 == 3 {
            dön 0x7fff;
        }
        eğer v0 > v1 {
            v1 = v0;
        }
    }
    eğer v1 > -3 {
        v1 = seç(v1 > 0, 1, seç(v1 < 0, -1, 0)) * seç(mutlak(v1) == 2, 1, 101);
        eğer v < -100 {
            eğer v1 >= 0 {
                v = v1;
            }
        } yoksa eğer v < 0 {
            eğer v1 >= 0 || v1 < -100 {
                v = v1;
            }
        } yoksa eğer v > 100 {
            eğer v1 > 0 {
                v = v1;
            }
        } yoksa eğer v > 0 {
            eğer v1 == 1 {
                v = v1;
            }
        } yoksa eğer v1 >= 0 {
            v = v1;
        } yoksa eğer !başka {
            v = v1;
        }
    }
    dön v;
}

işlev tb_kaydet(ad: adres, dtz: i64): i64 {
    eğer tb_sayısı >= 3300 {
        dön 0;
    }
    yol := bellek_ayır(4096);
    u := metin_uzunluğu(tb_yol);
    bellek_kopyala(yol, tb_yol, u);
    bayt_yaz(yol, u, 47);
    u += 1;
    n := metin_uzunluğu(ad);
    bellek_kopyala(adres_ekle(yol, u), ad, n);
    u += n;
    bellek_kopyala(adres_ekle(yol, u), seç(dtz, ".rtbz", ".rtbw"), 6);
    utf := dizi(131080);
    f := dosya_aç_utf8(yol, "rb", utf, 131080);
    eğer f == 0 {
        bellek_bırak(yol);
        dön 0;
    }
    dosya_kapat(f);
    t := tb_tablolar[tb_sayısı];
    bellek_sıfırla(adres(t), boyut(Tablo));
    t.yol = yol;
    t.dtz = dtz;
    t.cyer = bellek_ayır(8 * 16 * 8);
    bellek_sıfırla(t.cyer, 8 * 16 * 8);
    a: u64 := u64(0);
    renk_ := 0;
    beyaz_p := 0;
    siyah_p := 0;
    tekler := 0;
    ayrı := yerel_dizi(i64, 14);
    yinele(i := 0; i < 14; i += 1) {
        ayrı[i] = 0;
    }
    yinele(i := 0; i < n; i += 1) {
        c := bayt_oku(ad, i);
        eğer c == 118 {
            renk_ = 1;
            sürdür;
        }
        tür_ := seç(c == 75, 6, seç(c == 81, 5, seç(c == 82, 4, seç(c == 66, 3, seç(c == 78, 2, 1)))));
        a = tb_anahtar_ekle(a, renk_, tür_, 1);
        ayrı[renk_ * 7 + tür_] += 1;
        eğer tür_ == 1 {
            eğer renk_ == 0 {
                beyaz_p += 1;
            } yoksa {
                siyah_p += 1;
            }
        }
    }
    t.num = n - 1;
    t.anahtar = a;
    t.ayna = tb_anahtar_ayna(a);
    t.simetrik = t.anahtar == t.ayna;
    t.piyonlu = beyaz_p + siyah_p > 0;
    eğer t.piyonlu {
        t.piyon0 = beyaz_p;
        t.piyon1 = siyah_p;
        eğer t.piyon1 > 0 && (t.piyon0 == 0 || t.piyon1 < t.piyon0) {
            x := t.piyon0;
            t.piyon0 = t.piyon1;
            t.piyon1 = x;
        }
    } yoksa {
        yinele(i := 0; i < 14; i += 1) {
            eğer ayrı[i] == 1 {
                tekler += 1;
            }
        }
        t.kodlama = seç(tekler >= 3, 0, 2);
    }
    tb_sayısı += 1;
    eğer t.num > tb_en_büyük {
        tb_en_büyük = t.num;
    }
    dön 1;
}

işlev tb_adı_yaz(b: adres, w: adres, wn: i64, bl: adres, bn: i64) {
    n := 0;
    bayt_yaz(b, n, 75);
    n += 1;
    yinele(i := 0; i < wn; i += 1) {
        bayt_yaz(b, n, bayt_oku(w, i));
        n += 1;
    }
    bayt_yaz(b, n, 118);
    n += 1;
    bayt_yaz(b, n, 75);
    n += 1;
    yinele(i := 0; i < bn; i += 1) {
        bayt_yaz(b, n, bayt_oku(bl, i));
        n += 1;
    }
    bayt_yaz(b, n, 0);
}

işlev tb_yükle(yol: adres): i64 {
    tb_sabitleri_kur();
    tb_sayısı = 0;
    tb_en_büyük = 0;
    eğer adres(tb_tablolar) == 0 {
        tb_tablolar = yeni_dizi(Tablo, 3300);
        eğer adres(tb_tablolar) == 0 {
            dön 0;
        }
    }
    eğer tb_yol != 0 {
        bellek_bırak(tb_yol);
    }
    n := metin_uzunluğu(yol);
    tb_yol = bellek_ayır(n + 1);
    bellek_kopyala(tb_yol, yol, n + 1);
    harfler := "QRBNP";
    w := dizi(8);
    bl := dizi(8);
    ad := dizi(16);
    yinele(wn := 0; wn <= 5; wn += 1) {
        yinele(bn := 0; bn <= wn; bn += 1) {
            eğer 2 + wn + bn > 7 {
                sürdür;
            }
            wk := yerel_dizi(i64, 8);
            yinele(i := 0; i < wn; i += 1) {
                wk[i] = 0;
            }
            1 iken {
                bk := yerel_dizi(i64, 8);
                yinele(i := 0; i < bn; i += 1) {
                    bk[i] = 0;
                }
                1 iken {
                    yinele(i := 0; i < wn; i += 1) {
                        bayt_yaz(w, i, bayt_oku(harfler, wk[i]));
                    }
                    yinele(i := 0; i < bn; i += 1) {
                        bayt_yaz(bl, i, bayt_oku(harfler, bk[i]));
                    }
                    tb_adı_yaz(ad, w, wn, bl, bn);
                    eğer tb_kaydet(ad, 0) {
                        tb_kaydet(ad, 1);
                    }
                    j := bn - 1;
                    j >= 0 && bk[j] == 4 iken {
                        j -= 1;
                    }
                    eğer j < 0 {
                        kır;
                    }
                    bk[j] += 1;
                    yinele(i := j + 1; i < bn; i += 1) {
                        bk[i] = bk[j];
                    }
                }
                j := wn - 1;
                j >= 0 && wk[j] == 4 iken {
                    j -= 1;
                }
                eğer j < 0 {
                    kır;
                }
                wk[j] += 1;
                yinele(i := j + 1; i < wn; i += 1) {
                    wk[i] = wk[j];
                }
            }
        }
    }
    dön tb_sayısı;
}

işlev tb_boşalt() {
    yinele(i := 0; i < tb_sayısı; i += 1) {
        t := tb_tablolar[i];
        eğer t.veri != 0 {
            eğer t.eşlenmiş {
                dosya_eşlemeyi_bırak(t.veri, t.boyut);
            } yoksa {
                bellek_bırak(t.veri);
            }
            t.veri = 0;
        }
        eğer t.cyer != 0 {
            yinele(j := 0; j < 8; j += 1) {
                eğer ça(t, j, 4) != 0 {
                    bellek_bırak(ça(t, j, 4));
                }
            }
            bellek_bırak(t.cyer);
            t.cyer = 0;
        }
        eğer t.yol != 0 {
            bellek_bırak(t.yol);
            t.yol = 0;
        }
        t.hazır = 0;
    }
    tb_sayısı = 0;
    tb_en_büyük = 0;
}

işlev tb_kök_kısıtla(): i64 {
    eğer tb_sayısı == 0 || oyun.rok != 0 || kök_sayısı <= 1 || bit_say(dolu(oyun)) > tb_en_büyük {
        dön 0;
    }
    g := yerel(İz);
    sıra := yerel_dizi(i64, 512);
    en_yüksek := -2000000;
    yinele(i := 0; i < kök_sayısı; i += 1) {
        h := kökler[i].hamle;
        ilerle(oyun, h, g);
        sıfırlayan := oyun.elli == 0;
        v := 0;
        eğer sıfırlayan {
            w := -tb_wdl(oyun);
            eğer w == -3 || w == 3 {
                geri(oyun, g);
                dön 0;
            }
            v = tb_sıfırlama_öncesi(w);
        } yoksa {
            d := tb_dtz(oyun);
            eğer d == 0x7fff || d == -0x7fff {
                geri(oyun, g);
                dön 0;
            }
            v = -d;
            eğer v > 0 {
                v += 1;
            } yoksa eğer v < 0 {
                v -= 1;
            }
        }
        geri(oyun, g);
        r := 0;
        eğer v > 0 {
            r = seç(v + oyun.elli <= 99, 1000 - v, 0);
        } yoksa eğer v < 0 {
            r = seç(-v + oyun.elli < 100, -1000 - v, 0);
        }
        sıra[i] = r;
        eğer r > en_yüksek {
            en_yüksek = r;
        }
    }
    yeni := 0;
    yinele(i := 0; i < kök_sayısı; i += 1) {
        eğer sıra[i] == en_yüksek {
            kökler[yeni].hamle = kökler[i].hamle;
            yeni += 1;
        }
    }
    elenen := kök_sayısı - yeni;
    kök_sayısı = yeni;
    tb_kök_puanı = seç(en_yüksek > 0, TB_KAZANÇ, seç(en_yüksek < 0, -TB_KAZANÇ, 0));
    kilit_al(&çıktı_kilidi);
    yaz("info string tablebase kok: ");
    rakam(yeni);
    yaz(" hamle, sira ");
    rakam(en_yüksek);
    satır_sonu();
    dosya_boşalt(çıktı);
    kilit_bırak(&çıktı_kilidi);
    dön elenen > 0;
}

işlev tb_sonda_yaz(k: Konum) {
    kilit_al(&çıktı_kilidi);
    eğer tb_sayısı == 0 {
        metin_satırı("info string tablebase yuklu degil");
    } yoksa {
        w := tb_wdl(k);
        yaz("info string tb wdl ");
        eğer w == 3 {
            yaz("yok");
        } yoksa {
            rakam(w);
            d := tb_dtz(k);
            yaz(" dtz ");
            eğer d == 0x7fff {
                yaz("yok");
            } yoksa {
                rakam(d);
            }
        }
        satır_sonu();
    }
    dosya_boşalt(çıktı);
    kilit_bırak(&çıktı_kilidi);
}
tablo kitap_rastgele: u64[781] = {
    u64(0x9d39247e33776d41), u64(0x2af7398005aaa5c7), u64(0x44db015024623547), u64(0x9c15f73e62a76ae2),
    u64(0x75834465489c0c89), u64(0x3290ac3a203001bf), u64(0x0fbbad1f61042279), u64(0xe83a908ff2fb60ca),
    u64(0x0d7e765d58755c10), u64(0x1a083822ceafe02d), u64(0x9605d5f0e25ec3b0), u64(0xd021ff5cd13a2ed5),
    u64(0x40bdf15d4a672e32), u64(0x011355146fd56395), u64(0x5db4832046f3d9e5), u64(0x239f8b2d7ff719cc),
    u64(0x05d1a1ae85b49aa1), u64(0x679f848f6e8fc971), u64(0x7449bbff801fed0b), u64(0x7d11cdb1c3b7adf0),
    u64(0x82c7709e781eb7cc), u64(0xf3218f1c9510786c), u64(0x331478f3af51bbe6), u64(0x4bb38de5e7219443),
    u64(0xaa649c6ebcfd50fc), u64(0x8dbd98a352afd40b), u64(0x87d2074b81d79217), u64(0x19f3c751d3e92ae1),
    u64(0xb4ab30f062b19abf), u64(0x7b0500ac42047ac4), u64(0xc9452ca81a09d85d), u64(0x24aa6c514da27500),
    u64(0x4c9f34427501b447), u64(0x14a68fd73c910841), u64(0xa71b9b83461cbd93), u64(0x03488b95b0f1850f),
    u64(0x637b2b34ff93c040), u64(0x09d1bc9a3dd90a94), u64(0x3575668334a1dd3b), u64(0x735e2b97a4c45a23),
    u64(0x18727070f1bd400b), u64(0x1fcbacd259bf02e7), u64(0xd310a7c2ce9b6555), u64(0xbf983fe0fe5d8244),
    u64(0x9f74d14f7454a824), u64(0x51ebdc4ab9ba3035), u64(0x5c82c505db9ab0fa), u64(0xfcf7fe8a3430b241),
    u64(0x3253a729b9ba3dde), u64(0x8c74c368081b3075), u64(0xb9bc6c87167c33e7), u64(0x7ef48f2b83024e20),
    u64(0x11d505d4c351bd7f), u64(0x6568fca92c76a243), u64(0x4de0b0f40f32a7b8), u64(0x96d693460cc37e5d),
    u64(0x42e240cb63689f2f), u64(0x6d2bdcdae2919661), u64(0x42880b0236e4d951), u64(0x5f0f4a5898171bb6),
    u64(0x39f890f579f92f88), u64(0x93c5b5f47356388b), u64(0x63dc359d8d231b78), u64(0xec16ca8aea98ad76),
    u64(0x5355f900c2a82dc7), u64(0x07fb9f855a997142), u64(0x5093417aa8a7ed5e), u64(0x7bcbc38da25a7f3c),
    u64(0x19fc8a768cf4b6d4), u64(0x637a7780decfc0d9), u64(0x8249a47aee0e41f7), u64(0x79ad695501e7d1e8),
    u64(0x14acbaf4777d5776), u64(0xf145b6beccdea195), u64(0xdabf2ac8201752fc), u64(0x24c3c94df9c8d3f6),
    u64(0xbb6e2924f03912ea), u64(0x0ce26c0b95c980d9), u64(0xa49cd132bfbf7cc4), u64(0xe99d662af4243939),
    u64(0x27e6ad7891165c3f), u64(0x8535f040b9744ff1), u64(0x54b3f4fa5f40d873), u64(0x72b12c32127fed2b),
    u64(0xee954d3c7b411f47), u64(0x9a85ac909a24eaa1), u64(0x70ac4cd9f04f21f5), u64(0xf9b89d3e99a075c2),
    u64(0x87b3e2b2b5c907b1), u64(0xa366e5b8c54f48b8), u64(0xae4a9346cc3f7cf2), u64(0x1920c04d47267bbd),
    u64(0x87bf02c6b49e2ae9), u64(0x092237ac237f3859), u64(0xff07f64ef8ed14d0), u64(0x8de8dca9f03cc54e),
    u64(0x9c1633264db49c89), u64(0xb3f22c3d0b0b38ed), u64(0x390e5fb44d01144b), u64(0x5bfea5b4712768e9),
    u64(0x1e1032911fa78984), u64(0x9a74acb964e78cb3), u64(0x4f80f7a035dafb04), u64(0x6304d09a0b3738c4),
    u64(0x2171e64683023a08), u64(0x5b9b63eb9ceff80c), u64(0x506aacf489889342), u64(0x1881afc9a3a701d6),
    u64(0x6503080440750644), u64(0xdfd395339cdbf4a7), u64(0xef927dbcf00c20f2), u64(0x7b32f7d1e03680ec),
    u64(0xb9fd7620e7316243), u64(0x05a7e8a57db91b77), u64(0xb5889c6e15630a75), u64(0x4a750a09ce9573f7),
    u64(0xcf464cec899a2f8a), u64(0xf538639ce705b824), u64(0x3c79a0ff5580ef7f), u64(0xede6c87f8477609d),
    u64(0x799e81f05bc93f31), u64(0x86536b8cf3428a8c), u64(0x97d7374c60087b73), u64(0xa246637cff328532),
    u64(0x043fcae60cc0eba0), u64(0x920e449535dd359e), u64(0x70eb093b15b290cc), u64(0x73a1921916591cbd),
    u64(0x56436c9fe1a1aa8d), u64(0xefac4b70633b8f81), u64(0xbb215798d45df7af), u64(0x45f20042f24f1768),
    u64(0x930f80f4e8eb7462), u64(0xff6712ffcfd75ea1), u64(0xae623fd67468aa70), u64(0xdd2c5bc84bc8d8fc),
    u64(0x7eed120d54cf2dd9), u64(0x22fe545401165f1c), u64(0xc91800e98fb99929), u64(0x808bd68e6ac10365),
    u64(0xdec468145b7605f6), u64(0x1bede3a3aef53302), u64(0x43539603d6c55602), u64(0xaa969b5c691ccb7a),
    u64(0xa87832d392efee56), u64(0x65942c7b3c7e11ae), u64(0xded2d633cad004f6), u64(0x21f08570f420e565),
    u64(0xb415938d7da94e3c), u64(0x91b859e59ecb6350), u64(0x10cff333e0ed804a), u64(0x28aed140be0bb7dd),
    u64(0xc5cc1d89724fa456), u64(0x5648f680f11a2741), u64(0x2d255069f0b7dab3), u64(0x9bc5a38ef729abd4),
    u64(0xef2f054308f6a2bc), u64(0xaf2042f5cc5c2858), u64(0x480412bab7f5be2a), u64(0xaef3af4a563dfe43),
    u64(0x19afe59ae451497f), u64(0x52593803dff1e840), u64(0xf4f076e65f2ce6f0), u64(0x11379625747d5af3),
    u64(0xbce5d2248682c115), u64(0x9da4243de836994f), u64(0x066f70b33fe09017), u64(0x4dc4de189b671a1c),
    u64(0x51039ab7712457c3), u64(0xc07a3f80c31fb4b4), u64(0xb46ee9c5e64a6e7c), u64(0xb3819a42abe61c87),
    u64(0x21a007933a522a20), u64(0x2df16f761598aa4f), u64(0x763c4a1371b368fd), u64(0xf793c46702e086a0),
    u64(0xd7288e012aeb8d31), u64(0xde336a2a4bc1c44b), u64(0x0bf692b38d079f23), u64(0x2c604a7a177326b3),
    u64(0x4850e73e03eb6064), u64(0xcfc447f1e53c8e1b), u64(0xb05ca3f564268d99), u64(0x9ae182c8bc9474e8),
    u64(0xa4fc4bd4fc5558ca), u64(0xe755178d58fc4e76), u64(0x69b97db1a4c03dfe), u64(0xf9b5b7c4acc67c96),
    u64(0xfc6a82d64b8655fb), u64(0x9c684cb6c4d24417), u64(0x8ec97d2917456ed0), u64(0x6703df9d2924e97e),
    u64(0xc547f57e42a7444e), u64(0x78e37644e7cad29e), u64(0xfe9a44e9362f05fa), u64(0x08bd35cc38336615),
    u64(0x9315e5eb3a129ace), u64(0x94061b871e04df75), u64(0xdf1d9f9d784ba010), u64(0x3bba57b68871b59d),
    u64(0xd2b7adeeded1f73f), u64(0xf7a255d83bc373f8), u64(0xd7f4f2448c0ceb81), u64(0xd95be88cd210ffa7),
    u64(0x336f52f8ff4728e7), u64(0xa74049dac312ac71), u64(0xa2f61bb6e437fdb5), u64(0x4f2a5cb07f6a35b3),
    u64(0x87d380bda5bf7859), u64(0x16b9f7e06c453a21), u64(0x7ba2484c8a0fd54e), u64(0xf3a678cad9a2e38c),
    u64(0x39b0bf7dde437ba2), u64(0xfcaf55c1bf8a4424), u64(0x18fcf680573fa594), u64(0x4c0563b89f495ac3),
    u64(0x40e087931a00930d), u64(0x8cffa9412eb642c1), u64(0x68ca39053261169f), u64(0x7a1ee967d27579e2),
    u64(0x9d1d60e5076f5b6f), u64(0x3810e399b6f65ba2), u64(0x32095b6d4ab5f9b1), u64(0x35cab62109dd038a),
    u64(0xa90b24499fcfafb1), u64(0x77a225a07cc2c6bd), u64(0x513e5e634c70e331), u64(0x4361c0ca3f692f12),
    u64(0xd941aca44b20a45b), u64(0x528f7c8602c5807b), u64(0x52ab92beb9613989), u64(0x9d1dfa2efc557f73),
    u64(0x722ff175f572c348), u64(0x1d1260a51107fe97), u64(0x7a249a57ec0c9ba2), u64(0x04208fe9e8f7f2d6),
    u64(0x5a110c6058b920a0), u64(0x0cd9a497658a5698), u64(0x56fd23c8f9715a4c), u64(0x284c847b9d887aae),
    u64(0x04feabfbbdb619cb), u64(0x742e1e651c60ba83), u64(0x9a9632e65904ad3c), u64(0x881b82a13b51b9e2),
    u64(0x506e6744cd974924), u64(0xb0183db56ffc6a79), u64(0x0ed9b915c66ed37e), u64(0x5e11e86d5873d484),
    u64(0xf678647e3519ac6e), u64(0x1b85d488d0f20cc5), u64(0xdab9fe6525d89021), u64(0x0d151d86adb73615),
    u64(0xa865a54edcc0f019), u64(0x93c42566aef98ffb), u64(0x99e7afeabe000731), u64(0x48cbff086ddf285a),
    u64(0x7f9b6af1ebf78baf), u64(0x58627e1a149bba21), u64(0x2cd16e2abd791e33), u64(0xd363eff5f0977996),
    u64(0x0ce2a38c344a6eed), u64(0x1a804aadb9cfa741), u64(0x907f30421d78c5de), u64(0x501f65edb3034d07),
    u64(0x37624ae5a48fa6e9), u64(0x957baf61700cff4e), u64(0x3a6c27934e31188a), u64(0xd49503536abca345),
    u64(0x088e049589c432e0), u64(0xf943aee7febf21b8), u64(0x6c3b8e3e336139d3), u64(0x364f6ffa464ee52e),
    u64(0xd60f6dcedc314222), u64(0x56963b0dca418fc0), u64(0x16f50edf91e513af), u64(0xef1955914b609f93),
    u64(0x565601c0364e3228), u64(0xecb53939887e8175), u64(0xbac7a9a18531294b), u64(0xb344c470397bba52),
    u64(0x65d34954daf3cebd), u64(0xb4b81b3fa97511e2), u64(0xb422061193d6f6a7), u64(0x071582401c38434d),
    u64(0x7a13f18bbedc4ff5), u64(0xbc4097b116c524d2), u64(0x59b97885e2f2ea28), u64(0x99170a5dc3115544),
    u64(0x6f423357e7c6a9f9), u64(0x325928ee6e6f8794), u64(0xd0e4366228b03343), u64(0x565c31f7de89ea27),
    u64(0x30f5611484119414), u64(0xd873db391292ed4f), u64(0x7bd94e1d8e17debc), u64(0xc7d9f16864a76e94),
    u64(0x947ae053ee56e63c), u64(0xc8c93882f9475f5f), u64(0x3a9bf55ba91f81ca), u64(0xd9a11fbb3d9808e4),
    u64(0x0fd22063edc29fca), u64(0xb3f256d8aca0b0b9), u64(0xb03031a8b4516e84), u64(0x35dd37d5871448af),
    u64(0xe9f6082b05542e4e), u64(0xebfafa33d7254b59), u64(0x9255abb50d532280), u64(0xb9ab4ce57f2d34f3),
    u64(0x693501d628297551), u64(0xc62c58f97dd949bf), u64(0xcd454f8f19c5126a), u64(0xbbe83f4ecc2bdecb),
    u64(0xdc842b7e2819e230), u64(0xba89142e007503b8), u64(0xa3bc941d0a5061cb), u64(0xe9f6760e32cd8021),
    u64(0x09c7e552bc76492f), u64(0x852f54934da55cc9), u64(0x8107fccf064fcf56), u64(0x098954d51fff6580),
    u64(0x23b70edb1955c4bf), u64(0xc330de426430f69d), u64(0x4715ed43e8a45c0a), u64(0xa8d7e4dab780a08d),
    u64(0x0572b974f03ce0bb), u64(0xb57d2e985e1419c7), u64(0xe8d9ecbe2cf3d73f), u64(0x2fe4b17170e59750),
    u64(0x11317ba87905e790), u64(0x7fbf21ec8a1f45ec), u64(0x1725cabfcb045b00), u64(0x964e915cd5e2b207),
    u64(0x3e2b8bcbf016d66d), u64(0xbe7444e39328a0ac), u64(0xf85b2b4fbcde44b7), u64(0x49353fea39ba63b1),
    u64(0x1dd01aafcd53486a), u64(0x1fca8a92fd719f85), u64(0xfc7c95d827357afa), u64(0x18a6a990c8b35ebd),
    u64(0xcccb7005c6b9c28d), u64(0x3bdbb92c43b17f26), u64(0xaa70b5b4f89695a2), u64(0xe94c39a54a98307f),
    u64(0xb7a0b174cff6f36e), u64(0xd4dba84729af48ad), u64(0x2e18bc1ad9704a68), u64(0x2de0966daf2f8b1c),
    u64(0xb9c11d5b1e43a07e), u64(0x64972d68dee33360), u64(0x94628d38d0c20584), u64(0xdbc0d2b6ab90a559),
    u64(0xd2733c4335c6a72f), u64(0x7e75d99d94a70f4d), u64(0x6ced1983376fa72b), u64(0x97fcaacbf030bc24),
    u64(0x7b77497b32503b12), u64(0x8547eddfb81ccb94), u64(0x79999cdff70902cb), u64(0xcffe1939438e9b24),
    u64(0x829626e3892d95d7), u64(0x92fae24291f2b3f1), u64(0x63e22c147b9c3403), u64(0xc678b6d860284a1c),
    u64(0x5873888850659ae7), u64(0x0981dcd296a8736d), u64(0x9f65789a6509a440), u64(0x9ff38fed72e9052f),
    u64(0xe479ee5b9930578c), u64(0xe7f28ecd2d49eecd), u64(0x56c074a581ea17fe), u64(0x5544f7d774b14aef),
    u64(0x7b3f0195fc6f290f), u64(0x12153635b2c0cf57), u64(0x7f5126dbba5e0ca7), u64(0x7a76956c3eafb413),
    u64(0x3d5774a11d31ab39), u64(0x8a1b083821f40cb4), u64(0x7b4a38e32537df62), u64(0x950113646d1d6e03),
    u64(0x4da8979a0041e8a9), u64(0x3bc36e078f7515d7), u64(0x5d0a12f27ad310d1), u64(0x7f9d1a2e1ebe1327),
    u64(0xda3a361b1c5157b1), u64(0xdcdd7d20903d0c25), u64(0x36833336d068f707), u64(0xce68341f79893389),
    u64(0xab9090168dd05f34), u64(0x43954b3252dc25e5), u64(0xb438c2b67f98e5e9), u64(0x10dcd78e3851a492),
    u64(0xdbc27ab5447822bf), u64(0x9b3cdb65f82ca382), u64(0xb67b7896167b4c84), u64(0xbfced1b0048eac50),
    u64(0xa9119b60369ffebd), u64(0x1fff7ac80904bf45), u64(0xac12fb171817eee7), u64(0xaf08da9177dda93d),
    u64(0x1b0cab936e65c744), u64(0xb559eb1d04e5e932), u64(0xc37b45b3f8d6f2ba), u64(0xc3a9dc228caac9e9),
    u64(0xf3b8b6675a6507ff), u64(0x9fc477de4ed681da), u64(0x67378d8eccef96cb), u64(0x6dd856d94d259236),
    u64(0xa319ce15b0b4db31), u64(0x073973751f12dd5e), u64(0x8a8e849eb32781a5), u64(0xe1925c71285279f5),
    u64(0x74c04bf1790c0efe), u64(0x4dda48153c94938a), u64(0x9d266d6a1cc0542c), u64(0x7440fb816508c4fe),
    u64(0x13328503df48229f), u64(0xd6bf7baee43cac40), u64(0x4838d65f6ef6748f), u64(0x1e152328f3318dea),
    u64(0x8f8419a348f296bf), u64(0x72c8834a5957b511), u64(0xd7a023a73260b45c), u64(0x94ebc8abcfb56dae),
    u64(0x9fc10d0f989993e0), u64(0xde68a2355b93cae6), u64(0xa44cfe79ae538bbe), u64(0x9d1d84fcce371425),
    u64(0x51d2b1ab2ddfb636), u64(0x2fd7e4b9e72cd38c), u64(0x65ca5b96b7552210), u64(0xdd69a0d8ab3b546d),
    u64(0x604d51b25fbf70e2), u64(0x73aa8a564fb7ac9e), u64(0x1a8c1e992b941148), u64(0xaac40a2703d9bea0),
    u64(0x764dbeae7fa4f3a6), u64(0x1e99b96e70a9be8b), u64(0x2c5e9deb57ef4743), u64(0x3a938fee32d29981),
    u64(0x26e6db8ffdf5adfe), u64(0x469356c504ec9f9d), u64(0xc8763c5b08d1908c), u64(0x3f6c6af859d80055),
    u64(0x7f7cc39420a3a545), u64(0x9bfb227ebdf4c5ce), u64(0x89039d79d6fc5c5c), u64(0x8fe88b57305e2ab6),
    u64(0xa09e8c8c35ab96de), u64(0xfa7e393983325753), u64(0xd6b6d0ecc617c699), u64(0xdfea21ea9e7557e3),
    u64(0xb67c1fa481680af8), u64(0xca1e3785a9e724e5), u64(0x1cfc8bed0d681639), u64(0xd18d8549d140caea),
    u64(0x4ed0fe7e9dc91335), u64(0xe4dbf0634473f5d2), u64(0x1761f93a44d5aefe), u64(0x53898e4c3910da55),
    u64(0x734de8181f6ec39a), u64(0x2680b122baa28d97), u64(0x298af231c85bafab), u64(0x7983eed3740847d5),
    u64(0x66c1a2a1a60cd889), u64(0x9e17e49642a3e4c1), u64(0xedb454e7badc0805), u64(0x50b704cab602c329),
    u64(0x4cc317fb9cddd023), u64(0x66b4835d9eafea22), u64(0x219b97e26ffc81bd), u64(0x261e4e4c0a333a9d),
    u64(0x1fe2cca76517db90), u64(0xd7504dfa8816edbb), u64(0xb9571fa04dc089c8), u64(0x1ddc0325259b27de),
    u64(0xcf3f4688801eb9aa), u64(0xf4f5d05c10cab243), u64(0x38b6525c21a42b0e), u64(0x36f60e2ba4fa6800),
    u64(0xeb3593803173e0ce), u64(0x9c4cd6257c5a3603), u64(0xaf0c317d32adaa8a), u64(0x258e5a80c7204c4b),
    u64(0x8b889d624d44885d), u64(0xf4d14597e660f855), u64(0xd4347f66ec8941c3), u64(0xe699ed85b0dfb40d),
    u64(0x2472f6207c2d0484), u64(0xc2a1e7b5b459aeb5), u64(0xab4f6451cc1d45ec), u64(0x63767572ae3d6174),
    u64(0xa59e0bd101731a28), u64(0x116d0016cb948f09), u64(0x2cf9c8ca052f6e9f), u64(0x0b090a7560a968e3),
    u64(0xabeeddb2dde06ff1), u64(0x58efc10b06a2068d), u64(0xc6e57a78fbd986e0), u64(0x2eab8ca63ce802d7),
    u64(0x14a195640116f336), u64(0x7c0828dd624ec390), u64(0xd74bbe77e6116ac7), u64(0x804456af10f5fb53),
    u64(0xebe9ea2adf4321c7), u64(0x03219a39ee587a30), u64(0x49787fef17af9924), u64(0xa1e9300cd8520548),
    u64(0x5b45e522e4b1b4ef), u64(0xb49c3b3995091a36), u64(0xd4490ad526f14431), u64(0x12a8f216af9418c2),
    u64(0x001f837cc7350524), u64(0x1877b51e57a764d5), u64(0xa2853b80f17f58ee), u64(0x993e1de72d36d310),
    u64(0xb3598080ce64a656), u64(0x252f59cf0d9f04bb), u64(0xd23c8e176d113600), u64(0x1bda0492e7e4586e),
    u64(0x21e0bd5026c619bf), u64(0x3b097adaf088f94e), u64(0x8d14dedb30be846e), u64(0xf95cffa23af5f6f4),
    u64(0x3871700761b3f743), u64(0xca672b91e9e4fa16), u64(0x64c8e531bff53b55), u64(0x241260ed4ad1e87d),
    u64(0x106c09b972d2e822), u64(0x7fba195410e5ca30), u64(0x7884d9bc6cb569d8), u64(0x0647dfedcd894a29),
    u64(0x63573ff03e224774), u64(0x4fc8e9560f91b123), u64(0x1db956e450275779), u64(0xb8d91274b9e9d4fb),
    u64(0xa2ebee47e2fbfce1), u64(0xd9f1f30ccd97fb09), u64(0xefed53d75fd64e6b), u64(0x2e6d02c36017f67f),
    u64(0xa9aa4d20db084e9b), u64(0xb64be8d8b25396c1), u64(0x70cb6af7c2d5bcf0), u64(0x98f076a4f7a2322e),
    u64(0xbf84470805e69b5f), u64(0x94c3251f06f90cf3), u64(0x3e003e616a6591e9), u64(0xb925a6cd0421aff3),
    u64(0x61bdd1307c66e300), u64(0xbf8d5108e27e0d48), u64(0x240ab57a8b888b20), u64(0xfc87614baf287e07),
    u64(0xef02cdd06ffdb432), u64(0xa1082c0466df6c0a), u64(0x8215e577001332c8), u64(0xd39bb9c3a48db6cf),
    u64(0x2738259634305c14), u64(0x61cf4f94c97df93d), u64(0x1b6baca2ae4e125b), u64(0x758f450c88572e0b),
    u64(0x959f587d507a8359), u64(0xb063e962e045f54d), u64(0x60e8ed72c0dff5d1), u64(0x7b64978555326f9f),
    u64(0xfd080d236da814ba), u64(0x8c90fd9b083f4558), u64(0x106f72fe81e2c590), u64(0x7976033a39f7d952),
    u64(0xa4ec0132764ca04b), u64(0x733ea705fae4fa77), u64(0xb4d8f77bc3e56167), u64(0x9e21f4f903b33fd9),
    u64(0x9d765e419fb69f6d), u64(0xd30c088ba61ea5ef), u64(0x5d94337fbfaf7f5b), u64(0x1a4e4822eb4d7a59),
    u64(0x6ffe73e81b637fb3), u64(0xddf957bc36d8b9ca), u64(0x64d0e29eea8838b3), u64(0x08dd9bdfd96b9f63),
    u64(0x087e79e5a57d1d13), u64(0xe328e230e3e2b3fb), u64(0x1c2559e30f0946be), u64(0x720bf5f26f4d2eaa),
    u64(0xb0774d261cc609db), u64(0x443f64ec5a371195), u64(0x4112cf68649a260e), u64(0xd813f2fab7f5c5ca),
    u64(0x660d3257380841ee), u64(0x59ac2c7873f910a3), u64(0xe846963877671a17), u64(0x93b633abfa3469f8),
    u64(0xc0c0f5a60ef4cdcf), u64(0xcaf21ecd4377b28c), u64(0x57277707199b8175), u64(0x506c11b9d90e8b1d),
    u64(0xd83cc2687a19255f), u64(0x4a29c6465a314cd1), u64(0xed2df21216235097), u64(0xb5635c95ff7296e2),
    u64(0x22af003ab672e811), u64(0x52e762596bf68235), u64(0x9aeba33ac6ecc6b0), u64(0x944f6de09134dfb6),
    u64(0x6c47bec883a7de39), u64(0x6ad047c430a12104), u64(0xa5b1cfdba0ab4067), u64(0x7c45d833aff07862),
    u64(0x5092ef950a16da0b), u64(0x9338e69c052b8e7b), u64(0x455a4b4cfe30e3f5), u64(0x6b02e63195ad0cf8),
    u64(0x6b17b224bad6bf27), u64(0xd1e0ccd25bb9c169), u64(0xde0c89a556b9ae70), u64(0x50065e535a213cf6),
    u64(0x9c1169fa2777b874), u64(0x78edefd694af1eed), u64(0x6dc93d9526a50e68), u64(0xee97f453f06791ed),
    u64(0x32ab0edb696703d3), u64(0x3a6853c7e70757a7), u64(0x31865ced6120f37d), u64(0x67fef95d92607890),
    u64(0x1f2b1d1f15f6dc9c), u64(0xb69e38a8965c6b65), u64(0xaa9119ff184cccf4), u64(0xf43c732873f24c13),
    u64(0xfb4a3d794a9a80d2), u64(0x3550c2321fd6109c), u64(0x371f77e76bb8417e), u64(0x6bfa9aae5ec05779),
    u64(0xcd04f3ff001a4778), u64(0xe3273522064480ca), u64(0x9f91508bffcfc14a), u64(0x049a7f41061a9e60),
    u64(0xfcb6be43a9f2fe9b), u64(0x08de8a1c7797da9b), u64(0x8f9887e6078735a1), u64(0xb5b4071dbfc73a66),
    u64(0x230e343dfba08d33), u64(0x43ed7f5a0fae657d), u64(0x3a88a0fbbcb05c63), u64(0x21874b8b4d2dbc4f),
    u64(0x1bdea12e35f6a8c9), u64(0x53c065c6c8e63528), u64(0xe34a1d250e7a8d6b), u64(0xd6b04d3b7651dd7e),
    u64(0x5e90277e7cb39e2d), u64(0x2c046f22062dc67d), u64(0xb10bb459132d0a26), u64(0x3fa9ddfb67e2f199),
    u64(0x0e09b88e1914f7af), u64(0x10e8b35af3eeab37), u64(0x9eedeca8e272b933), u64(0xd4c718bc4ae8ae5f),
    u64(0x81536d601170fc20), u64(0x91b534f885818a06), u64(0xec8177f83f900978), u64(0x190e714fada5156e),
    u64(0xb592bf39b0364963), u64(0x89c350c893ae7dc1), u64(0xac042e70f8b383f2), u64(0xb49b52e587a1ee60),
    u64(0xfb152fe3ff26da89), u64(0x3e666e6f69ae2c15), u64(0x3b544ebe544c19f9), u64(0xe805a1e290cf2456),
    u64(0x24b33c9d7ed25117), u64(0xe74733427b72f0c1), u64(0x0a804d18b7097475), u64(0x57e3306d881edb4f),
    u64(0x4ae7d6a36eb5dbcb), u64(0x2d8d5432157064c8), u64(0xd1e649de1e7f268b), u64(0x8a328a1cedfe552c),
    u64(0x07a3aec79624c7da), u64(0x84547ddc3e203c94), u64(0x990a98fd5071d263), u64(0x1a4ff12616eefc89),
    u64(0xf6f7fd1431714200), u64(0x30c05b1ba332f41c), u64(0x8d2636b81555a786), u64(0x46c9feb55d120902),
    u64(0xccec0a73b49c9921), u64(0x4e9d2827355fc492), u64(0x19ebb029435dcb0f), u64(0x4659d2b743848a2c),
    u64(0x963ef2c96b33be31), u64(0x74f85198b05a2e7d), u64(0x5a0f544dd2b1fb18), u64(0x03727073c2e134b1),
    u64(0xc7f6aa2de59aea61), u64(0x352787baa0d7c22f), u64(0x9853eab63b5e0b35), u64(0xabbdcdd7ed5c0860),
    u64(0xcf05daf5ac8d77b0), u64(0x49cad48cebf4a71e), u64(0x7a4c10ec2158c4a6), u64(0xd9e92aa246bf719e),
    u64(0x13ae978d09fe5557), u64(0x730499af921549ff), u64(0x4e4b705b92903ba4), u64(0xff577222c14f0a3a),
    u64(0x55b6344cf97aafae), u64(0xb862225b055b6960), u64(0xcac09afbddd2cdb4), u64(0xdaf8e9829fe96b5f),
    u64(0xb5fdfc5d3132c498), u64(0x310cb380db6f7503), u64(0xe87fbb46217a360e), u64(0x2102ae466ebb1148),
    u64(0xf8549e1a3aa5e00d), u64(0x07a69afdcc42261a), u64(0xc4c118bfe78feaae), u64(0xf9f4892ed96bd438),
    u64(0x1af3dbe25d8f45da), u64(0xf5b4b0b0d2deeeb4), u64(0x962aceefa82e1c84), u64(0x046e3ecaaf453ce9),
    u64(0xf05d129681949a4c), u64(0x964781ce734b3c84), u64(0x9c2ed44081ce5fbd), u64(0x522e23f3925e319e),
    u64(0x177e00f9fc32f791), u64(0x2bc60a63a6f3b3f2), u64(0x222bbfae61725606), u64(0x486289ddcc3d6780),
    u64(0x7dc7785b8efdfc80), u64(0x8af38731c02ba980), u64(0x1fab64ea29a2ddf7), u64(0xe4d9429322cd065a),
    u64(0x9da058c67844f20c), u64(0x24c0e332b70019b0), u64(0x233003b5a6cfe6ad), u64(0xd586bd01c5c217f6),
    u64(0x5e5637885f29bc2b), u64(0x7eba726d8c94094b), u64(0x0a56a5f0bfe39272), u64(0xd79476a84ee20d06),
    u64(0x9e4c1269baa4bf37), u64(0x17efee45b0dee640), u64(0x1d95b0a5fcf90bc6), u64(0x93cbe0b699c2585d),
    u64(0x65fa4f227a2b6d79), u64(0xd5f9e858292504d5), u64(0xc2b5a03f71471a6f), u64(0x59300222b4561e00),
    u64(0xce2f8642ca0712dc), u64(0x7ca9723fbb2e8988), u64(0x2785338347f2ba08), u64(0xc61bb3a141e50e8c),
    u64(0x150f361dab9dec26), u64(0x9f6a419d382595f4), u64(0x64a53dc924fe7ac9), u64(0x142de49fff7a7c3d),
    u64(0x0c335248857fa9e7), u64(0x0a9c32d5eae45305), u64(0xe6c42178c4bbb92e), u64(0x71f1ce2490d20b07),
    u64(0xf1bcc3d275afe51a), u64(0xe728e8c83c334074), u64(0x96fbf83a12884624), u64(0x81a1549fd6573da5),
    u64(0x5fa7867caf35e149), u64(0x56986e2ef3ed091b), u64(0x917f1dd5f8886c61), u64(0xd20d8c88c8ffe65f),
    u64(0x31d71dce64b2c310), u64(0xf165b587df898190), u64(0xa57e6339dd2cf3a0), u64(0x1ef6e6dbb1961ec9),
    u64(0x70cc73d90bc26e24), u64(0xe21a6b35df0c3ad7), u64(0x003a93d8b2806962), u64(0x1c99ded33cb890a1),
    u64(0xcf3145de0add4289), u64(0xd0e4427a5514fb72), u64(0x77c621cc9fb3a483), u64(0x67a34dac4356550b),
    u64(0xf8d626aaaf278509)
};
genel kitap: adres = 0;
genel kitap_adet: i64 = 0;
genel kitap_derinlik: i64 = 20;
genel kitap_açık: i64 = 0;
genel kitap_tohum: u64 = u64(88172645463325252);

işlev kitap_anahtarı(k: Konum): u64 {
    h: u64 := u64(0);
    yinele(s := 0; s < 64; s += 1) {
        t := i64(k.tahta[s]);
        eğer t == 0 {
            sürdür;
        }
        tür_ := tür(t);
        renk_ := renk(t);
        h = h ^ kitap_rastgele[64 * (2 * (tür_ - 1) + (1 - renk_)) + s];
    }
    yinele(i := 0; i < 4; i += 1) {
        eğer (k.rok &(1 << i)) != 0 {
            h = h ^ kitap_rastgele[768 + i];
        }
    }
    eğer k.geçer >= 0 {
        r := k.sıra;
        kaynak_sırası := seç(r == 0, k.geçer - 8, k.geçer + 8);
        dosya := k.geçer % 8;
        var := 0;
        eğer dosya > 0 && k.tahta[kaynak_sırası - 1] == u8(r * 6 + 1) {
            var = 1;
        }
        eğer dosya < 7 && k.tahta[kaynak_sırası + 1] == u8(r * 6 + 1) {
            var = 1;
        }
        eğer var {
            h = h ^ kitap_rastgele[772 + dosya];
        }
    }
    eğer k.sıra == 0 {
        h = h ^ kitap_rastgele[780];
    }
    dön h;
}

işlev kitap_u64(p: adres): u64 {
    dön tb_u64be(p);
}

işlev onaltılık(v: u64) {
    b := dizi(20);
    yinele(i := 0; i < 16; i += 1) {
        d := i64((v >> u64(60 - 4 * i)) & u64(15));
        bayt_yaz(b, i, seç(d < 10, 48 + d, 87 + d));
    }
    bayt_yaz(b, 16, 0);
    yaz(b);
}

işlev kitap_yükle(yol: adres): i64 {
    eğer kitap != 0 {
        bellek_bırak(kitap);
        kitap = 0;
        kitap_adet = 0;
    }
    boy := yerel_dizi(i64, 1);
    utf := dizi(131080);
    f := dosya_aç_utf8(yol, "rb", utf, 131080);
    eğer f == 0 {
        dön 0;
    }
    dosya_konumla(f, 0, 2);
    n := dosya_konumu(f);
    dosya_konumla(f, 0, 0);
    eğer n < 16 || n % 16 != 0 {
        dosya_kapat(f);
        dön 0;
    }
    p := bellek_ayır(n);
    eğer p == 0 {
        dosya_kapat(f);
        dön 0;
    }
    eğer dosya_oku(p, n, f) != n {
        bellek_bırak(p);
        dosya_kapat(f);
        dön 0;
    }
    dosya_kapat(f);
    kitap = p;
    kitap_adet = n / 16;
    dön kitap_adet;
}

işlev kitap_hamlesi(k: Konum): i64 {
    eğer kitap == 0 || kitap_adet == 0 {
        dön 0;
    }
    anahtar := kitap_anahtarı(k);
    alt := 0;
    üst := kitap_adet;
    alt < üst iken {
        orta := (alt + üst) / 2;
        eğer kitap_u64(adres_ekle(kitap, orta * 16)) < anahtar {
            alt = orta + 1;
        } yoksa {
            üst = orta;
        }
    }
    l := yerel(Hamleler);
    yasal_hamleler(k, l);
    toplam := 0;
    seçilen := 0;
    i := alt;
    kitap_tohum = kitap_tohum ^ u64(zaman_ns());
    i < kitap_adet && kitap_u64(adres_ekle(kitap, i * 16)) == anahtar iken {
        e := adres_ekle(kitap, i * 16);
        m := tb_u16(adres_ekle(e, 8));
        m = ((m & 0xff) << 8) | (m >> 8);
        ağırlık := tb_u16(adres_ekle(e, 10));
        ağırlık = ((ağırlık & 0xff) << 8) | (ağırlık >> 8);
        i += 1;
        hedef_ := (m & 7) + 8 * ((m >> 3) & 7);
        kaynak_ := ((m >> 6) & 7) + 8 * ((m >> 9) & 7);
        terfi := (m >> 12) & 7;
        h := 0;
        yinele(j := 0; j < l.adet; j += 1) {
            c := i64(l.hamle[j]);
            eğer kaynak(c) != kaynak_ {
                sürdür;
            }
            ht := hamle_türü(c);
            eğer ht == ROK {
                eğer hedef(c) == hedef_ {
                    h = c;
                    kır;
                }
                sürdür;
            }
            eğer hedef(c) != hedef_ {
                sürdür;
            }
            eğer terfi != 0 {
                eğer ht >= 4 && ht - 3 == terfi {
                    h = c;
                    kır;
                }
                sürdür;
            }
            eğer ht < 4 {
                h = c;
                kır;
            }
        }
        eğer h == 0 || ağırlık == 0 {
            sürdür;
        }
        toplam += ağırlık;
        kitap_tohum = kitap_tohum ^ (kitap_tohum << u64(13));
        kitap_tohum = kitap_tohum ^ (kitap_tohum >> u64(7));
        kitap_tohum = kitap_tohum ^ (kitap_tohum << u64(17));
        eğer i64(kitap_tohum % u64(toplam)) < ağırlık {
            seçilen = h;
        }
    }
    dön seçilen;
}

işlev ana(): i64 {
    çıktı = standart_çıktı_aç();
    eğer çıktı == 0 {
        dön 1;
    }
    ertele {
        dosya_kapat(çıktı);
    }
    anahtarları_kur();
    başlangıç(oyun);
    eğer argüman_sayısı() >= 2 {
        ab := dizi(16);
        eğer argüman_oku(1, ab, 16) >= 0 && metin_eşit(ab, "ayar") {
            ayar_ilanı = 1;
        }
    }
    eğer GÖMÜLÜ_AĞ != 0 {
        gömülüyü_yükle();
    }
    girdi := bellek_ayır(65536);
    sözcük := bellek_ayır(32768);
    geçici := yeni(Konum);
    eğer girdi == 0 || sözcük == 0 || adres(geçici) == 0 {
        dön 1;
    }
    ertele {
        bellek_bırak(girdi);
        bellek_bırak(sözcük);
        sil(geçici);
    }
    1 iken {
        okunan := uci_satır_oku(girdi, 65536);
        eğer okunan == 0 {
            kır;
        }
        eğer okunan < 0 {
            hata("satir cok uzun");
            sürdür;
        }
        n := sözcüklere_böl(girdi, sözcük, 4096);
        eğer n <= 0 {
            sürdür;
        }
        komut := adres_oku(sözcük, 0);
        eğer metin_eşit(komut, "quit") {
            kır;
        } yoksa eğer metin_eşit(komut, "uci") {
            kilit_al(&çıktı_kilidi);
            metin_satırı("id name Tony 2.1");
            metin_satırı("id author Cetin Turan");
            metin_satırı("option name UCI_Chess960 type check default false");
            metin_satırı("option name Threads type spin default 1 min 1 max 512");
            metin_satırı("option name Hash type spin default 16 min 1 max 16384");
            metin_satırı("option name Clear Hash type button");
            metin_satırı("option name MultiPV type spin default 1 min 1 max 256");
            metin_satırı("option name Ponder type check default false");
            metin_satırı("option name UCI_ShowWDL type check default false");
            metin_satırı("option name UCI_LimitStrength type check default false");
            metin_satırı("option name UCI_Elo type spin default 1500 min 400 max 2800");
            metin_satırı("option name HamPuan type check default false");
            metin_satırı("option name Move Overhead type spin default 100 min 0 max 5000");
            metin_satırı(seç(GÖMÜLÜ_AĞ, "option name EvalFile type string default <embedded>", "option name EvalFile type string default <empty>"));
            metin_satırı("option name AllowTestNet type check default false");
            metin_satırı("option name Budama type check default true");
            metin_satırı("option name IliskiDA type check default true");
            metin_satırı("option name SeyrekBas type check default false");
            metin_satırı("option name SyzygyPath type string default <empty>");
            metin_satırı("option name SyzygyProbeDepth type spin default 1 min 1 max 100");
            metin_satırı("option name Book type string default <empty>");
            metin_satırı("option name OwnBook type check default false");
            metin_satırı("option name BookDepth type spin default 20 min 1 max 200");
            eğer ayar_ilanı {
                metin_satırı("option name SharedNet type string default <empty>");
            }
            yinele(i := 0; i < 96 && ayar_ilanı; i += 1) {
                yaz("option name P");
                rakam(i);
                yaz(" type spin default ");
                rakam(ay[i]);
                yaz(" min -1000000 max 1000000");
                harf_yaz(10);
            }
            metin_satırı("uciok");
            dosya_boşalt(çıktı);
            kilit_bırak(&çıktı_kilidi);
        } yoksa eğer metin_eşit(komut, "isready") {
            kilit_al(&çıktı_kilidi);
            metin_satırı("readyok");
            dosya_boşalt(çıktı);
            kilit_bırak(&çıktı_kilidi);
        } yoksa eğer metin_eşit(komut, "ucinewgame") {
            aramayı_durdur();
            önbelleği_temizle();
            geçmişleri_temizle();
            bellek_sıfırla(adres(oyun_önceki), 32);
            bellek_sıfırla(adres(oyun_taş), 32);
            başlangıç(oyun);
        } yoksa eğer metin_eşit(komut, "stop") {
            aramayı_durdur();
        } yoksa eğer metin_eşit(komut, "wait") {
            koord_bekle();
        } yoksa eğer metin_eşit(komut, "ponderhit") {
            eğer arama_açık && rakip_sırası {
                atomik_yaz(&başlangıç_zamanı, zaman_ns());
                eğer düşünme_süresi >= 0 {
                    atomik_yaz(&son_zaman, başlangıç_zamanı + ençok(1, düşünme_süresi) * 1000000);
                }
                atomik_yaz(&rakip_sırası, 0);
                atomik_yaz(&sonuç_beklesin, 0);
            }
        } yoksa eğer metin_eşit(komut, "go") {
            aramayı_başlat(sözcük, n);
        } yoksa eğer metin_eşit(komut, "agyaz") && n == 2 && ağ != 0 && ağ_türü == 2 {
            f := dosya_aç(adres_oku(sözcük, 1), "wb");
            eğer f != 0 {
                dosya_yaz(ağ, s8_BAYT, f);
                dosya_kapat(f);
            }
        } yoksa eğer metin_eşit(komut, "setoption") {
            aramayı_durdur();
            değer_nesli += 1;
            eğer n == 4 && metin_eşit(adres_oku(sözcük, 1), "name") && metin_eşit(adres_oku(sözcük, 2), "Clear") && metin_eşit(adres_oku(sözcük, 3), "Hash") {
                önbelleği_temizle();
                sürdür;
            }
            eğer n == 6 && metin_eşit(adres_oku(sözcük, 1), "name") && metin_eşit(adres_oku(sözcük, 2), "Move") && metin_eşit(adres_oku(sözcük, 3), "Overhead") && metin_eşit(adres_oku(sözcük, 4), "value") {
                v := adres_oku(sözcük, 5);
                sayı := tamsayı(v);
                eğer sayı >= 0 && sayı <= 5000 && bayt_oku(v, 0) != 45 {
                    hamle_gecikmesi = sayı;
                } yoksa {
                    hata("gecersiz Move Overhead");
                }
                sürdür;
            }
            eğer n < 5 || !metin_eşit(adres_oku(sözcük, 1), "name") || !metin_eşit(adres_oku(sözcük, 3), "value") {
                hata("setoption name ... value ... bekleniyor");
                sürdür;
            }
            ad := adres_oku(sözcük, 2);
            v := adres_oku(sözcük, 4);
            sayı := tamsayı(v);
            eğer metin_eşit(ad, "OwnBook") && n == 5 {
                kitap_açık = metin_eşit(v, "true");
            } yoksa eğer metin_eşit(ad, "BookDepth") && n == 5 && sayı >= 1 && sayı <= 200 {
                kitap_derinlik = sayı;
            } yoksa eğer metin_eşit(ad, "Book") {
                yol := dizi(65536);
                uzunluk := 0;
                yinele(i := 4; i < n; i += 1) {
                    parça := adres_oku(sözcük, i);
                    u := metin_uzunluğu(parça);
                    eğer i > 4 {
                        bayt_yaz(yol, uzunluk, 32);
                        uzunluk += 1;
                    }
                    bellek_kopyala(adres_ekle(yol, uzunluk), parça, u);
                    uzunluk += u;
                }
                bayt_yaz(yol, uzunluk, 0);
                eğer metin_eşit(yol, "<empty>") || uzunluk == 0 {
                    eğer kitap != 0 {
                        bellek_bırak(kitap);
                        kitap = 0;
                        kitap_adet = 0;
                    }
                    kitap_açık = 0;
                } yoksa {
                    adet := kitap_yükle(yol);
                    kitap_açık = adet > 0;
                    kilit_al(&çıktı_kilidi);
                    yaz("info string kitap: ");
                    rakam(adet);
                    yaz(" kayit");
                    satır_sonu();
                    dosya_boşalt(çıktı);
                    kilit_bırak(&çıktı_kilidi);
                }
            } yoksa eğer metin_eşit(ad, "UCI_Chess960") || metin_eşit(ad, "AllowTestNet") || metin_eşit(ad, "Ponder") || metin_eşit(ad, "Budama") || metin_eşit(ad, "IliskiDA") || metin_eşit(ad, "SeyrekBas") || metin_eşit(ad, "UCI_ShowWDL") || metin_eşit(ad, "UCI_LimitStrength") || metin_eşit(ad, "HamPuan") {
                eğer n != 5 || (!metin_eşit(v, "true") && !metin_eşit(v, "false")) {
                    hata("check degeri true/false olmali");
                    sürdür;
                }
                eğer metin_eşit(ad, "UCI_Chess960") {
                    eğer satranç960 != metin_eşit(v, "true") {
                        önbelleği_temizle();
                    }
                    satranç960 = metin_eşit(v, "true");
                } yoksa eğer metin_eşit(ad, "AllowTestNet") {
                    deneme_izni = metin_eşit(v, "true");
                } yoksa eğer metin_eşit(ad, "Budama") {
                    eğer budama != metin_eşit(v, "true") {
                        önbelleği_temizle();
                    }
                    budama = metin_eşit(v, "true");
                } yoksa eğer metin_eşit(ad, "SeyrekBas") {
                    s8_seyrek = metin_eşit(v, "true");
                } yoksa eğer metin_eşit(ad, "UCI_ShowWDL") {
                    wdl_göster = metin_eşit(v, "true");
                } yoksa eğer metin_eşit(ad, "UCI_LimitStrength") {
                    elo_sınırlı = metin_eşit(v, "true");
                } yoksa eğer metin_eşit(ad, "HamPuan") {
                    ham_puan = metin_eşit(v, "true");
                } yoksa eğer metin_eşit(ad, "IliskiDA") {
                    tr_da = metin_eşit(v, "true");
                    s8_durum_güncelle();
                    eğer ağ != 0 && ağ_türü == 2 {
                        s8_tazele(oyun);
                    }
                }
            } yoksa eğer metin_eşit(ad, "UCI_Elo") && n == 5 && bayt_oku(v, 0) != 45 && sayı >= ELO_ENAZ && sayı <= ELO_ENÇOK {
                hedef_elo = sayı;
            } yoksa eğer metin_eşit(ad, "Threads") && n == 5 && sayı >= 1 && sayı <= AZAMİ_İŞÇİ {
                aramayı_durdur();
                işçi_sayısı = sayı;
            } yoksa eğer n == 5 && bayt_oku(ad, 0) == 80 && bayt_oku(ad, 1) >= 48 && bayt_oku(ad, 1) <= 57 && tamsayı(adres_ekle(ad, 1)) >= 0 && tamsayı(adres_ekle(ad, 1)) < 96 {
                ay[tamsayı(adres_ekle(ad, 1))] = seç(bayt_oku(v, 0) == 45, -tamsayı(adres_ekle(v, 1)), sayı);
                ayar_tablolarını_kur();
            } yoksa eğer metin_eşit(ad, "SharedNet") && n == 5 {
                eğer ağ != 0 && ağ_türü == 2 && ağ_eşli == 0 {
                    f := dosya_aç(v, "rb");
                    eğer f != 0 {
                        dosya_konumla(f, 0, 2);
                        boy := dosya_konumu(f);
                        eğer boy == s8_BAYT {
                            m := dosya_eşle(f, s8_BAYT);
                            eğer m != 0 && bellek_karşılaştır(m, ağ, s8_BAYT) == 0 {
                                hizalı_bırak(ağ);
                                ağ = m;
                                ağ_eşli = s8_BAYT;
                                tr_ofs_ağ = 0;
                            } yoksa eğer m != 0 {
                                dosya_eşlemeyi_bırak(m, s8_BAYT);
                            }
                        }
                        dosya_kapat(f);
                    }
                }
                kilit_al(&çıktı_kilidi);
                yaz(seç(ağ_eşli > 0, "info string SharedNet eslendi", "info string SharedNet kullanilmadi"));
                satır_sonu();
                dosya_boşalt(çıktı);
                kilit_bırak(&çıktı_kilidi);
            } yoksa eğer metin_eşit(ad, "Hash") && n == 5 && sayı >= 1 && sayı <= 16384 {
                eğer bellek_mb != sayı {
                    önbelleği_bırak();
                }
                bellek_mb = sayı;
            } yoksa eğer metin_eşit(ad, "MultiPV") && n == 5 && sayı >= 1 && sayı <= 256 {
                çoklu_varyant = sayı;
            } yoksa eğer metin_eşit(ad, "SyzygyProbeDepth") && n == 5 && sayı >= 1 && sayı <= 100 {
                tb_sonda_derinliği = sayı;
            } yoksa eğer metin_eşit(ad, "SyzygyPath") {
                yol := dizi(65536);
                uzunluk := 0;
                yinele(i := 4; i < n; i += 1) {
                    parça := adres_oku(sözcük, i);
                    u := metin_uzunluğu(parça);
                    eğer i > 4 {
                        bayt_yaz(yol, uzunluk, 32);
                        uzunluk += 1;
                    }
                    bellek_kopyala(adres_ekle(yol, uzunluk), parça, u);
                    uzunluk += u;
                }
                bayt_yaz(yol, uzunluk, 0);
                tb_boşalt();
                eğer !metin_eşit(yol, "<empty>") && uzunluk > 0 {
                    adet := tb_yükle(yol);
                    kilit_al(&çıktı_kilidi);
                    yaz("info string tablebase: ");
                    rakam(adet);
                    yaz(" tablo, en cok ");
                    rakam(tb_en_büyük);
                    yaz(" tas");
                    satır_sonu();
                    dosya_boşalt(çıktı);
                    kilit_bırak(&çıktı_kilidi);
                }
            } yoksa eğer metin_eşit(ad, "EvalFile") {
                yol := dizi(65536);
                uzunluk := 0;
                yinele(i := 4; i < n; i += 1) {
                    parça := adres_oku(sözcük, i);
                    u := metin_uzunluğu(parça);
                    eğer i > 4 {
                        bayt_yaz(yol, uzunluk, 32);
                        uzunluk += 1;
                    }
                    bellek_kopyala(adres_ekle(yol, uzunluk), parça, u);
                    uzunluk += u;
                }
                bayt_yaz(yol, uzunluk, 0);
                eğer ağ_yükle(yol) {
                    önbelleği_temizle();
                }
            } yoksa {
                hata("bilinmeyen secenek veya gecersiz deger");
            }
        } yoksa eğer metin_eşit(komut, "position") {
            aramayı_durdur();
            i := 0;
            tamam := 1;
            eğer n >= 2 && metin_eşit(adres_oku(sözcük, 1), "startpos") {
                başlangıç(geçici);
                i = 2;
            } yoksa eğer n >= 3 && metin_eşit(adres_oku(sözcük, 1), "fen") {
                alanlar := dizi(48);
                adres_yaz(alanlar, 0, adres_oku(sözcük, 2));
                adres_yaz(alanlar, 1, "w");
                adres_yaz(alanlar, 2, "-");
                adres_yaz(alanlar, 3, "-");
                adres_yaz(alanlar, 4, "0");
                adres_yaz(alanlar, 5, "1");
                i = 3;
                alan := 1;
                i < n && alan < 6 && !metin_eşit(adres_oku(sözcük, i), "moves") iken {
                    adres_yaz(alanlar, alan, adres_oku(sözcük, i));
                    alan += 1;
                    i += 1;
                }
                tamam = fen_oku(geçici, alanlar);
            } yoksa {
                tamam = 0;
            }
            eğer tamam && i < n {
                eğer !metin_eşit(adres_oku(sözcük, i), "moves") {
                    tamam = 0;
                }
                i += 1;
            }
            g := yerel(İz);
            gh0 := 0;
            gh1 := 0;
            gh2 := 0;
            gh3 := 0;
            gt0 := 0;
            gt1 := 0;
            gt2 := 0;
            gt3 := 0;
            tamam && i < n iken {
                h := hamle_oku(geçici, adres_oku(sözcük, i));
                eğer h == 0 || geçici.iz_sayısı >= AZAMİ_İZ - AZAMİ_KAT {
                    tamam = 0;
                    kır;
                }
                gh0 = gh1;
                gh1 = gh2;
                gh2 = gh3;
                gh3 = h;
                gt0 = gt1;
                gt1 = gt2;
                gt2 = gt3;
                gt3 = i64(geçici.tahta[kaynak(h)]);
                ilerle(geçici, h, g);
                i += 1;
            }
            eğer tamam {
                bellek_kopyala(adres(oyun), adres(geçici), boyut(Konum));
                oyun_önceki[0] = gh0;
                oyun_önceki[1] = gh1;
                oyun_önceki[2] = gh2;
                oyun_önceki[3] = gh3;
                oyun_taş[0] = gt0;
                oyun_taş[1] = gt1;
                oyun_taş[2] = gt2;
                oyun_taş[3] = gt3;
            } yoksa {
                hata("gecersiz position; onceki konum korundu");
            }
        } yoksa eğer metin_eşit(komut, "evalbench") && n == 2 {
            aramayı_durdur();
            adet := tamsayı(adres_oku(sözcük, 1));
            eğer ağ == 0 || adet <= 0 {
                hata("ag yuklenmedi ya da adet gecersiz");
            } yoksa {
                top := 0;
                t0 := zaman_ns();
                yinele(i := 0; i < adet; i += 1) {
                    top += ağ_değeri(oyun, adres(oyun.öz));
                }
                dt := zaman_ns() - t0;
                yaz("evalbench ns/eval ");
                rakam(dt / adet);
                yaz(" toplam ");
                rakam(top);
                satır_sonu();
            }
        } yoksa eğer metin_eşit(komut, "perft") && n == 2 {
            aramayı_durdur();
            d := tamsayı(adres_oku(sözcük, 1));
            eğer d >= 0 && d <= 8 {
                eski_etkin := oyun.ağ_etkin;
                oyun.ağ_etkin = 0;
                yaz("nodes ");
                rakam(perft(oyun, d));
                satır_sonu();
                oyun.ağ_etkin = eski_etkin;
            } yoksa {
                hata("perft derinligi 0..8");
            }
        } yoksa eğer metin_eşit(komut, "legal") {
            aramayı_durdur();
            l := yerel(Hamleler);
            yasal_hamleler(oyun, l);
            b := dizi(8);
            yaz("legal");
            yinele(i := 0; i < l.adet; i += 1) {
                harf_yaz(32);
                hamle_metni(i64(l.hamle[i]), oyun, b);
                yaz(b);
            }
            satır_sonu();
        } yoksa eğer metin_eşit(komut, "key") {
            aramayı_durdur();
            yaz("key ");
            rakam(i64(oyun.anahtar));
            satır_sonu();
        } yoksa eğer metin_eşit(komut, "tbprobe") {
            tb_sonda_yaz(oyun);
        } yoksa eğer metin_eşit(komut, "polykey") {
            kilit_al(&çıktı_kilidi);
            yaz("info string polykey ");
            onaltılık(kitap_anahtarı(oyun));
            satır_sonu();
            dosya_boşalt(çıktı);
            kilit_bırak(&çıktı_kilidi);
        } yoksa eğer metin_eşit(komut, "eval") {
            aramayı_durdur();
            eğer ağ == 0 {
                hata("ag yuklenmedi");
            } yoksa {
                yaz("eval ");
                rakam(ağ_değeri(oyun, adres(oyun.öz)));
                yaz(seç(deneme_ağı, " testnet", " trained"));
                satır_sonu();
            }
        } yoksa eğer metin_eşit(komut, "denetle") {
            aramayı_durdur();
            tamam := konumu_denetle(oyun);
            l := yerel(Hamleler);
            yasal_hamleler(oyun, l);
            g := yerel(İz);
            yinele(i := 0; i < l.adet; i += 1) {
                ilerle(oyun, i64(l.hamle[i]), g);
                tamam = tamam && konumu_denetle(oyun);
                geri(oyun, g);
                tamam = tamam && konumu_denetle(oyun);
            }
            metin_satırı(seç(tamam, "denetle ok", "denetle HATA"));
        } yoksa {
            hata("bilinmeyen komut");
        }
        dosya_boşalt(çıktı);
    }
    arayıcıları_bırak();
    önbelleği_bırak();
    ağı_bırak();
    dön 0;
}
