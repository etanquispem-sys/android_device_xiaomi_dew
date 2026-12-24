# Auditoría estática del device tree dew
Fecha: 2026-12-24
Base: main @ 6c707c2703de61678e74c6410d57890a5d0b629e

Esta auditoría describe solo el contenido fuente visible en GitHub. No equivale a una compilación ni a pruebas de hardware.

## Inventario
- BoardConfig.mk
- device.mk
- AndroidProducts.mk
- twrp_dew.mk / fox_dew.mk
- recovery.fstab
- recovery/root/init.recovery.mt6768.rc
- tres módulos touch en recovery/root/lib/modules/dew/
- prebuilt/dtb

No hay .github/workflows ni árbol vendor en el repositorio actual.

## Discrepancias corregidas en documentación
- Las particiones lógicas no están declaradas como entradas activas: las ocho líneas se encuentran comentadas en recovery.fstab.
- La fstab de /data declara fileencryption, pero no contiene keydirectory de metadata encryption ni implementa el mapping dm-default-key.
- El README mencionaba un workflow de build de 2024, pero el repositorio no contiene ese workflow ni evidencia de una ejecución.
- No existe integración vendor completa para KeyMint, Gatekeeper, TEE y vibrator.
- El nivel PLATFORM_SECURITY_PATCH 2127-12-31 es artificial/futuro; se deja señalado para que se sustituya por el dato real o se elimine si no aplica. No se cambia sin build.
- PLATFORM_VERSION 99.87.36 también requiere confirmación con la rama TWRP elegida.
- La presencia de módulos .ko no valida que puedan cargarse en el kernel usado por recovery.

## Decisiones de esta rama
Solo se corrige documentación y se registra auditoría. No se alteran archivos de configuración o blobs porque todavía no hay un build reproducible que permita atribuir resultados a cambios concretos.

## Referencias oficiales consultadas
- TWRP build FAQ: https://twrp.me/faq/howtocompiletwrp.html
- TWRP maintainer functional test checklist: https://test.twrp.me/faq/OfficialMaintainer.html

## Criterio de aceptación de próximos parches
Cada cambio funcional debe:
1. Identificar el error observable y el archivo afectado.
2. Conservar copia/hash del original.
3. Aplicar un cambio mínimo y explicable.
4. Compilar en una base fijada.
5. Adjuntar log de build y comparar artefactos.
6. Validar en recovery sin operaciones destructivas hasta completar pruebas.


## Automatización añadida en esta rama
- `.github/workflows/tree-audit.yml` ejecuta la auditoría estructural en pushes a main, pull requests hacia main y ejecución manual.
- `tools/audit_device_tree.py` comprueba archivos esenciales, entradas lógicas, opciones de /data, valores sospechosos de BoardConfig, imports init y presencia de módulos touch.
- Los hallazgos conocidos se notifican como WARNING; solo faltantes de archivos esenciales fallan el job. Esto evita presentar condiciones todavía no resueltas como errores inesperados.
- Este workflow NO compila TWRP, NO valida dependencias ELF/ABI, NO prueba metadata encryption y NO sustituye pruebas en el dispositivo.
- La primera ejecución de GitHub Actions queda pendiente de que GitHub procese la actualización del PR.
