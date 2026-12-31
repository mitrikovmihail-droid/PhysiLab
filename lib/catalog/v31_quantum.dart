import 'compact.dart';
import 'draw.dart';
import 'dsl.dart';

/// PhysiLab 3.1 · предложения 77–98: квантова, атомна и ядрена физика.
final v31Quantum = <Entry>[
  en(
    'qu.oscillator',
    Cat.quantum,
    Level.university,
    'Квантов хармоничен осцилатор|Quantum harmonic oscillator',
    'Нивата са на равни разстояния, а най-ниското не е нула: трептенето никога не спира напълно.|The levels are equally spaced and the lowest is not zero: the oscillation never stops completely.',
    'Едномерен потенциал ½mω²x², n = 0, 1, 2, …|One-dimensional potential ½mω²x², n = 0, 1, 2, …',
    src: 'griffq:2',
    formula: r'E_n = ħ ω (n + \frac{1}{2})',
    tags: 'нулева енергия ермит трептене молекула',
    demos: [
      sc(
        r'''
        ω|кръгова честота|angular frequency|rad/s|1e14|1e12|1e16|log
        m|маса|mass|kg|1.6726e-27|9.1e-31|5e-26|log
        n|квантово число|quantum number||2|0|8|int''',
        r'''
        E|енергия на нивото|level energy|J|ħ ω (n + \frac{1}{2})
        E_0|нулева енергия|zero-point energy|J|\frac{ħ ω}{2}
        x_0|характерна дължина|characteristic length|m|\sqrt{\frac{ħ}{m ω}}
        x_n|класическа повратна точка|classical turning point|m|x_0 \sqrt{2 n + 1}''',
        draw: (s) {
          final n = s['n'].round(), top = max(5, n + 2.5);
          final pl = s.plot(const Rect.fromLTWH(56, 36, 324, 226), -5, 5, 0, top, x: 'x / x₀', y: 'E / ħω');
          pl.fn((x) => x * x / 2 > top ? double.nan : x * x / 2, C.dim);
          double h(int n, double x) {
            var a = 1.0, b = 2 * x;
            if (n == 0) return 1;
            for (var i = 1; i < n; i++) {
              final c = 2 * x * b - 2 * i * a;
              a = b;
              b = c;
            }
            return b;
          }

          var norm = sqrt(pi);
          for (var i = 1; i <= n; i++) {
            norm *= 2 * i;
          }
          for (var i = 0; i < top - .5; i++) {
            pl.hline(i + .5, i == n ? C.yellow : C.grid);
          }
          pl.fn((x) => n + .5 + .9 * h(n, x) * exp(-x * x / 2) / sqrt(norm) * cos(s.t * 2), C.blue);
          pl.fn((x) => n + .5 + 1.3 * sq(h(n, x)) * exp(-x * x) / norm, C.orange);
          s.text(qv(s, 'E'), const Offset(12, 10), c: C.yellow);
          s.text('ψ', const Offset(330, 10), c: C.blue, bold: true);
          s.text('|ψ|²', const Offset(350, 10), c: C.orange, bold: true);
        },
      ),
    ],
  ),
  en(
    'qu.zeeman',
    Cat.quantum,
    Level.university,
    'Ефект на Зееман|Zeeman effect',
    'Магнитно поле разцепва спектралните линии. Така се измерват полетата на слънчевите петна.|A magnetic field splits spectral lines. This is how sunspot fields are measured.',
    'Слабо поле. Нормалното разцепване е за преходи без спин (S = 0).|Weak field. Normal splitting applies to spinless (S = 0) transitions.',
    src: 'krane:7 griffq:7',
    formula: r'ΔE = μ_B g m_j B',
    tags: 'спектър разцепване магнетон ланде',
    demos: [
      sc(
        r'''
        B|индукция|flux density|T|1|0|10
        g|фактор на Ланде|Landé factor||1|0.5|2.5
        λ|дължина на вълната|wavelength|nm|500|300|800''',
        r'''
        μ_B|магнетон на Бор|Bohr magneton|J/T|\frac{e ħ}{2 m_e}
        ΔE|разместване за Δm = 1|shift for Δm = 1|J|g μ_B B
        Δν|честотно разместване|frequency shift|Hz|\frac{ΔE}{h}
        Δλ|разместване по дължина на вълната|wavelength shift|m|\frac{λ^2 Δν}{c}''',
        x: 'B',
        y: 'Δν',
        draw: (s) {
          final d = 26 * s['B'] / 10;
          s.line(const Offset(90, 50), const Offset(150, 50), C.dim, 2);
          s.line(const Offset(90, 128), const Offset(280, 128), C.dim, 2);
          for (final (i, c) in [(-1, C.red), (0, C.green), (1, C.blue)]) {
            s.line(const Offset(150, 50), Offset(180, 50 - i * d), C.grid);
            s.line(Offset(180, 50 - i * d), Offset(280, 50 - i * d), c, 2);
            s.arrow(Offset(230 + i * 22, 50 - i * d), Offset(230 + i * 22, 126), c);
            final x = 340 + i * d * 1.2;
            s.line(Offset(x, 40), Offset(x, 130), c, 2.5);
          }
          s.text(tr('спектър', 'spectrum'), const Offset(340, 136), align: 0, c: C.dim, size: 10);
          vals(s, ['Δν', 'Δλ']);
        },
      ),
    ],
  ),
  en(
    'qu.dirac',
    Cat.quantum,
    Level.advanced,
    'Уравнение на Дирак|Dirac equation',
    'Съчетава квантовата механика с относителността. От него следват спинът и античастиците.|It unites quantum mechanics with relativity. Spin and antiparticles follow from it.',
    'Свободна частица със спин ½.|Free spin-½ particle.',
    src: 'griffq pdg',
    formula: r'(i ħ γ^μ ∂_μ - m c) ψ = 0',
    tags: 'антиматерия позитрон спин релативистка',
    demos: [
      sc(
        r'''
        p|импулс, единици mc|momentum in units of mc||1|0|5
        m|маса, единици m_e|mass in units of m_e||1|0.1|2000|log''',
        r'''
        E_0|енергия на покой|rest energy|J|m m_e c^2
        E|енергия (+ клон)|energy (+ branch)|J|E_0 \sqrt{1 + p^2}
        E_n|енергия (− клон, античастица)|energy (− branch, antiparticle)|J|-E
        Δ|забранена зона|energy gap|J|2 E_0|Толкова енергия е нужна за раждане на двойка.|This is the energy needed to create a pair.
        β|групова скорост v/c|group velocity v/c||\frac{p}{\sqrt{1 + p^2}}''',
        draw: (s) {
          final pl = s.plot(const Rect.fromLTWH(56, 36, 324, 226), -5, 5, -5, 5, x: 'p / mc', y: 'E / mc²');
          pl.fn((p) => sqrt(1 + p * p), C.blue);
          pl.fn((p) => -sqrt(1 + p * p), C.orange);
          pl.fn((p) => p.abs(), C.grid, w: 1);
          pl.fn((p) => -p.abs(), C.grid, w: 1);
          pl.dot(s['p'], sqrt(1 + sq(s['p'])), C.yellow, guides: true);
          pl.dot(s['p'], -sqrt(1 + sq(s['p'])), C.red);
          final u = sweep(s.t, 2), a = pl.at(0, -1), b = pl.at(0, 1);
          photon(s, a - const Offset(90, 0), a - Offset(90 - 80 * u, 0), C.violet);
          s.ball(Offset(b.dx, a.dy + (b.dy - a.dy) * u), 5, C.blue);
          s.text(qv(s, 'E'), const Offset(12, 10), c: C.blue);
          s.text(qv(s, 'Δ'), const Offset(200, 10), align: 0, c: C.violet);
          s.text(qv(s, 'β'), const Offset(388, 10), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'qu.bell',
    Cat.quantum,
    Level.advanced,
    'Неравенство на Бел (CHSH)|Bell inequality (CHSH)',
    'Всяка теория с локални скрити параметри дава S ≤ 2. Сплетените частици достигат 2√2.|Any theory with local hidden variables gives S ≤ 2. Entangled particles reach 2√2.',
    'Локалност, реализъм и независим избор на настройките дават |S| ≤ 2. Квантовата стойност е за синглетно състояние.|Locality, realism and independent settings give |S| ≤ 2. The quantum value is for the singlet state.'
        .replaceAll('дават |S| ≤ 2', 'дават S ≤ 2')
        .replaceAll('give |S| ≤ 2', 'give S ≤ 2'),
    limits: 'Корелациите не позволяват предаване на информация.|The correlations do not allow signalling.',
    src: 'griffq:12',
    formula: r"S = E(a, b) - E(a, b') + E(a', b) + E(a', b')",
    tags: 'сплитане епр скрити параметри циърелсон',
    demos: [
      sc(
        r'''
        a|настройка a|setting a|°|0|-180|180
        a'|настройка a′|setting a′|°|90|-180|180
        b|настройка b|setting b|°|45|-180|180
        b'|настройка b′|setting b′|°|135|-180|180''',
        r'''
        E_1|корелация E(a, b)|correlation E(a, b)||-\cos(a - b)
        E_2|корелация E(a, b′)|correlation E(a, b′)||-\cos(a - b')
        E_3|корелация E(a′, b)|correlation E(a′, b)||-\cos(a' - b)
        E_4|корелация E(a′, b′)|correlation E(a′, b′)||-\cos(a' - b')
        S|величина на CHSH|CHSH quantity||¦E_1 - E_2 + E_3 + E_4¦|Над 2: локалните скрити параметри са изключени. Най-много 2√2 ≈ 2,828.|Above 2: local hidden variables are excluded. At most 2√2 ≈ 2.828.''',
        x: 'b',
        y: 'S',
        draw: (s) {
          for (final (x, k, c) in [
            (110.0, ['a', 'a′'], C.blue),
            (310.0, ['b', 'b′'], C.orange),
          ]) {
            s.circle(Offset(x, 86), 40, C.line, w: 2);
            for (final (i, n) in k.indexed) {
              final u = Offset(cos(s[n]), -sin(s[n]));
              s.arrow(Offset(x, 86), Offset(x, 86) + u * 38, c.withValues(alpha: i == 0 ? 1 : .55));
              s.text(n, Offset(x, 79) + u * 50, align: 0, c: c);
            }
          }
          final q = (s.t * 60) % 60;
          s.ball(Offset(210 - q, 86), 4, C.violet);
          s.ball(Offset(210 + q, 86), 4, C.violet);
          s.text(qv(s, 'S'), const Offset(210, 12), align: 0, c: s['S'] > 2 ? C.green : C.dim, bold: true);
          s.text(
            s['S'] > 2 ? tr('нарушава S ≤ 2', 'violates S ≤ 2') : tr('съвместимо с S ≤ 2', 'consistent with S ≤ 2'),
            const Offset(210, 30),
            align: 0,
            c: C.dim,
            size: 10.5,
          );
        },
      ),
    ],
  ),
  en(
    'qu.goldenrule',
    Cat.quantum,
    Level.advanced,
    'Златно правило на Ферми|Fermi’s golden rule',
    'Дава скоростта на прехода към множество близки състояния: квадратът на връзката по плътността на крайните състояния.|It gives the transition rate into many close states: coupling squared times the density of final states.',
    'Слабо смущение, непрекъснат спектър, време между краткото начало и изчерпването на началното състояние.|Weak perturbation, continuous spectrum, times after the brief onset and before the initial state is depleted.',
    src: 'griffq:11',
    formula: r'Γ = \frac{2 π}{ħ} V^2 ρ',
    tags: 'преход вероятност разпад смущение',
    demos: [
      sc(
        r'''
        V|матричен елемент|matrix element|meV|0.001|0.0001|0.1|log
        ρ|плътност на крайните състояния|density of final states|1/J|1e24|1e21|1e26|log''',
        r'''
        Γ|скорост на прехода|transition rate|1/s|\frac{2 π V^2 ρ}{ħ}
        τ|средно време|mean lifetime|s|\frac{1}{Γ}
        w|ширина на нивото|level width|J|ħ Γ''',
        x: 'V',
        y: 'Γ',
        draw: (s) {
          s.line(const Offset(80, 84), const Offset(160, 84), C.blue, 3);
          for (var i = 0; i < 22; i++) {
            s.line(Offset(240, 32 + i * 5), Offset(330, 32 + i * 5), C.orange.withValues(alpha: .6), 1.2);
          }
          for (var i = 0; i < 5; i++) {
            final u = sweep(s.t + i * .5, 1.7), y = 84 + (rnd(i) - .5) * 14;
            s.ball(Offset(120 + 160 * smooth(0, 1, u), lerp(84, y, u)), 5, C.yellow);
          }
          s.text('V', const Offset(196, 60), align: 0, c: C.teal);
          s.text('ρ', const Offset(340, 80), c: C.orange);
          vals(s, ['Γ', 'τ']);
        },
      ),
    ],
  ),
  en(
    'qu.ehrenfest',
    Cat.quantum,
    Level.advanced,
    'Теорема на Еренфест|Ehrenfest theorem',
    'Средните стойности на положението и импулса се подчиняват на уравнения като Нютоновите.|The mean position and momentum obey equations like Newton’s.',
    'm⟨x⟩″ = −⟨V′(x)⟩. Съвпада с класическото движение точно само за линейна или хармонична сила.|m⟨x⟩″ = −⟨V′(x)⟩. It equals classical motion exactly only for a linear or harmonic force.',
    limits: '⟨V′(x)⟩ ≠ V′(⟨x⟩) при широк пакет в нелинейно поле.|⟨V′(x)⟩ ≠ V′(⟨x⟩) for a wide packet in a non-linear field.',
    src: 'griffq:3',
    formula: r'm \frac{d^2⟨x⟩}{dt^2} = -⟨\frac{dV}{dx}⟩'.replaceAll('⟨', '〈').replaceAll('⟩', '〉').replaceAll('〈', '').replaceAll('〉', ''),
    tags: 'класическа граница вълнов пакет кохерентно',
    demos: [
      sc(
        r'''
        x_0|начално средно положение|initial mean position|nm|3|-5|5
        ω|честота на ямата|well frequency|rad/s|1e14|1e13|1e15|log
        m|маса, единици m_e|mass in units of m_e||1|0.1|10
        t|време|time|fs|10|0|200''',
        r'''
        x|средно положение в момента t|mean position at time t|m|x_0 \cos(ω t)
        v|средна скорост|mean velocity|m/s|-x_0 ω \sin(ω t)
        σ|ширина на кохерентния пакет|width of the coherent packet|m|\sqrt{\frac{ħ}{2 m m_e ω}}|Не се променя с времето.|It does not change in time.''',
        x: 't',
        y: 'x',
        draw: (s) {
          s.poly([for (var i = -46; i <= 46; i++) Offset(200 + i * 2.6, 140 - i * i * .05)], C.dim, w: 2);
          final x = 200 + 20 * s['x_0'] * 1e9 * cos(s.t * 1.5), w = (20 * s['σ'] * 1e9).clamp(3, 60);
          s.poly([for (var i = -40; i <= 40; i++) Offset(x + i * w / 12, 128 - 70 * exp(-sq(i / 12.0) / 2))], C.blue, w: 2.2);
          s.ball(Offset(x, 140 - sq((x - 200) / 2.6) * .05 - 5), 5, C.orange);
          vals(s, ['x', 'σ']);
        },
      ),
    ],
  ),
  en(
    'qu.dos',
    Cat.quantum,
    Level.advanced,
    'Плътност на състоянията|Density of states',
    'Показва колко квантови състояния има за единица енергия. Зависи от броя на измеренията.|It tells how many quantum states exist per unit energy. It depends on dimensionality.',
    'Свободни електрони с параболичен закон E = p²/2m, отчетен спин.|Free electrons with parabolic dispersion E = p²/2m, spin included.',
    src: 'kittel:6',
    formula: r'g(E) = \frac{1}{2 π^2} (\frac{2 m}{ħ^2})^{\frac{3}{2}} \sqrt{E}',
    tags: 'полупроводник 2d 1d ферми',
    demos: [
      sc(
        r'''
        E|енергия над дъното|energy above the bottom|eV|1|0.01|10
        m|ефективна маса, единици m_e|effective mass in units of m_e||1|0.05|2''',
        r'''
        g_3|3D: на единица обем|3D: per unit volume|1/(J·m³)|\frac{1}{2 π^2} (\frac{2 m m_e}{ħ^2})^{\frac{3}{2}} \sqrt{E}
        g_2|2D: на единица площ|2D: per unit area|1/(J·m²)|\frac{m m_e}{π ħ^2}|Не зависи от енергията.|Independent of energy.
        g_1|1D: на единица дължина|1D: per unit length|1/(J·m)|\frac{1}{π ħ} \sqrt{\frac{2 m m_e}{E}}
        n|концентрация, запълнена до E|density filled up to E|1/m³|\frac{2 E g_3}{3}''',
        x: 'E',
        y: 'g_3',
        draw: (s) {
          for (final (x, n, f, c) in <(double, String, double Function(double), Color)>[
            (60, '3D', (e) => 60 * sqrt(e), C.teal),
            (170, '2D', (e) => 36.0, C.blue),
            (280, '1D', (e) => min(70, 16 / sqrt(max(e, .02))), C.orange),
          ]) {
            s.arrow(Offset(x, 136), Offset(x + 92, 136), C.line);
            s.arrow(Offset(x, 136), Offset(x, 44), C.line);
            s.poly([for (var i = 1; i <= 40; i++) Offset(x + i * 2, 136 - f(i / 40))], c);
            s.text(n, Offset(x + 46, 30), align: 0, c: c, bold: true);
          }
          s.text(qv(s, 'n'), const Offset(12, 8), c: C.yellow);
        },
      ),
    ],
  ),
  en(
    'qu.current',
    Cat.quantum,
    Level.advanced,
    'Поток на вероятността|Probability current',
    'Вероятността не изчезва – тя тече. Токът показва посоката и скоростта на това течение.|Probability does not vanish – it flows. The current shows the direction and rate of this flow.',
    'Нерелативистично уравнение на Шрьодингер с реален потенциал. Две насрещни плоски вълни.|Non-relativistic Schrödinger equation with a real potential. Two counter-propagating plane waves.',
    src: 'griffq:1',
    formula: r'j = \frac{ħ k}{m} (A^2 - B^2)',
    tags: 'непрекъснатост отражение стояща вълна',
    demos: [
      sc(
        r'''
        λ|дължина на вълната на де Бройл|de Broglie wavelength|nm|1|0.1|10
        A|амплитуда надясно|amplitude to the right||1|0|1
        B|амплитуда наляво|amplitude to the left||0.5|0|1''',
        r'''
        k|вълново число|wave number|1/m|\frac{2 π}{λ}
        v|скорост ħk/m|speed ħk/m|m/s|\frac{ħ k}{m_e}
        j|поток на единица плътност|current per unit density|m/s|v (A^2 - B^2)|При A = B се получава стояща вълна и потокът е нула.|For A = B a standing wave forms and the current is zero.
        P_m|най-голяма плътност|largest density||(A + B)^2
        P_n|най-малка плътност|smallest density||(A - B)^2''',
        x: 'B',
        y: 'j',
        draw: (s) {
          final a = s['A'], b = s['B'];
          double p(double x) => a * a + b * b + 2 * a * b * cos(x * .12);
          final l = [for (var x = 40.0; x <= 370; x += 3) Offset(x, 128 - 20 * p(x))];
          s.poly([...l, const Offset(370, 130), const Offset(40, 130)], C.blue.withValues(alpha: .3), close: true, fill: true);
          s.poly(l, C.blue);
          final d = a * a - b * b;
          for (var i = 0; i < 9; i++) {
            final x = 45 + (i * 36 + s.t * 30 * d) % 320;
            if (d.abs() > .01) s.vec(Offset(x, 138), 22 * d, 0, C.orange);
          }
          s.text(qv(s, 'j'), const Offset(12, 8), c: C.orange);
          s.text('|ψ|²', const Offset(388, 8), align: 1, c: C.blue, bold: true);
        },
      ),
    ],
  ),
  en(
    'qu.angular',
    Cat.quantum,
    Level.university,
    'Квантуване на момента на импулса|Quantisation of angular momentum',
    'Големината и проекцията на момента имат само определени стойности, затова векторът може да лежи само върху дадени конуси.|The magnitude and projection have only certain values, so the vector can lie only on certain cones.',
    'Орбитален момент: l = 0, 1, 2, …; m = −l … l.|Orbital angular momentum: l = 0, 1, 2, …; m = −l … l.',
    src: 'griffq:4 krane:7',
    formula: r'L = ħ \sqrt{l (l + 1)},  L_z = m ħ',
    tags: 'орбитално квантово число проекция векторен модел',
    demos: [
      sc(
        r'''
        l|орбитално квантово число|orbital quantum number||2|1|5|int
        q|m като дял от l|m as a fraction of l||0.5|-1|1''',
        r'''
        L|големина на момента|magnitude|J·s|ħ \sqrt{l (l + 1)}
        L_m|най-голяма проекция|largest projection|J·s|l ħ|По-малка е от L: моментът никога не сочи точно по оста.|Smaller than L: the vector never points exactly along the axis.
        α|най-малък ъгъл с оста|smallest angle with the axis|°|\arccos \frac{l}{\sqrt{l (l + 1)}}
        N|брой възможни проекции|number of projections||2 l + 1''',
        draw: (s) {
          const o = Offset(200, 152);
          final l = s['l'].round(), k = 92 / sqrt(l * (l + 1)), L = 92.0, m = (s['q'] * l).round();
          s.arrow(const Offset(200, 262), const Offset(200, 40), C.dim, label: 'z');
          s.circle(o, L, C.grid);
          for (var i = -l; i <= l; i++) {
            final z = i * k, r = sqrt(L * L - z * z), sel = i == m;
            s.path(
              Path()..addOval(Rect.fromCenter(center: Offset(200, 152 - z), width: 2 * r, height: r * .4)),
              sel ? C.yellow : C.line,
              w: sel ? 2 : 1,
            );
            s.text('m = $i', Offset(306, 145 - z), c: sel ? C.yellow : C.dim, size: 10.5);
            if (sel) s.arrow(o, Offset(200 + r * cos(s.t), 152 - z + r * .2 * sin(s.t)), C.orange, label: 'L');
          }
          vals(s, ['L', 'L_m', 'α']);
        },
      ),
    ],
  ),
  en(
    'qu.franckhertz',
    Cat.quantum,
    Level.university,
    'Опит на Франк–Херц|Franck–Hertz experiment',
    'Електроните губят енергия на порции при удари с живачни атоми, затова токът пада на всеки 4,9 V – пряко доказателство за енергийните нива.|Electrons lose energy in portions when hitting mercury atoms, so the current dips every 4.9 V – direct evidence of energy levels.',
    'Живачни пари, първо възбудено ниво 4,9 eV.|Mercury vapour, first excited level 4.9 eV.',
    limits: 'Разстоянието между минимумите и λ са точни; самата форма на кривата е илюстрация, защото зависи от температурата, геометрията и контактната разлика.|The spacing of dips and λ are exact; the curve shape is illustrative because it depends on temperature, geometry and contact potential.',
    src: 'krane:6 up3:6',
    formula: r'e ΔU = ΔE = \frac{h c}{λ}',
    tags: 'живак възбудени нива минимум ток',
    demos: [
      sc(
        r'''
        U|ускоряващо напрежение|accelerating voltage|V|12|0|30
        E_1|енергия на възбуждане (Hg)|excitation energy (Hg)|eV|4.89|2|20
        U_c|контактна разлика|contact potential|V|0|0|3''',
        r'''
        ΔU|разстояние между минимумите|spacing of the dips|V|\frac{E_1}{e}
        λ|излъчена вълна|emitted wavelength|m|\frac{h c}{E_1}|За живак: 253,7 nm, ултравиолет.|For mercury: 253.7 nm, ultraviolet.
        k|възможни удари (цяло число надолу)|possible collisions (round down)||\frac{U - U_c}{ΔU}''',
        draw: (s) {
          final d = s['ΔU'], pl = s.plot(const Rect.fromLTWH(56, 132, 324, 132), 0, 30, 0, 1.25, x: 'U, V', y: tr('ток (усл.)', 'current (arb.)'));
          double i(double u) {
            final v = max(0, u - s['U_c']), n = v / d, f = n - n.floor();
            return .035 * v * (n < 1 ? 1 : .55 + .45 * f) * (1 - .75 * exp(-sq((f < .5 ? f : f - 1) / .13)) * (n > .5 ? 1 : 0));
          }

          pl.fn(i, C.teal);
          pl.dot(s['U'], i(s['U']), C.yellow, guides: true);
          s.rect(const Rect.fromLTWH(60, 44, 290, 62), C.line, w: 2, round: 14);
          s.line(const Offset(74, 54), const Offset(74, 96), C.orange, 4);
          for (var y = 52.0; y < 100; y += 8) {
            s.line(Offset(290, y), Offset(290, y + 4), C.steel, 3);
          }
          s.line(const Offset(334, 54), const Offset(334, 96), C.blue, 4);
          final n = max(0, s['U'] - s['U_c']) / d;
          for (var e = 0; e < 7; e++) {
            final q = (rnd(e) + s.t * .35) % 1, x = 78 + q * 212, en = n * q, y = 54 + rnd(e, 4) * 42, f = en - en.floor();
            s.ball(Offset(x, y), 3.4, Color.lerp(C.blue, C.red, f)!);
            if (en > 1 && f < .12) s.glow(Offset(x, y), 14, C.violet);
          }
          s.text(qv(s, 'ΔU'), const Offset(12, 10), c: C.yellow);
          s.text(qv(s, 'λ'), const Offset(388, 10), align: 1, c: C.violet);
        },
      ),
    ],
  ),
  en(
    'qu.auger',
    Cat.quantum,
    Level.university,
    'Ефект на Оже|Auger effect',
    'Празнина във вътрешен слой се запълва, а енергията не излиза като рентгенов фотон, а изхвърля друг електрон.|A vacancy in an inner shell is filled, but the energy ejects another electron instead of leaving as an X-ray photon.',
    'Приблизителна енергия от енергиите на свързване; пренебрегнати са релаксацията и работата на спектрометъра.|Approximate energy from binding energies; relaxation and spectrometer work function are neglected.',
    limits: 'Точните Оже енергии се взимат от таблици.|Exact Auger energies come from tables.',
    src: 'krane:8 kittel',
    formula: r'E_k ≈ E_K - E_{L1} - E_{L3}',
    tags: 'спектроскопия повърхност рентген електрон',
    demos: [
      sc(
        r'''
        E_K|свързване в K слоя (Cu)|K-shell binding (Cu)|keV|8.979|8|30
        E_1|свързване на запълващия|binding of the filling electron|keV|0.952|0.01|4
        E_3|свързване на изхвърления|binding of the ejected electron|keV|0.933|0.01|4''',
        r'''
        E_X|енергия, ако излезе фотон|energy if a photon leaves|J|E_K - E_1
        E_k|енергия на Оже електрона|Auger electron energy|J|E_K - E_1 - E_3''',
        x: 'E_1',
        y: 'E_k',
        draw: (s) {
          const o = Offset(200, 84);
          s.ball(o, 9, C.red);
          s.circle(o, 28, C.line);
          s.circle(o, 56, C.line);
          final u = s.t % 4, a = clamp01(u - .8), b = clamp01((u - 1.8) / 1.5);
          s.circle(o + const Offset(28, 0), 5, C.red, w: 1.4);
          s.ball(o + const Offset(-28, 0), 5, C.blue);
          s.ball(o + Offset.lerp(const Offset(48, -29), const Offset(28, 0), a)!, 5, C.orange);
          for (final f in [2.2, 4.0]) {
            s.ball(o + Offset(cos(f), sin(f)) * 56, 5, C.blue);
          }
          s.ball(o + const Offset(48, 29) + const Offset(110, 26) * b, 5, C.yellow);
          s.text('K', o + const Offset(-10, -44), c: C.dim);
          s.text('L', o + const Offset(-10, -72), c: C.dim);
          vals(s, ['E_k', 'E_X']);
        },
      ),
    ],
  ),
  en(
    'qu.davisson',
    Cat.quantum,
    Level.university,
    'Опит на Дейвисън–Джърмър|Davisson–Germer experiment',
    'Електрони, отразени от никелов кристал, дават дифракционен максимум – доказателство, че частиците са и вълни.|Electrons reflected from a nickel crystal give a diffraction maximum – proof that particles are also waves.',
    'Повърхностна решетка с период D = 0,215 nm; d·sin φ = λ. Нерелативистични електрони.|Surface grating with period D = 0.215 nm; D·sin φ = λ. Non-relativistic electrons.',
    src: 'up3:6 krane:4',
    formula: r'λ = \frac{h}{\sqrt{2 m_e e U}} = D \sin φ',
    tags: 'дифракция електрони никел вълни',
    demos: [
      sc(
        r'''
        U|ускоряващо напрежение|accelerating voltage|V|54|35|400
        D|период на повърхността|surface period|nm|0.215|0.21|0.5''',
        r'''
        λ|дължина на вълната на де Бройл|de Broglie wavelength|m|\frac{h}{\sqrt{2 m_e e U}}
        φ|ъгъл на максимума|angle of the maximum|°|\arcsin \frac{λ}{D}|При 54 V опитът дава 50°.|At 54 V the experiment gives 50°.''',
        x: 'U',
        y: 'φ',
        draw: (s) {
          for (var j = 0; j < 3; j++) {
            for (var i = 0; i < 9; i++) {
              s.ball(Offset(128 + i * 18, 122 + j * 13), 5, C.steel);
            }
          }
          const o = Offset(200, 116);
          final a = s['φ'], u = Offset(sin(a), -cos(a));
          s.arrow(const Offset(200, 14), o, C.blue);
          s.poly([
            for (var i = 0; i <= 60; i++) o + Offset(sin(i * pi / 120), -cos(i * pi / 120)) * (28 + 62 * exp(-sq((i * pi / 120 - a) / .12))),
          ], C.teal);
          s.arrow(o, o + u * 98, C.orange);
          s.angle(o, 34, pi / 2 - a, pi / 2, 'φ');
          vals(s, ['λ', 'φ']);
        },
      ),
    ],
  ),
  en(
    'qu.lamb',
    Cat.quantum,
    Level.advanced,
    'Лембово изместване|Lamb shift',
    'Две нива на водорода, равни според Дирак, се различават с около 1 GHz заради квантовите флуктуации на полето.|Two hydrogen levels that Dirac’s theory predicts to be equal differ by about 1 GHz due to quantum fluctuations of the field.',
    'Водород, нива 2S½ и 2P½. Стойността е измерена, не се извежда тук.|Hydrogen, levels 2S½ and 2P½. The value is measured, not derived here.',
    limits: 'Пълното пресмятане изисква квантова електродинамика.|The full calculation requires quantum electrodynamics.',
    src: 'krane pdg',
    formula: r'ΔE = h ν',
    tags: 'кед водород вакуум микровълни',
    demos: [
      sc(
        r'''
        ν|измерена честота 2S½–2P½|measured 2S½–2P½ frequency|GHz|1.0578|0.5|2''',
        r'''
        ΔE|енергийна разлика|energy difference|J|h ν
        λ|микровълна на прехода|transition microwave|m|\frac{c}{ν}
        k|дял от енергията на нивото n = 2|fraction of the n = 2 level energy||\frac{ΔE}{\frac{m_e e^4}{32 ε_0^2 h^2}}''',
        x: 'ν',
        y: 'ΔE',
        draw: (s) {
          for (final (x, n) in [(50.0, tr('Бор', 'Bohr')), (160.0, tr('Дирак', 'Dirac')), (270.0, tr('измерено', 'measured'))]) {
            s.text(n, Offset(x + 40, 134), align: 0, c: C.dim);
          }
          s.line(const Offset(50, 70), const Offset(130, 70), C.blue, 2.5);
          s.line(const Offset(160, 56), const Offset(240, 56), C.teal, 2.5);
          s.line(const Offset(160, 96), const Offset(240, 96), C.teal, 2.5);
          s.line(const Offset(270, 56), const Offset(350, 56), C.teal, 2.5);
          final d = 14 * s['ν'] / 1.0578e9;
          s.line(const Offset(270, 98), const Offset(350, 98), C.orange, 2.5);
          s.line(Offset(270, 98 - d), Offset(350, 98 - d), C.yellow, 2.5);
          s.text('2P½', const Offset(354, 94), c: C.orange, size: 10);
          s.text('2S½', Offset(354, 88 - d), c: C.yellow, size: 10);
          s.text('2P³⁄₂', const Offset(354, 49), c: C.teal, size: 10);
          s.ball(Offset(310, 98 - d * (.5 + .5 * sin(s.t * 3))), 4, C.red);
          vals(s, ['ΔE', 'λ']);
        },
      ),
    ],
  ),
  en(
    'qu.josephson',
    Cat.quantum,
    Level.university,
    'Ефект на Джоузефсън|Josephson effect',
    'Свръхпроводящ ток тече през тънък изолатор без напрежение. При постоянно напрежение той трепти с точно определена честота.|A supercurrent flows through a thin insulator without voltage. With a constant voltage it oscillates at an exactly defined frequency.',
    'Два свръхпроводника със слаба връзка.|Two superconductors with a weak link.',
    src: 'tinkham:6',
    formula: r'I = I_c \sin φ,  f = \frac{2 e U}{h}',
    tags: 'squid еталон за волт куперови двойки',
    demos: [
      sc(
        r'''
        I_c|критичен ток|critical current|µA|10|0.1|1000|log
        U|напрежение върху прехода|junction voltage|µV|10|0|1000
        φ|начална фазова разлика|initial phase difference|°|30|-180|180''',
        r'''
        I_0|ток при U = 0|current at U = 0|A|I_c \sin φ
        f|честота при U ≠ 0|frequency at U ≠ 0|Hz|\frac{2 e U}{h}
        K_J|константа на Джоузефсън|Josephson constant|Hz/V|\frac{2 e}{h}|Точно 483 597,848 GHz/V – така се възпроизвежда волтът.|Exactly 483 597.848 GHz/V – this is how the volt is realised.''',
        x: 'U',
        y: 'f',
        draw: (s) {
          s.rect(const Rect.fromLTWH(80, 60, 110, 46), C.blue.withValues(alpha: .5), fill: true);
          s.rect(const Rect.fromLTWH(202, 60, 110, 46), C.blue.withValues(alpha: .5), fill: true);
          s.rect(const Rect.fromLTWH(190, 60, 12, 46), C.orange, fill: true, round: 0);
          final p = s['φ'] + (s['U'] > 0 ? s.t * 2.5 : 0), j = sin(p);
          for (final (x, f) in [(135.0, p), (257.0, 0.0)]) {
            s.circle(Offset(x, 83), 16, C.line);
            s.line(Offset(x, 83), Offset(x + 16 * cos(f), 83 - 16 * sin(f)), C.yellow, 2.5);
          }
          s.vec(Offset(196 - 30 * j, 126), 60 * j, 0, C.red, label: 'I');
          vals(s, ['I_0', 'f']);
        },
      ),
    ],
  ),
  en(
    'qu.clock',
    Cat.quantum,
    Level.university,
    'Атомен часовник|Atomic clock',
    'Секундата се определя чрез прехода в цезия: 9 192 631 770 периода. Микровълна се настройва, докато атомите реагират най-силно.|The second is defined by the caesium transition: 9 192 631 770 periods. A microwave is tuned until the atoms respond most strongly.',
    'Определение на SI за ¹³³Cs в основно състояние, несмутен атом. Преход по схемата на Раби.|SI definition for ¹³³Cs in the ground state, unperturbed atom. Rabi interrogation.',
    src: 'si griffq:11',
    formula: r'Δν_{Cs} = 9 192 631 770 \t{ Hz}'.replaceAll('9 192 631 770', '9192631770'),
    tags: 'цезий секунда раби gps време',
    demos: [
      sc(
        r'''
        δ|отстройка на генератора|oscillator detuning|Hz|20|-500|500
        τ|време на взаимодействие|interaction time|ms|5|1|100''',
        r'''
        Ω|честота на Раби за π-импулс|Rabi frequency for a π pulse|rad/s|\frac{π}{τ}
        W|обобщена честота|generalised frequency|rad/s|\sqrt{Ω^2 + (2 π δ)^2}
        P|вероятност за преход|transition probability||\frac{Ω^2}{W^2} (\sin(\frac{W τ}{2}))^2
        y|относителна грешка|relative error||\frac{δ}{9192631770}
        d|грешка за денонощие|error per day|s|86400 y''',
        x: 'δ',
        y: 'P',
        draw: (s) {
          s.block(const Rect.fromLTWH(20, 70, 50, 28), C.steel, 'Cs');
          s.rect(const Rect.fromLTWH(130, 56, 120, 56), C.line, w: 2);
          photon(s, const Offset(190, 24), const Offset(190, 54), C.violet, lambda: 8);
          for (var i = 0; i < 9; i++) {
            final q = (i / 9 + s.t * .15) % 1, x = 72 + q * 250;
            s.ball(Offset(x, 84), 4.5, x > 250 && rnd(i) < s['P'] ? C.orange : (x > 130 && x < 250 ? C.violet : C.blue));
          }
          s.block(const Rect.fromLTWH(326, 68, 54, 32), C.steel, tr('брой', 'count'));
          s.text(qv(s, 'P'), const Offset(12, 10), c: C.yellow);
          s.text(qv(s, 'd'), const Offset(388, 10), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'nu.dose',
    Cat.nuclear,
    Level.school,
    'Дозиметрия|Dosimetry',
    'Погълнатата доза е енергия на килограм. За биологичния ефект тя се умножава по вида лъчение и чувствителността на органа.|Absorbed dose is energy per kilogram. For biological effect it is weighted by radiation type and tissue sensitivity.',
    'Само учебно. Доза D (Gy), еквивалентна H и ефективна E (Sv) са различни величини.|Educational only. Absorbed D (Gy), equivalent H and effective E (Sv) are different quantities.',
    limits: 'Не се използва за медицински решения или за оценка на реално облъчване.|Not for medical decisions or for assessing a real exposure.',
    src: 'krane pdg:36',
    formula: r'D = \frac{W}{m},  H = w_R D,  E = w_T H',
    tags: 'грей сиверт радиация защита фон',
    demos: [
      sc(
        r'''
        W|погълната енергия|absorbed energy|mJ|1|0|100
        m|маса на тъканта|tissue mass|kg|0.5|0.01|100
        w_R|тегло на лъчението (γ = 1, α = 20)|radiation weight (γ = 1, α = 20)||1|1|20
        w_T|тегло на органа (бял дроб 0,12)|tissue weight (lung 0.12)||0.12|0.01|1''',
        r'''
        D|погълната доза|absorbed dose|Gy|\frac{W}{m}
        H|еквивалентна доза|equivalent dose|Sv|w_R D
        E|ефективна доза|effective dose|Sv|w_T H''',
        x: 'w_R',
        y: 'H',
        draw: (s) {
          bars(
            s,
            [('D, Gy', s['D'], C.blue), ('H, Sv', s['H'], C.orange), ('E, Sv', s['E'], C.green)],
            r: const Rect.fromLTWH(120, 40, 200, 84),
            f: (v) => fq(v, '', 3),
          );
        },
      ),
      sc(
        r'''
        P|мощност на дозата на 1 m|dose rate at 1 m|µSv/h|20|0.1|1000|log
        r|разстояние|distance|m|2|0.2|10
        t|време|time|h|1|0.01|24
        n|слоеве на полуотслабване|half-value layers||1|0|10''',
        r'''
        k|отслабване от екрана|shield attenuation||2^{-n}
        E|получена доза|dose received|Sv|\frac{P t k}{r^2}|Три защити: по-кратко време, по-голямо разстояние, екран.|Three protections: less time, more distance, shielding.''',
        x: 'r',
        y: 'E',
        title: 'Време, разстояние, екран|Time, distance, shielding',
      ),
    ],
  ),
  en(
    'nu.breitwigner',
    Cat.nuclear,
    Level.advanced,
    'Формула на Брайт–Вигнер|Breit–Wigner formula',
    'Около резонанса вероятността за реакция рязко расте. Ширината на пика показва колко кратко живее междинното състояние.|Near a resonance the reaction probability rises sharply. The peak width shows how briefly the intermediate state lives.',
    'Един изолиран резонанс, s-вълна, спинов множител 1.|A single isolated resonance, s-wave, spin factor 1.',
    src: 'krane pdg:49',
    formula: r'σ = \frac{π}{k^2} \frac{Γ_a Γ_b}{(E - E_r)^2 + \frac{Γ^2}{4}}',
    tags: 'неутрон резонанс сечение улавяне',
    demos: [
      sc(
        r'''
        E|енергия на неутрона|neutron energy|eV|6.6|1|15
        E_r|резонансна енергия|resonance energy|eV|6.67|2|14
        Γ_a|входна ширина|entrance width|meV|1.5|0.1|100
        Γ_b|ширина на реакцията|reaction width|meV|23|1|500''',
        r'''
        k|вълново число|wave number|1/m|\frac{\sqrt{2 m_n E}}{ħ}
        Γ|пълна ширина|total width|J|Γ_a + Γ_b
        σ|сечение|cross-section|m²|\frac{π}{k^2} \frac{Γ_a Γ_b}{(E - E_r)^2 + \frac{Γ^2}{4}}
        τ|време на живот|lifetime|s|\frac{ħ}{Γ}''',
        draw: (s) {
          final er = s['E_r'] / 1.602176634e-19,
              pl = s.plot(const Rect.fromLTWH(56, 40, 324, 220), er - 1, er + 1, -28, -22, x: 'E, eV', y: 'lg σ, m²');
          final g = s['Γ'], ab = s['Γ_a'] * s['Γ_b'];
          double f(double x) {
            final e = x * 1.602176634e-19, k2 = 2 * 1.67492750056e-27 * e / sq(1.054571817e-34);
            return log(pi / k2 * ab / (sq(e - s['E_r']) + g * g / 4)) / ln10;
          }

          pl.fn(f, C.teal);
          final e = (s['E'] / 1.602176634e-19).clamp(er - 1, er + 1).toDouble();
          pl.dot(e, f(e), C.yellow, guides: true);
          s.text(qv(s, 'σ'), const Offset(12, 10), c: C.yellow);
          s.text(qv(s, 'τ'), const Offset(388, 10), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'nu.mott',
    Cat.nuclear,
    Level.advanced,
    'Разсейване на Мот|Mott scattering',
    'Поправя формулата на Ръдърфорд за бързи електрони: спинът потиска разсейването назад.|It corrects Rutherford’s formula for fast electrons: spin suppresses backscattering.',
    'Релативистични електрони върху тежко точково ядро, борново приближение (Zα ≪ 1).|Relativistic electrons on a heavy point nucleus, Born approximation (Zα ≪ 1).',
    src: 'krane pdg',
    formula: r'σ_M = σ_R (1 - β^2 \sin^2 \frac{θ}{2})',
    tags: 'електрони ядро сечение спин ръдърфорд',
    demos: [
      sc(
        r'''
        Z|заряд на ядрото|nuclear charge||6|1|20|int
        E|кинетична енергия|kinetic energy|MeV|10|0.1|200|log
        θ|ъгъл|angle|°|60|5|180''',
        r'''
        γ|Лоренцов фактор|Lorentz factor||1 + \frac{E}{m_e c^2}
        β|скорост v/c|speed v/c||\sqrt{1 - \frac{1}{γ^2}}
        a|Z e²/(4πε₀ p v)|Z e²/(4πε₀ p v)|m|\frac{Z e^2}{4 π ε_0 γ m_e c^2 β^2}
        σ_R|сечение по Ръдърфорд|Rutherford cross-section|m²/sr|\frac{a^2}{4 (\sin(\frac{θ}{2}))^4}
        σ_M|сечение по Мот|Mott cross-section|m²/sr|σ_R (1 - β^2 (\sin(\frac{θ}{2}))^2)
        k|отношение Мот/Ръдърфорд|Mott/Rutherford ratio||\frac{σ_M}{σ_R}''',
        x: 'θ',
        y: 'k',
        draw: (s) {
          const o = Offset(210, 90);
          s.ball(o, 9, C.red, '+');
          for (var i = 0; i < 9; i++) {
            final b = (i - 4) * 12.0 + 3, th = 2 * atan(9 / b), q = (s.t * 90 + rnd(i) * 300) % 330;
            final p = q < 150 ? Offset(60 + q, 90 - b) : Offset(210 + (q - 150) * cos(th), 90 - b + (q - 150) * sin(th));
            s.circle(p, 3, C.blue, fill: true);
          }
          vals(s, ['σ_M', 'σ_R', 'k']);
        },
      ),
    ],
  ),
  en(
    'qu.born',
    Cat.quantum,
    Level.advanced,
    'Борново приближение|Born approximation',
    'При слаб потенциал амплитудата на разсейване е Фуриеровият образ на потенциала.|For a weak potential the scattering amplitude is the Fourier transform of the potential.',
    'Слаб краткодействащ потенциал или висока енергия. Пример с потенциал на Юкава.|Weak short-range potential or high energy. Example with a Yukawa potential.',
    src: 'griffq:10',
    formula: r'f(q) = -\frac{2 m}{ħ^2 q} ∫ r V(r) \sin(q r) dr',
    tags: 'разсейване юкава фурие екраниране',
    demos: [
      sc(
        r'''
        V_0|сила на потенциала (V = V₀a·e^(−r/a)/r)|potential strength (V = V₀a·e^(−r/a)/r)|eV|1|0.01|20
        a|обхват|range|nm|0.1|0.01|1
        E|енергия на електрона|electron energy|eV|100|1|10000|log
        θ|ъгъл|angle|°|30|0|180''',
        r'''
        k|вълново число|wave number|1/m|\frac{\sqrt{2 m_e E}}{ħ}
        q|предаден импулс / ħ|momentum transfer / ħ|1/m|2 k \sin(\frac{θ}{2})
        f|амплитуда на разсейване|scattering amplitude|m|-\frac{2 m_e V_0 a^3}{ħ^2 (1 + q^2 a^2)}
        σ|диференциално сечение|differential cross-section|m²/sr|f^2
        w|мярка за слабост (трябва ≪ 1)|weakness measure (needs ≪ 1)||\frac{2 m_e V_0 a^2}{ħ^2}''',
        x: 'θ',
        y: 'σ',
        draw: (s) {
          const o = Offset(200, 84);
          for (var i = 5; i > 0; i--) {
            s.circle(o, i * 7, C.violet.withValues(alpha: .12), fill: true);
          }
          for (var i = 0; i < 7; i++) {
            final x = 40 + (i * 20 + s.t * 25) % 130;
            s.line(Offset(x, 40), Offset(x, 128), C.blue, 1.3);
          }
          final q0 = s['a'] * 2 * s['k'];
          for (var i = 0; i < 6; i++) {
            final r = 20 + (i * 24 + s.t * 25) % 144;
            for (var j = -11; j < 11; j++) {
              final a = j * pi / 12, w = 1 / sq(1 + sq(q0 * sin(a / 2)));
              s.path(Path()..addArc(Rect.fromCircle(center: o, radius: r), a, pi / 12), C.orange.withValues(alpha: clamp01(w * (1 - r / 170))), w: 2);
            }
          }
          vals(s, ['σ', 'w']);
        },
      ),
    ],
  ),
  en(
    'nu.forces',
    Cat.nuclear,
    Level.school,
    'Основни взаимодействия|Fundamental interactions',
    'Четири взаимодействия управляват природата: силно, електромагнитно, слабо и гравитационно.|Four interactions govern nature: strong, electromagnetic, weak and gravitational.',
    'Обхватът ħ/mc е оценка за преносител с маса m. Сравнението електричество–гравитация е за два протона.|The range ħ/mc is an estimate for a carrier of mass m. The electric–gravity comparison is for two protons.',
    limits: 'Относителните „сили“ зависят от енергията и разстоянието; едно число не ги описва напълно.|Relative strengths depend on energy and distance; one number does not describe them fully.',
    src: 'pdg krane',
    formula: r'r ≈ \frac{ħ}{m c}',
    tags: 'глуон фотон w z бозон гравитон обхват',
    demos: [
      sc(
        r'''
        m|маса на преносителя (W бозон)|carrier mass (W boson)|GeV|80.4|0.1|200|log
        d|разстояние между протоните|distance between the protons|fm|2|0.5|10''',
        r'''
        r|обхват|range|m|\frac{ħ c}{m}|Маса в единици енергия: r = ħc/(mc²).|Mass in energy units: r = ħc/(mc²).
        F_e|електрично отблъскване|electric repulsion|N|\frac{e^2}{4 π ε_0 d^2}
        F_g|гравитационно привличане|gravitational attraction|N|\frac{G m_p^2}{d^2}
        k|отношение|ratio||\frac{F_e}{F_g}''',
        x: 'm',
        y: 'r',
        draw: (s) {
          for (final (i, (n, c, q)) in [
            (tr('силно: глуони, ~1 fm', 'strong: gluons, ~1 fm'), C.red, 1.0),
            (tr('електромагнитно: фотон, ∞', 'electromagnetic: photon, ∞'), C.yellow, .7),
            (tr('слабо: W, Z, ~10⁻¹⁸ m', 'weak: W, Z, ~10⁻¹⁸ m'), C.green, .4),
            (tr('гравитация: ∞', 'gravity: ∞'), C.blue, .2),
          ].indexed) {
            final y = 34.0 + i * 29;
            s.ball(Offset(30, y), 6, c);
            s.ball(Offset(130, y), 6, c);
            photon(s, Offset(38, y), Offset(122, y), c.withValues(alpha: .3 + .7 * q), amp: 5);
            s.text(n, Offset(150, y - 8), c: c);
          }
          s.text(qv(s, 'k'), const Offset(388, 142), align: 1, c: C.dim);
        },
      ),
    ],
  ),
  en(
    'qu.feynman',
    Cat.quantum,
    Level.advanced,
    'Диаграми на Файнман|Feynman diagrams',
    'Рисунка на член от пресмятането: линиите са частици, върховете – взаимодействия. Не е снимка на траектории.|A picture of a term in a calculation: lines are particles, vertices are interactions. It is not a picture of trajectories.',
    'Квантова електродинамика, най-нисък ред. Времето тече надясно.|Quantum electrodynamics, lowest order. Time runs to the right.',
    limits: 'Всеки връх добавя множител √α, затова сложните диаграми допринасят малко. Мислената частица не може да се наблюдава пряко.|Each vertex adds a factor √α, so complex diagrams contribute little. A virtual particle cannot be observed directly.',
    src: 'pdg',
    formula: r'\t{амплитуда} ∝ α^{\frac{n}{2}}'.replaceAll(r'\t{амплитуда}', 'M'),
    tags: 'виртуален фотон кед върхове',
    demos: [
      sc(
        r'''
        E|енергия на електрона (център на масите)|electron energy (centre of mass)|MeV|10|1|1000|log
        θ|ъгъл на разсейване|scattering angle|°|60|5|180
        n|брой върхове|number of vertices||2|2|8|int''',
        r'''
        q|предаден импулс (E ≫ m_e c²)|momentum transfer (E ≫ m_e c²)|J|2 E \sin(\frac{θ}{2})|Енергията и импулсът се запазват във всеки връх.|Energy and momentum are conserved at each vertex.
        r|обхват на обмена|exchange range|m|\frac{ħ c}{q}
        α|константа на фината структура|fine-structure constant||\frac{e^2}{4 π ε_0 ħ c}
        M|порядък на амплитудата|order of the amplitude||α^{\frac{n}{2}}''',
        x: 'θ',
        y: 'q',
        draw: (s) {
          const a = Offset(200, 52), b = Offset(200, 118);
          for (final (p, q, c) in [
            (const Offset(90, 24), a, C.blue),
            (a, const Offset(310, 24), C.blue),
            (const Offset(90, 146), b, C.orange),
            (b, const Offset(310, 146), C.orange),
          ]) {
            s.line(p, q, c, 2.4);
            s.arrow(Offset.lerp(p, q, .35)!, Offset.lerp(p, q, .58)!, c, w: 2.4);
          }
          photon(s, a, b, C.yellow, lambda: 11);
          s.circle(a, 4, C.text, fill: true);
          s.circle(b, 4, C.text, fill: true);
          s.text('e⁻', const Offset(74, 22), c: C.blue);
          s.text('e⁻', const Offset(74, 138), c: C.orange);
          s.text('γ', const Offset(212, 77), c: C.yellow);
          s.text(qv(s, 'q'), const Offset(12, 60), c: C.dim);
          s.text(qv(s, 'M'), const Offset(12, 76), c: C.dim);
        },
      ),
    ],
  ),
  en(
    'qu.neutrino',
    Cat.quantum,
    Level.advanced,
    'Осцилации на неутрино и ефект MSW|Neutrino oscillations and the MSW effect',
    'Неутриното променя вида си в полет. В плътно вещество електроните усилват превръщането.|A neutrino changes flavour in flight. In dense matter electrons enhance the conversion.',
    'Две неутрино, постоянна електронна плътност, кохерентно разпространение.|Two flavours, constant electron density, coherent propagation.',
    limits: 'В Слънцето плътността се мени и преходът е адиабатен; тук тя е постоянна. Знакът е за неутрино, не за антинеутрино.|In the Sun the density varies and conversion is adiabatic; here it is constant. The sign is for neutrinos, not antineutrinos.',
    src: 'pdg:14',
    formula: r'P = \sin^2 2θ_m \sin^2 \frac{Δm_m^2 L}{4 E}',
    tags: 'аромати слънчеви смесване резонанс',
    demos: [
      sc(
        r'''
        D|разлика на квадратите на масите|mass-squared difference|10⁻⁵ eV²|7.5|0.1|300
        θ|ъгъл на смесване|mixing angle|°|33.4|1|44
        E|енергия|energy|MeV|10|0.1|100|log
        ρ|плътност|density|g/cm³|100|0|200
        L|път|path|km|200|0|2000''',
        r'''
        N|концентрация на електрони (Yₑ = 0,5)|electron density (Yₑ = 0.5)|1/m³|500 ρ N_A
        A|влияние на веществото 2√2·G_F·N·E|matter term 2√2·G_F·N·E|J²|2 \sqrt{2} · 1.435851 · 10^{-62} N E
        C|ефективна разлика|effective difference|J²|\sqrt{(D \cos(2 θ) - A)^2 + (D \sin(2 θ))^2}
        S|смесване във веществото sin²2θₘ|mixing in matter sin²2θₘ||\frac{(D \sin(2 θ))^2}{C^2}|Достига 1 при резонанса D·cos 2θ = A.|Reaches 1 at the resonance D·cos 2θ = A.
        P|вероятност за превръщане|conversion probability||S (\sin(\frac{C L}{4 E ħ c}))^2''',
        x: 'ρ',
        y: 'S',
        draw: (s) {
          final k = s['C'] / (4 * s['E'] * 1.054571817e-34 * 299792458) * s['L'];
          s.rect(const Rect.fromLTWH(40, 44, 320, 60), C.orange.withValues(alpha: .08 + .3 * s['ρ'] / 2e5), fill: true);
          s.poly([for (var i = 0; i <= 160; i++) Offset(40 + i * 2.0, 104 - 60 * (1 - s['S'] * sq(sin(k.clamp(0, 60) * i / 160))))], C.blue);
          final u = sweep(s.t, 4), p = s['S'] * sq(sin(k.clamp(0, 60) * u));
          s.ball(Offset(40 + 320 * u, 124), 7, Color.lerp(C.blue, C.orange, p)!);
          s.text('νₑ', const Offset(16, 40), c: C.blue);
          s.text(qv(s, 'P'), const Offset(12, 8), c: C.yellow);
          s.text(qv(s, 'S'), const Offset(388, 8), align: 1, c: C.dim);
        },
      ),
    ],
  ),
];
