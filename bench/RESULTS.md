# jsdraw benchmark

typst 0.15.1 (9dfd3a08), Windows 11, Intel64 Family 6 Model 186 Stepping 2, GenuineIntel, median of 3 fresh `typst compile` runs (PDF output).

## Costo fisso

| documento | tempo |
|---|---:|
| documento vuoto | 50 ms |
| import di CeTZ 0.5.3 | 76 ms |
| import di jsdraw (plugin + CeTZ) | 85 ms |
| motore JS: `run-js("1")` | 99 ms |
| motore JS + shim, figura vuota | 135 ms |
| 1 cerchio, backend cetz | 121 ms |
| 1 cerchio, backend svg | 152 ms |

## Tempo per numero di primitive

Colonna *motore JS*: solo esecuzione del codice e trasferimento dei comandi a Typst (`jsdraw-eval`), senza rendering.

| carico | primitive | motore JS | backend cetz | backend svg | cetz / svg |
|---|---:|---:|---:|---:|---:|
| linee | 10 | 0.14 s | 0.13 s | 0.15 s | 0.9× |
| linee | 1.000 | 0.20 s | 0.75 s | 0.25 s | 3.0× |
| linee | 10.000 | 0.76 s | 9.17 s | 1.05 s | 8.7× |
| misto | 10 | 0.14 s | 0.14 s | 0.16 s | 0.9× |
| misto | 1.000 | 0.35 s | 1.01 s | 0.42 s | 2.4× |
| misto | 10.000 | 2.18 s | 12.12 s | 2.69 s | 4.5× |
