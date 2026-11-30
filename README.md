# monni_front
App móvil de finanzas personales enfocada en privacidad (local-first). Permite gestionar presupuestos mensuales, ingresos y gastos fijos o variables sin conexión a internet. Construida con Flutter, Riverpod y Drift en un monorepo.

## Desarrollo

Después de clonar, y cada vez que cambie un ARB, genera el código:

```bash
dart run melos run gen
```

Crea las localizaciones (`shared/l10n/lib/src/generated/`), que no se suben al repositorio. Sin este paso, `analyze`, `test` y el IDE marcan errores.

Antes de abrir un PR:

```bash
dart run melos run format
dart run melos run analyze
dart run melos run test
```
