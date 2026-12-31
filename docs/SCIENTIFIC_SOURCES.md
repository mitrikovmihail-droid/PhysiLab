<!-- Файлът се генерира от регистъра: flutter test tool/docs.dart. Не се редактира ръчно. -->

> При разработката на 2.0 съответствията между новите модели, източниците за физичните принципи и контролните задачи се водят в [дневника](PHYSILAB_2.md). Не приемайте илюстративните параметри за измервания на промишлени устройства.

# Научни източници

## Какво означава цитирането тук

- Записът `up1:5` означава глава 5 от източника `up1`. Посочената книга е мястото, където читателят може да намери закона и извода му.
- Текстовете, рисунките и обясненията в приложението са написани специално за PhysiLab. От източниците не са копирани текст, задачи или изображения.
- **Цитатите са подготвени по памет на библиографските данни, без да са отваряни самите книги.** Преди използване в дипломна работа страниците и изданията трябва да се проверят на място. Номерата на главите от OpenStax са проверени автоматично само за допустим диапазон.
- Верността на изчисленията не се опира на цитатите, а на тестовете: сверка с ngspice, независим еталон на SciPy и аналитични решения (вж. [TESTING.md](TESTING.md)).

## Константи

Физичните константи и неопределеностите им съвпадат с таблицата CODATA 2022, вградена в библиотеката SciPy 1.18 (`scipy.constants`). Производните константи (σ, R, F, Φ₀ …) се изчисляват от дефиниращите константи на SI. Астрономичните стойности следват резолюциите на IAU от 2012 и 2015 г.

## Списък

| Код | Източник | Използван в |
|---|---|---|
| `stpin` | STMicroelectronics, STM32_open_pin_data, mcu/STM32F103C(8-B)Tx.xml, 45c04599 | 1 записа |
| `streg` | STMicroelectronics, cmsis-device-f1, Include/stm32f103xb.h, c8e9a4a4 | 1 записа |
| `sthal` | STMicroelectronics, stm32f1xx-hal-driver, Inc/stm32f1xx_hal_adc.h, a56ee24a | 1 записа |
| `stds` | STMicroelectronics, STM32F103x8/xB datasheet (DS5319) | 1 записа |
| `pic16` | Microchip, PIC16F84A Data Sheet (DS35007B) | 1 записа |
| `pic18` | Microchip, PIC18FXX2 Data Sheet (DS39564C) | 1 записа |
| `avr` | Microchip, ATmega48A/PA/88A/PA/168A/PA/328/P Data Sheet (DS40002061B) | 1 записа |
| `up1` | OpenStax, University Physics Volume 1 (Ling, Sanny, Moebs, 2016) | 91 записа |
| `up2` | OpenStax, University Physics Volume 2 (Ling, Sanny, Moebs, 2016) | 132 записа |
| `up3` | OpenStax, University Physics Volume 3 (Ling, Sanny, Moebs, 2016) | 63 записа |
| `cp` | OpenStax, College Physics 2e (Urone, Hinrichs, 2022) | 39 записа |
| `as` | OpenStax, Astronomy 2e (Fraknoi, Morrison, Wolff, 2022) | 4 записа |
| `ch` | OpenStax, Chemistry 2e (Flowers et al., 2019) | 4 записа |
| `codata` | NIST, CODATA Recommended Values of the Fundamental Physical Constants: 2022 | 7 записа |
| `si` | BIPM, The International System of Units (SI Brochure), 9th ed., 2019 | 1 записа |
| `nistasd` | NIST Atomic Spectra Database | 3 записа |
| `ame` | AME2020 Atomic Mass Evaluation (Wang et al., Chin. Phys. C 45, 030003, 2021) | 5 записа |
| `feyn` | Feynman, Leighton, Sands, The Feynman Lectures on Physics | 32 записа |
| `griff` | D. J. Griffiths, Introduction to Electrodynamics, 4th ed. | 23 записа |
| `griffq` | D. J. Griffiths, D. F. Schroeter, Introduction to Quantum Mechanics, 3rd ed. | 36 записа |
| `kittel` | C. Kittel, Introduction to Solid State Physics, 8th ed. | 36 записа |
| `sze` | S. M. Sze, K. K. Ng, Physics of Semiconductor Devices, 3rd ed. | 34 записа |
| `sedra` | A. S. Sedra, K. C. Smith, Microelectronic Circuits, 7th ed. | 66 записа |
| `sadiku` | C. K. Alexander, M. N. O. Sadiku, Fundamentals of Electric Circuits, 7th ed. | 58 записа |
| `aoe` | P. Horowitz, W. Hill, The Art of Electronics, 3rd ed. | 288 записа |
| `spice` | L. W. Nagel, SPICE2: A Computer Program to Simulate Semiconductor Circuits, UCB/ERL M520, 1975 | 4 записа |
| `ne555` | Texas Instruments, NA555/NE555/SA555/SE555 Precision Timers datasheet (SLFS022) | 7 записа |
| `lm317` | Texas Instruments, LM317 3-Pin Adjustable Regulator datasheet (SLVS044Z, 2025) | 2 записа |
| `lm358` | Texas Instruments, Industry-Standard Dual Operational Amplifiers datasheet (SLOS068AB, 2024) | 1 записа |
| `lm386` | Texas Instruments, LM386 Low Voltage Audio Power Amplifier datasheet (SNAS545D, 2023) | 1 записа |
| `ne556` | Texas Instruments, xx556 Dual Precision Timers datasheet (SLFS023I, 2025) | 2 записа |
| `hyb` | Fitzgerald, Kingsley, Umans, Electric Machinery | 3 записа |
| `chapman` | S. J. Chapman, Electric Machinery Fundamentals | 35 записа |
| `mohan` | N. Mohan, T. Undeland, W. Robbins, Power Electronics | 31 записа |
| `mano` | M. M. Mano, M. D. Ciletti, Digital Design | 133 записа |
| `proakis` | J. G. Proakis, M. Salehi, Digital Communications, 5th ed. | 39 записа |
| `haykin` | S. Haykin, Communication Systems, 4th ed. | 56 записа |
| `shannon` | C. E. Shannon, A Mathematical Theory of Communication, Bell Syst. Tech. J. 27, 1948 | 3 записа |
| `hamming` | R. W. Hamming, Error Detecting and Error Correcting Codes, Bell Syst. Tech. J. 29, 1950 | 3 записа |
| `balanis` | C. A. Balanis, Antenna Theory: Analysis and Design, 4th ed. | 25 записа |
| `pozar` | D. M. Pozar, Microwave Engineering, 4th ed. | 30 записа |
| `itu525` | ITU-R Recommendation P.525, Calculation of free-space attenuation | 2 записа |
| `ts211` | 3GPP TS 38.211, NR; Physical channels and modulation | 4 записа |
| `agrawal` | G. P. Agrawal, Fiber-Optic Communication Systems | 6 записа |
| `white` | F. M. White, Fluid Mechanics | 28 записа |
| `hecht` | E. Hecht, Optics, 5th ed. | 21 записа |
| `krane` | K. S. Krane, Introductory Nuclear Physics | 31 записа |
| `hartle` | J. B. Hartle, Gravity: An Introduction to Einstein’s General Relativity | 18 записа |
| `maggiore` | M. Maggiore, Gravitational Waves, Vol. 1 | 4 записа |
| `chen` | F. F. Chen, Introduction to Plasma Physics and Controlled Fusion | 11 записа |
| `tinkham` | M. Tinkham, Introduction to Superconductivity | 2 записа |
| `strogatz` | S. H. Strogatz, Nonlinear Dynamics and Chaos | 14 записа |
| `callister` | W. D. Callister, D. G. Rethwisch, Materials Science and Engineering | 10 записа |
| `pdg` | Particle Data Group, Review of Particle Physics | 13 записа |
| `usstd` | U.S. Standard Atmosphere, 1976 (NOAA/NASA/USAF) | 2 записа |
| `fraden` | J. Fraden, Handbook of Modern Sensors | 43 записа |
| `kundert` | IEC 61672-1, Electroacoustics – Sound level meters | 2 записа |
| `iec751` | IEC 60751, Industrial platinum resistance thermometers | константи и единици |
| `iec60228` | IEC 60228, Conductors of insulated cables | 2 записа |
| `iec60255` | IEC 60255-151, Measuring relays: over/under current protection | 5 записа |
| `iec60479` | IEC 60479-1, Effects of current on human beings and livestock | 2 записа |
| `spangenberg` | K. R. Spangenberg, Vacuum Tubes, McGraw-Hill, 1948 | 11 записа |
| `larminie` | J. Larminie, A. Dicks, Fuel Cell Systems Explained, 2nd ed. | 1 записа |
| `incropera` | T. L. Bergman, A. S. Lavine, Fundamentals of Heat and Mass Transfer (Incropera), 7th ed. | 8 записа |
| `ul1699` | UL 1699, Arc-Fault Circuit-Interrupters | 1 записа |
| `usbc` | USB-IF, USB Type-C Cable and Connector Specification | 1 записа |
| `tia568` | ANSI/TIA-568, Balanced Twisted-Pair Telecommunications Cabling | 1 записа |
| `tda2050` | STMicroelectronics, TDA2050 32 W Hi-Fi Audio Power Amplifier datasheet | 1 записа |
| `iec61131` | IEC 61131-3, Programmable controllers: programming languages | 6 записа |
| `iso13849` | ISO 13849-1, Safety-related parts of control systems | 3 записа |
| `hh` | A. L. Hodgkin, A. F. Huxley, J. Physiol. 117, 1952 | 2 записа |
| `amdahl` | G. M. Amdahl, AFIPS Conf. Proc. 30, 483–485, 1967 | 1 записа |
| `gustafson` | J. L. Gustafson, Commun. ACM 31(5), 532–533, 1988 | 1 записа |
| `moore` | G. E. Moore, Electronics 38(8), 1965; IEDM Tech. Digest, 1975 | 1 записа |
| `q23` | ITU-T Q.23, Technical features of push-button telephone sets | 1 записа |
| `g703` | ITU-T G.703, Physical/electrical characteristics of hierarchical digital interfaces | 3 записа |
| `ungerboeck` | G. Ungerboeck, IEEE Trans. Inf. Theory 28, 55–67, 1982 | 1 записа |
| `widmer` | A. X. Widmer, P. A. Franaszek, IBM J. Res. Dev. 27, 440–451, 1983 | 1 записа |
| `gallager` | R. G. Gallager, IRE Trans. Inf. Theory 8, 21–28, 1962 | 1 записа |
| `arikan` | E. Arıkan, IEEE Trans. Inf. Theory 55, 3051–3073, 2009 | 1 записа |
| `mackay` | D. J. C. MacKay, Information Theory, Inference, and Learning Algorithms | 1 записа |
| `tanenbaum` | A. S. Tanenbaum, D. J. Wetherall, Computer Networks, 5th ed. | 4 записа |
| `kleinrock` | L. Kleinrock, Queueing Systems, Vol. 1: Theory | 8 записа |
| `saleh` | B. E. A. Saleh, M. C. Teich, Fundamentals of Photonics, 3rd ed. | 2 записа |
| `ipc2221` | IPC-2221, Generic Standard on Printed Board Design | 1 записа |
| `planck18` | Planck Collaboration, Planck 2018 results VI. Cosmological parameters, A&A 641, A6, 2020 | 3 записа |
