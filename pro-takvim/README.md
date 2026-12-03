# PRO Takvim v0.1

Kalici masa takvimini 3ds Max'te tek tikla kuran script.

## Kurulum

3ds Max > **Scripting > Run Script...** > `ProTakvim.ms` > **TAKVIMI OLUSTUR**

Dosya UTF-8 (BOM'lu) kaydedilmistir; Turkce ay adlari icin bu gereklidir.

## Olusan parcalar

- **Stant:** kirmizi kaide, beyaz taban, arka panel, egimli yan duvarlar, on dudak, `Logo_Alani` duzlemi (logo RGB PNG kaplama olarak atanir).
- **2 rakam kupu:** Kup 1: 0 1 2 3 4 5, Kup 2: 0 1 2 6 7 8 (6 ters cevrilince 9).
- **3 ay blogu, 4'er yuzlu:** OCAK-NISAN, MAYIS-AGUSTOS, EYLUL-ARALIK. Blok kendi ekseninde dondukce ay duz okunur.
- Yazilar ince kabartma (Text + Extrude), parcaya bagli (parent); font ve boyut sonradan degistirilebilir.
- Katmanlar: `Takvim_Stand`, `Takvim_Kupler`, `Takvim_Ay_Bloklari`, `Takvim_Yazilar`.
- Malzemeler: V-Ray varsa VRayMtl, yoksa Physical Material.

## Parametreler (cm)

Ay blogu boyu/kesiti, kup kenari, stant derinligi, arka panel yuksekligi, yan duvar on yuksekligi, on dudak, duvar kalinligi, kaide yuksekligi, rakam/ay fontu, kirmizi renk.

## Surum notlari

### v0.1 (2026-12-03)
- 3ds Max 2024'te test edildi; yazilar tum yuzlerde duz okunuyor, Turkce karakterler sorunsuz.
