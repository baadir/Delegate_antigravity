# Prompt Templates

Replace bracketed placeholders before use. Keep prompts short enough for CLI invocation and narrow enough that the delegated agent can finish.

## English Explorer

```text
Task type: explorer
Workspace: [absolute path]
Scope: [files, directories, or subsystem]

Analyze how [specific behavior] works. Do not modify files.

Return:
1. Concise explanation.
2. Relevant files and symbols.
3. Risks, unknowns, or places that need local verification.
```

## English Reviewer

```text
Task type: reviewer
Workspace: [absolute path]
Scope: [patch, branch, files, or feature]

Review this area for bugs, regressions, missing tests, and unsafe assumptions. Do not modify files.

Return findings first, ordered by severity. For each finding include:
- severity;
- file and line when available;
- why it is a real issue;
- a minimal fix suggestion.
If there are no findings, say so and list residual test gaps.
```

## English Test Writer

```text
Task type: test-writer
Workspace: [absolute path]
Scope: [feature or files]

Design focused tests for [behavior]. Do not modify files.

Return:
1. Test cases with inputs and expected outcomes.
2. Existing test files that should receive the tests.
3. Any fixtures or mocks needed.
4. Edge cases not covered.
```

## English UI Verifier

```text
Task type: ui-verifier
Workspace: [absolute path]
Target: [URL or command to start app]
Flow: [specific user flow]

Verify the UI flow. Do not modify files.

Return:
1. Steps performed.
2. What passed.
3. What failed, with screenshots or observations if available.
4. Reproduction notes.
```

## English Implementation Worker

```text
Task type: implementation-worker
Workspace: [absolute path]
Allowed write set: [exact files or directories]
Goal: [specific implementation goal]

You may edit only the allowed write set. Do not revert or overwrite unrelated changes. Do not perform destructive git operations.

Return:
1. Files changed.
2. Summary of behavior changed.
3. Tests or checks run.
4. Remaining risks.
```

## Turkish Explorer

```text
Gorev tipi: explorer
Calisma alani: [mutlak yol]
Kapsam: [dosyalar, klasorler veya alt sistem]

[Belirli davranisin] nasil calistigini analiz et. Dosyalari degistirme.

Sunlari dondur:
1. Kisa aciklama.
2. Ilgili dosyalar ve semboller.
3. Riskler, bilinmeyenler veya yerelde dogrulanmasi gereken noktalar.
```

## Turkish Reviewer

```text
Gorev tipi: reviewer
Calisma alani: [mutlak yol]
Kapsam: [patch, branch, dosyalar veya ozellik]

Bu alani bug, regresyon, eksik test ve guvensiz varsayimlar acisindan incele. Dosyalari degistirme.

Bulgulari once ve onem sirasina gore dondur. Her bulgu icin:
- onem seviyesi;
- varsa dosya ve satir;
- neden gercek bir sorun oldugu;
- minimal cozum onerisi.
Bulgu yoksa bunu acikca soyle ve kalan test bosluklarini listele.
```

## Turkish Test Writer

```text
Gorev tipi: test-writer
Calisma alani: [mutlak yol]
Kapsam: [ozellik veya dosyalar]

[Davranis] icin odakli testler tasarla. Dosyalari degistirme.

Sunlari dondur:
1. Girdi ve beklenen sonuclariyla test senaryolari.
2. Testlerin eklenmesi gereken mevcut test dosyalari.
3. Gerekli fixture veya mocklar.
4. Kapsanmayan edge case'ler.
```

## Turkish UI Verifier

```text
Gorev tipi: ui-verifier
Calisma alani: [mutlak yol]
Hedef: [URL veya uygulamayi baslatma komutu]
Akis: [belirli kullanici akisi]

UI akisini dogrula. Dosyalari degistirme.

Sunlari dondur:
1. Uygulanan adimlar.
2. Basarili kontroller.
3. Basarisiz kontroller, varsa ekran goruntusu veya gozlem.
4. Yeniden uretme notlari.
```

## Turkish Implementation Worker

```text
Gorev tipi: implementation-worker
Calisma alani: [mutlak yol]
Izinli yazma alani: [tam dosya veya klasor listesi]
Hedef: [net uygulama hedefi]

Yalnizca izinli yazma alanini degistirebilirsin. Ilgisiz degisiklikleri geri alma veya uzerine yazma. Destructive git komutlari calistirma.

Sunlari dondur:
1. Degisen dosyalar.
2. Degisen davranisin ozeti.
3. Calistirilan testler veya kontroller.
4. Kalan riskler.
```
