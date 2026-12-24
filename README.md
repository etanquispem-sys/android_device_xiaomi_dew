HOLAAAA, Eemmhh puesss.. aca les dejo todo el quilombo que hice para crear un Recovery Custom en el Redmi 15C (dew) y que honestamente.. necesito ayuda 💔
# android_device_xiaomi_dew

Device tree para el **Xiaomi Redmi 15C 4G (`dew`)**.
Actualmente contiene la base para un **recovery custom (OrangeFox / TWRP)**. Se busca que sirva de punto de partida para construir también **ROMs custom** (por ejemplo, basadas en LineageOS) <3 .

> **Estado: prototipo experimental; no es una recovery estable.** La imagen activa de pruebas es `vendor_boot_twrp_v8_no_logical.img`, instalada en `vendor_boot_b` y verificada localmente por SHA-256 el 2026-12-24. TWRP arranca, pero el montaje/descifrado de `/data` sigue sin funcionar. La imagen v8 fue repackeada y no se produjo mediante una compilación nativa reproducible de este árbol. **Distinción importante:** la v8 instalada no contiene las entradas lógicas; el `recovery.fstab` actual de la rama crypto sí las declara activas (`logical;slotselect`), pero todavía no se han compilado ni probado desde este árbol. La configuración de crypto, HAL de vibración, MTP y montaje lógico sigue pendiente de compilación y pruebas. No usar para wipes, formateos, flasheos ni restauraciones hasta validar cada ruta. Ver [RECOVERY_STATUS.md](RECOVERY_STATUS.md) y [TREE_AUDIT.md](TREE_AUDIT.md).

## Especificaciones del dispositivo

> Completar / verificar con los dumps del firmware stock.

| Campo | Valor |
|---|---|
| Dispositivo | Xiaomi Redmi 15C 4G |
| Codename | `dew` |
| SoC | MediaTek, plataforma `mt6768` (placa `dew`; verificar contra los dumps oficiales antes de generalizar) |
| Particiones | A/B con Virtual A/B (compresión). `super` de 9663676416 B, sin slot. No tiene partición `recovery`: el recovery va dentro de `vendor_boot` (header v4, 64 MiB) |
| Arquitectura | arm64-v8a, userspace `zygote64_32` (64 + 32 bits) |
| Android de fábrica | Android 17 (API 37), build OS4.0.8.0.XBNMIXM observado el 2026-12-23 |

## Qué contiene el repositorio

- `BoardConfig.mk`, `device.mk`, `AndroidProducts.mk`, `twrp_dew.mk`, `fox_dew.mk`: configuración de placa y productos; aún no validada por una compilación limpia.
- `recovery.fstab` y `recovery/root/init.recovery.mt6768.rc`: montajes e init del recovery. Las ocho entradas de particiones lógicas están activas en el código fuente (`logical;slotselect`). Su montaje manual de solo lectura está documentado; el montaje automático mediante el parser de TWRP aún requiere una compilación nativa.
- `recovery/root/lib/modules/dew/`: módulos de touch Novatek copiados del firmware observado; su carga y compatibilidad deben probarse en recovery.
- [`RECOVERY_STATUS.md`](RECOVERY_STATUS.md): estado funcional y bloqueos.
- [`TREE_AUDIT.md`](TREE_AUDIT.md): inconsistencias detectadas en la revisión estática.
- `prebuilt/dtb`: DTB extraído del `vendor_boot.img` stock (obligatorio para `vendor_boot` v4).

## Qué falta (para ROM)

Ver la lista de pendientes más abajo. Resumen: `lineage_dew.mk` (o equivalente; `device.mk` y `AndroidProducts.mk` ya existen para el recovery), árbol de **vendor** con blobs propietarios, fuente del **kernel**, sepolicy, overlays y manifiestos de HAL.

## Cómo construir (recovery)

```bash
# 1. Sincronizar una base TWRP/OrangeFox versionada y compatible.
# 2. Clonar este repositorio en device/xiaomi/dew:
git clone https://github.com/etanquispem-sys/android_device_xiaomi_dew device/xiaomi/dew
# 3. Compilar desde el entorno de build elegido:
source build/envsetup.sh
lunch twrp_dew-eng
mka vendorbootimage
```

> Estos comandos describen el flujo previsto, no una compilación validada. El target exacto, las dependencias y la compatibilidad con Android 17/API 37 deben confirmarse con el manifest y la rama fijados. La documentación oficial de TWRP describe su línea Android 12.1+, pero eso por sí solo no certifica compatibilidad con vendor Android 17/API 37: https://twrp.me/faq/howtocompiletwrp.html

## Recursos necesarios

- **Firmware stock** (fastboot ROM oficial de Xiaomi): anotar aquí la versión exacta usada para los dumps.
- **Fuente del kernel**: revisar el repositorio MiCode de Xiaomi en GitHub y anotar el enlace/rama del dispositivo.
- Herramienta de dump de firmware para extraer `boot`, `vendor_boot`, `vendor`, `system`, etc.

## Pendientes

### Recovery
- [ ] Verificar que compila de forma limpia desde un manifest fijado
- [ ] Confirmar esquema A/B, Virtual A/B, particiones dinámicas y sintaxis de `recovery.fstab`
- [ ] Integrar y compilar policy SELinux de recovery para Microtrust/KeyMint/Beanpod
- [ ] Arrancar TEE/KeyMint/Gatekeeper en recovery y validar Binder/VINTF + linker namespace
- [ ] Crear dm-default-key, montar F2FS y desbloquear FBE v2 con credenciales
- [ ] Generar una imagen reproducible; todavía no existe una imagen nueva
- [ ] Probar arranque, touch, pantalla, ADB, MTP, sideload y reinicios
- [ ] Probar backups/restores y particiones críticas con una matriz de pruebas documentada
- [ ] Documentar errores conocidos y hashes de cada imagen candidata

### ROM ( Si me ayudas con esto. Estupendo! ;D) (Solo.. hablame wey)
- [ ] Generar tree base a partir del dump del firmware stock
- [ ] Crear `lineage_dew.mk` (`device.mk` y `AndroidProducts.mk` ya existen para el recovery)
- [ ] Conseguir/compilar el kernel (o definir uso de prebuilt)
- [ ] `extract-files.sh` + `proprietary-files.txt` y árbol de vendor
- [ ] HALs: audio, cámara, sensores, gráficos, RIL/telefonía, WiFi/BT
- [ ] sepolicy, overlays, manifiestos y matrices de compatibilidad

## Auditorías de cifrado de /data

- [PBRP miatoll como referencia de fstab/FBEv2](PBRP_MIATOLL_REFERENCE_AUDIT_20261224.md) (no se copió su HAL Qualcomm).
- [Integración de metadata encryption en dew](DEW_METADATA_ENCRYPTION_INTEGRATION_20261224.md).
- [Bloqueo de SELinux para Microtrust/KeyMint en recovery](DEW_RECOVERY_SELINUX_BLOCKER_20261224.md).
- [Mapa de evidencia SELinux de recovery](DEW_RECOVERY_SELINUX_EVIDENCE_MAP_20261224.md).

Estado actual: la entrada de recovery declara AES-256-XTS para metadata encryption, pero el RC de TEE/KeyMint permanece desactivado hasta integrar la policy SELinux. No hay una imagen compilada ni descifrado validado.

## Cómo contribuir

y.. para los que carecen de conocimiento razonal.. (No no, es broma) 💔🤞

1. Haz un fork del repositorio.
2. Si tienes un Redmi 15C 4G con el bootloader desbloqueado, prueba la compilación y reporta los resultados en un *issue* (incluye logs y la versión del firmware).
3. Envía *pull requests* con correcciones; indica qué se probó y qué no.

Si estás interesado en **tomar el mantenimiento** del proyecto, abre un *issue*: Serias mi nuevo conejillo de indias :D

## Créditos y licencia

- Autor original del tree: **etanquispem-sys**.
- Documentación y asistencia técnica: **Sohoris**
- Basado en las plantillas y la documentación de OrangeFox, TWRP y LineageOS.
- Licencia: **Apache License 2.0**
