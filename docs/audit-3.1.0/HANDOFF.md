# Продължаване на одита
Работи само в codex/physilab-3.1.0-audit, база 14f1d7c4071c95a6ac990e9e26cb9d38051c2c88. Не пипай приложение, тестове на проекта, ключове, release или CI. Не прави merge. Съхранявай само одитни файлове. Прочети AUDIT_PROGRESS.md, FINDINGS.md, SOURCES.md. Статусът е PARTIAL. Няма окончателна научна заверка.

## Възпроизвеждане от корена при промяна на входовете
Използвай Flutter 3.50.4, Python със SciPy, Pillow и Pint. В текущата машина кешът е в /workspace/.audit-home. Работи в съществуващата директория без нов git worktree. Не повтаряй пълните тестове при непроменени условия.

```bash
cd /workspace/PhysiLab
export HOME=/workspace/.audit-home PUB_CACHE=/workspace/.audit-home/.pub-cache PATH=/workspace/flutter/bin:$PATH CI=true
export PYTHONPATH=/tmp/physipint:/tmp/physigerb
D=docs/audit-3.1.0
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub -j 4 -r expanded
for name in runtime balance special; do flutter test --no-pub "$D/${name}_test.dart" || exit 1; done
python3 -B "$D/check.py"
python3 -B "$D/dimensions.py"
python3 -B "$D/controls.py" > "$D/CONTROLS.tsv"
cp /tmp/motion*.png "$D/frames/"
python3 -B "$D/geometry.py"
flutter test --no-pub -r expanded "$D/spice_test.dart"
# Последната команда възпроизвежда осем отклонения. Запази кода за изход.
python3 -B "$D/report.py"
```

index.py генерира базовата матрица и се импортира и от check.py и report.py. Изпълнявай report.py последен. Ръчни допълнения внасяй в източника на отчета. Временните директории не са гарантирани в нова машина. За ng.json използвай ngspice 44.2 в PATH, нова празна директория OUT при flutter test tool/spice/export.dart и python3 tool/spice/run.py с два аргумента — директорията и отделен изходен JSON. Не заменяй test/fixtures. За платката задай GERBER_OUT към празна директория и изпълни flutter test test/laboratory/boards_test.dart с филтър --plain-name 'износ за независима проверка'. Прочети .gbr с gerbonara.GerberFile.open и .drl с gerbonara.ExcellonFile.open.

## Неприключени проверки
- Първо възпроизведи F05 и F06 и на екрана. Довърши 140 размерностни сигнала, 15 некрайни случая, нетипичните корени и връзката с графиките, стъпките, историята и експорта за всяка търсена величина. Добави независими еталони извън началната точка и за изчисленията извън FormulaSpec.
- За всяка от 1077 позиции е необходима ръчна проверка на научните източници, превода и ограниченията. Довърши прочита на предишните отчети и ръчната сверка на всички 678 реда от предходния преглед. Проверявай и наследените записи. DUPBG, DUPEN и REPEATS са кандидати, без автоматично изтриване.
- Довърши физическите критерии за всеки от 1295 варианта, включително интегриране на ОДУ и визуален преглед. Провери 28 опита, истинност и памет на 122 логически схеми, смесените схеми, F11, F12 и 143 аналогови без външен резултат. Провери всеки от 129 типа PartLib, инструментите, компонентите и схемите спрямо паспорти и независими сигнали.
- BLOCKED за точните HC паспорти, IEC, реалните сензори, обновяване с оригинален APK и физически телефон. Нужни са достъпни официални документи, лицензиран IEC, APK и устройство. Отделно остават интеграционният тест, всички комбинации екран/език/тема, клавиатурата, реални файлове PDF/CSV и стари архиви, продължителни CPU/RAM и офлайн изпитания. Няма оценка на батерия или температура.
