# Архитектура

> В 2.0 преходният анализ разделя избора на контакт (transition) от приемането на непрекъснатото състояние (accept). След събитие има ново решение за същия момент. Зарядът и допълнителните неизвестни са описани в [дневника](PHYSILAB_2.md).

## 1. Основна идея

PhysiLab има едно изчислително ядро и няколко независими представяния на неговия резултат. Екранът никога не смята физика: показанията, формулите, движението на маркерите, цветът и яркостта на компонентите и графиките четат едно и също решение. Затова не могат да си противоречат.

```mermaid
flowchart LR
  P[Параметри] --> M[Модел / схема]
  M --> T[Топология]
  T --> S[Изчислително ядро]
  S --> R[(Единствено решение)]
  R --> A[Маркери на тока]
  R --> B[Поведение на компонентите]
  R --> F[Формули със стойности]
  R --> Q[Показания]
  R --> O[Осцилоскоп]
```

## 2. Модули

| Папка | Отговорност | Зависи от Flutter |
|---|---|---|
| `lib/core` | константи, единици, форматиране, формули (AST), числени методи, линейна алгебра | не* |
| `lib/circuit_solver` | решавател (MNA) и модели на компонентите | не |
| `lib/electronics` | описание на схема, топология, библиотека с компоненти, автоматично обяснение | не |
| `lib/digital` | събитиен модел на логически схеми, кодове | не |
| `lib/simulation_engine` | граф на тока, последователен и непрекъснат поток, часовник на демонстрацията | само `ChangeNotifier` |
| `lib/catalog` | 371 записа: параметри, величини, стъпки, рисунки, схеми, източници | `dart:ui` за рисунките |
| `lib/visualizations` | чертане на схеми, компоненти, формули, графики | да |
| `lib/laboratory` | виртуална лаборатория: модел, трасиране на проводници, работно поле | да |
| `lib/features`, `lib/shared`, `lib/app` | екрани, общи елементи, тема, състояние | да |
| `lib/storage` | локално хранилище ключ → JSON | `shared_preferences` |

\* `core` използва само `dart:math`/`dart:typed_data`.

```mermaid
flowchart TB
  app --> features
  features --> catalog & laboratory & visualizations & shared
  laboratory --> simulation_engine & visualizations
  catalog --> electronics & digital & visualizations
  visualizations --> simulation_engine & electronics
  simulation_engine --> electronics
  electronics --> circuit_solver
  circuit_solver --> core
  digital --> core
  app --> storage
```

## 3. Основни класове

```mermaid
classDiagram
  class Entry { id; cat; level; name; desc; cond; limits; src; demos }
  class Demo { <<sealed>> title }
  class SceneDemo { params; outs; steps(v); paint(pen); ode; compute(p) }
  class CircuitDemo { build(); mode; knobs; steps; probes }
  class LogicDemo { build(); script; steps }
  Entry "1" *-- "1..*" Demo
  Demo <|-- SceneDemo
  Demo <|-- CircuitDemo
  Demo <|-- LogicDemo
  class Registry { all; byId(id); search(q); stats() }
  Registry o-- Entry
  class DemoSession { <<sealed>> controller; steps; params; quantities() }
  DemoSession <|-- SceneSession
  DemoSession <|-- CircuitSession
  DemoSession <|-- LogicSession
  DemoSession *-- DemoController
  CircuitSession *-- CircuitRuntime
```

```mermaid
classDiagram
  class Schematic { parts; wires; toJson(); fromJson() }
  class Part { id; type; at; rot; p }
  class PartType { model; params; pins; paths; extras }
  class Topology { edges; nodeAt; junctions }
  class CircuitSim { dc(); ac(); transient(setup); state(k, snap) }
  class CircuitEngine { solveDc(); step(h); snapshot() }
  class DeviceModel { <<abstract>> stamp(); stampAc(); currents(); accept(); region() }
  class Snapshot { t; v; pins; states }
  class FlowGraph { edges; currents(pins) }
  class FlowTimeline { legs; pulses; arrivals }
  class ContinuousFlow { branches; markers(b, phase) }
  Schematic *-- Part
  Part --> PartType
  PartType --> DeviceModel
  CircuitSim --> Schematic
  CircuitSim *-- Topology
  CircuitSim --> CircuitEngine
  CircuitEngine --> DeviceModel
  CircuitEngine --> Snapshot
  FlowGraph --> CircuitSim
  FlowTimeline --> FlowGraph
  ContinuousFlow --> FlowGraph
```

| Клас | Файл | Предназначение |
|---|---|---|
| `K` | `core/constants.dart` | константите по CODATA 2022 |
| `FormulaParser`, `FormulaEvaluator` | `core/formula_ast.dart` | една формула се рисува, замества и пресмята от едно дърво |
| `CalcStep` | `core/step.dart` | стъпка от обяснението; `mismatch` сравнява формулата с числото |
| `Topology` | `electronics/topology.dart` | от геометрията към електрически възли |
| `CircuitEngine` | `circuit_solver/engine.dart` | решавател за постоянен ток и преходни процеси |
| `solveAc` | `circuit_solver/engine.dart` | решение с комплексни амплитуди |
| `DcExplainer` | `electronics/explain.dart` | автоматично опростява схемата и пише стъпките |
| `CircuitRuntime` | `simulation_engine/circuit_runtime.dart` | свързва решението с времето на демонстрацията |
| `DemoController` | `simulation_engine/demo_controller.dart` | общ часовник: пауза, стъпка, повторение, скорост |
| `LogicCircuit` | `digital/logic.dart` | събитиен симулатор на цифрови схеми |
| `LabModel` | `laboratory/lab_model.dart` | състояние на лабораторията, отмяна/връщане, проверка на схемата |
| `WireRouter` | `laboratory/router.dart` | ортогонално трасиране на проводник, без случайни връзки |
| `AppState` | `app/app_state.dart` | настройки, любими, запазени параметри и схеми |

## 4. От докосване до картина

```mermaid
sequenceDiagram
  participant U as Потребител
  participant W as Плъзгач
  participant S as CircuitSession
  participant R as CircuitRuntime
  participant E as CircuitEngine
  participant C as Чертеж
  U->>W: променя R1
  W->>S: set(R1)
  S->>R: recompute()
  R->>E: solveDc() / transient()
  E-->>R: Snapshot
  R-->>S: стъпки, времена, поток
  S-->>C: notifyListeners()
  C->>R: snapshotAt(t), phase(b, t)
```

## 5. Решавател на вериги

```mermaid
flowchart TD
  A[Схема] --> B[Точки на контакт → възли<br/>обединяване union-find]
  B --> C{Режим}
  C -->|постоянен| D[Нютон–Рафсън]
  D -->|не се сближава| H[Източници 0→100 %]
  D --> E{Променено състояние?<br/>реле, тиристор, ограничение}
  E -->|да| D
  E -->|не| Z[Snapshot]
  C -->|преходен| F[BDF2; неявен Ойлер<br/>след прекъсване]
  F -->|не се сближава| G[Стъпка ÷ 4, до 4 нива]
  F --> Z
  C -->|синусоидален| I[Комплексна линейна система]
  I --> Z
```

Топологично правило: краят на проводник или извод, който лежи върху друг проводник, е връзка. Два проводника са свързани и когато имат обща зададена точка. Обикновено пресичане **не е** връзка. Уравненията са в [MATHEMATICAL_MODELS.md](MATHEMATICAL_MODELS.md).

## 6. Анимация на тока

### 6.1. Граф на тока

`FlowGraph` се строи от същата геометрия, от която се чертае схемата: всеки участък от проводник и всеки вътрешен път в компонент е ребро. Токът през ребрата се получава от решението. Затова маркерът не може да излезе от проводник, да прескочи между несвързани елементи или да премине при графично пресичане. Клон с ток под 10⁻⁵ от най-големия (и под 10 nA) се смята за клон без ток и няма маркер.

### 6.2. Последователна демонстрация (`FlowTimeline`)

Използва се за постоянен ток.

```mermaid
flowchart TD
  A[Ребрата с ток се ориентират по посоката му] --> B[Главният източник се разрязва:<br/>+ е начало, − е край]
  B --> C{Остана ли цикъл?}
  C -->|да| D[Разрязва се източник в цикъла] --> C
  C -->|не| E[Обхождане на възлите в топологичен ред]
  E --> F{Пристигнали ли са всички входящи?}
  F -->|не| G[Маркерът чака във възела]
  G --> F
  F -->|да| H[Импулс във възела;<br/>във всеки изходящ клон тръгва маркер<br/>с изчисления му ток]
  H --> E
```

- **Разделяне:** броят и стойностите на новите маркери са точно изходящите клонове и техните токове от решението. Нищо не се дели поравно по предположение.
- **Обединяване:** маркерът напуска възела чак когато са пристигнали всички входящи. Чакането е само графично и не променя изчислението.
- **Положение:** чиста функция на времето. Пауза, връщане и смяна на скоростта не могат да го разсинхронизират с формулите.
- **Цвят:** вътре в компонента цветът на ядрото, ореола, следата и надписа плавно преминава в цвета на компонента и се запазва до следващия (`colorProgress`).
- **Формули:** стъпката за даден компонент се появява, когато маркерът го достигне (`arrivals`).

### 6.3. Непрекъснат поток (`ContinuousFlow`)

Използва се за променлив ток, преходни процеси и лабораторията. Маркерите във всеки клон се преместват пропорционално на пренесения заряд ∫i·dt. Посоката и скоростта следват моментния ток: при променлив ток маркерите трептят, при зареждане на кондензатор забавят и спират. Между плочите на кондензатор няма маркер, а между намотките на трансформатор – път.

Маркерите са условно представяне на тока, а не движещи се електрони.

## 7. Обяснения

`DcExplainer` намира последователни и паралелни групи, замества ги с еквивалентни съпротивления, намира общия ток и се връща назад към клоновете. Когато схемата не може да се опрости (мост, няколко източника, нелинейни елементи), преминава към метода на възловите потенциали. Всяка стъпка е `CalcStep`: формула, стойности и резултат, които се сравняват автоматично в тестовете.

## 8. Производителност

- Решение се търси само при промяна на параметър, не на всеки кадър.
- Тежките подготовки (силови линии, решетки) се пазят с `memo`.
- Автоматичният графичен профил следи времето за кадър и намалява украсата, но никога стойностите или броя на разклоненията.
- Режимите „Намалено натоварване“ и „Пестене на батерия“ ограничават кадрите до 30 в секунда.

## 9. Как се разширява

### Нов физичен закон

Записът се добавя в списъка на съответната област, например в `lib/catalog/mechanics.dart`. Екраните, търсачката, тестовете и каталозите го намират сами.

```dart
Entry(
  'mech.weight',
  Cat.mechanics,
  Level.basic,
  const Tx('Сила на тежестта', 'Weight'),
  const Tx('Земята привлича всяко тяло със сила, пропорционална на масата му.', 'The Earth attracts every body with a force proportional to its mass.'),
  formula: r'G = m g',
  src: ['up1:5'],
  cond: const Tx('Близо до земната повърхност.', 'Near the Earth’s surface.'),
  demos: [
    SceneDemo(
      [p('m', 'маса', 'mass', 'kg', 2, .1, 50)],
      [o('G', 'сила на тежестта', 'weight', 'N', (v) => v['m'] * K.g)],
      (v) => [st('Сила на тежестта', 'Weight', r'G = m g')],
      (s) {
        s.ground(220);
        s.block(const Rect.fromLTWH(170, 150, 60, 60), C.teal, fq(s['m'], 'kg', 2));
        s.vec(const Offset(200, 180), 0, 60, C.red, label: 'G = ${fq(s['G'], 'N', 3)}');
      },
    ),
  ],
),
```

Тестът на категорията проверява сам, че формулата дава показаното число в целия обхват, че текстовете са на двата езика и че рисунката не съдържа NaN. За независима проверка се добавя и ред в `tool/reference/reference.py`.

### Нова готова схема

За последователно-паралелни мрежи геометрията се подрежда автоматично:

```dart
dc(
  'Два резистора паралелно',
  'Two resistors in parallel',
  () => loop(Par([r('R1', 100), r('R2', 200)]), p: const {'U': 12}),
  knobs: const ['U.U', 'R1.R', 'R2.R'],
),
```

Произволна схема се описва с координати:

```dart
Schematic()
  ..add('U', 'vdc', 2, 6, rot: 1, p: {'U': 5})
  ..add('R1', 'resistor', 8, 2, p: {'R': 1e3})
  ..wire('2,4 2,2 6,2')
  ..wire('10,2 14,2 14,10 2,10 2,8');
```

`acs(…)` създава схема за променлив ток, а `tran(…)` – преходен процес.

### Нов компонент

1. **Модел** – наследник на `DeviceModel` или `TwoTerminal`, който добавя приноса си в матрицата:

   ```dart
   /// Източник на ток, управляван с температура: I = k·T.
   class TempSourceModel extends TwoTerminal {
     const TempSourceModel();
     double _i(Dev d) => d['k'] * (d['T'] + 273.15);
     @override
     void stamp(Ctx c, Dev d) => c.current(d.n[0], d.n[1], _i(d) * c.sourceScale);
     @override
     double current(Ctx c, Dev d) => _i(d);
   }
   ```

2. **Описание** – `PartType` в `lib/electronics/parts.dart`: символ, изводи, параметри, вътрешен път на тока.
3. **Вид** – символ в `lib/visualizations/part_painter.dart` и външен вид в `looks.dart`.
4. **Запис** в каталога и тест в `test/solver/components_test.dart`.
