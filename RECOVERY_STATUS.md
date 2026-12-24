# dew Recovery — estado técnico y pruebas
Fecha: 2026-12-24
Repositorio: etanquispem-sys/android_device_xiaomi_dew
Dispositivo probado: Redmi 15C 4G / dew / 25078RA3EL
Firmware: OS4.0.8.0.XBNMIXM / Android 17 / API 37
Recovery probado: TWRP 3.7.1_12-0, SDK 32, slot _b
Imagen activa: vendor_boot_b, SHA-256 local verificado: 2CC67EA28026DE2252F66F2DAA36461286F591ACF0C417B90FE0C49693A6D4B3

## Resultado de pruebas en dispositivo
1. ADB en recovery: PASS. El dispositivo enumeró como `recovery`.
2. Slot activo: PASS, `_b`.
3. Particiones dinámicas: PASS en prueba manual de solo lectura. Los ocho dispositivos mapper `system_b`, `system_ext_b`, `vendor_b`, `product_b`, `mi_ext_b`, `vendor_dlkm_b`, `odm_dlkm_b` y `system_dlkm_b` se montaron con EROFS en directorios temporales `/tmp/lp_*`.
4. Vendor: PASS en montaje manual EROFS de solo lectura. Se encontraron los ejecutables stock `teei_daemon`, KeyMint beanpod v3, Gatekeeper beanpod y vibrator MediaTek en la partición vendor.
5. Metadata: PASS en montaje manual F2FS de solo lectura; existe `/metadata/vold/metadata_encryption`.
6. /data: FAIL. TWRP intentó montar directamente `/dev/block/mmcblk0p59` como F2FS y devolvió `Invalid argument`. No existe mapping `/dev/block/mapper/userdata*` en recovery.
7. Keymaster en el arranque de TWRP: no inicializado. El log informa versión vacía y ausencia del manifest vendor porque /vendor no estaba montado.
8. MTP, touch, backups/restores y vibrator: todavía no certificados.

## Corrección técnica importante
Los binarios KeyMint/Gatekeeper/TEE/vibrator NO faltan en el firmware vendor. Están presentes en la partición lógica vendor, pero el ramdisk de v8 no tiene entradas lógicas activas y /vendor no se monta automáticamente. La auditoría previa que los calificaba como ausentes del dispositivo era demasiado amplia: lo correcto es decir que no están integrados en el ramdisk de recovery y que su cadena de dependencias/arranque no está validada.

## Cambios fuente propuestos en esta rama
- `recovery.fstab` ahora declara las ocho particiones lógicas como EROFS con `logical;slotselect`.
- `/data` declara `fileencryption`, `keydirectory=/metadata/vold/metadata_encryption` e `inlinecrypt`.
- El auditor de CI valida estas invariantes del fstab y falla si falta una.
- La prueba manual read-only confirma los nombres de mapper y el tipo de filesystem. No demuestra que el parser de TWRP monte automáticamente las particiones; eso requiere build nativo.

## Cifrado y /data
El firmware usa metadata encryption más FBE v2. La ruta correcta necesita crear el mapping dm-default-key antes del mount F2FS; después debe autenticar y resolver FBE. La presencia del directorio de claves y los HAL en vendor no crea ese mapping automáticamente. No se ha logrado descifrar /data.

## Compatibilidad
El recovery activo informa SDK 32 (Android 12 base), mientras el vendor del dispositivo es Android 17/API 37. Esta diferencia debe resolverse fijando una base TWRP compatible y verificando interfaces/ABI; no se puede declarar compatibilidad por el simple hecho de que el recovery arranque.

## Bloqueo de compilación
El PC disponible es Windows 11, 12 GB RAM, alrededor de 85 GiB libres en F:, sin distro WSL instalada/usable ni repo/make/ninja/clang/fastboot en PATH. No se ha podido realizar una compilación nativa reproducible. El workflow GitHub Actions es de auditoría estructural, no un builder AOSP/TWRP.

## Próximas integraciones
1. Fijar base TWRP compatible con Android 17/API 37 y reproducir build limpio.
2. Integrar el fstab actualizado y validar el montaje automático de logical partitions.
3. Montar /vendor y /metadata en el orden correcto en recovery.
4. Integrar ejecutables KeyMint/Gatekeeper/TEE y vibrator desde vendor con dependencias ELF, linker namespaces, Binder, VINTF, nodos y SELinux verificados.
5. Implementar metadata dm-default-key mapping y después FBE v2.
6. Validar touch/USB/MTP/backups/restores/vibrator en runtime.
7. Generar imagen reproducible, comparar payload/hash y probar con rollback documentado.

## Correcci?n de precedencia del fstab ? 2026-12-24

- TeamWin partitionmanager.cpp vuelve a leer el fstab de vendor durante el procesamiento normal y reemplaza espec?ficamente las entradas /data y /metadata que ya hab?a le?do del fstab del recovery.
- El fstab stock de dew no declara metadata_encryption=, as? que esa segunda lectura pod?a eliminar el ajuste metadata_encryption=aes-256-xts a?adido para recovery.
- BoardConfig.mk ahora define TW_SKIP_ADDITIONAL_FSTAB := true, una opci?n soportada por TeamWin/android_bootable_recovery android-14.1/Android.mk. Esto conserva las entradas personalizadas del device tree y evita el reemplazo por el fstab stock. La fase de montaje inicial de /vendor y lectura de propiedades de Keymaster sigue estando en el flujo TeamWin.
- tools/audit_device_tree.py comprueba que la opci?n est? activada y que existan exactamente una entrada /data y /metadata.
- Resultado esperado: preservar metadata_encryption=aes-256-xts cuando TeamWin procese su fstab. No equivale a crear dm-default-key, iniciar KeyMint o descifrar FBE.
- Estado de validaci?n: pendiente de build/arranque runtime. No se modifica el dispositivo ni se activa la cadena TEE/KeyMint.

## Acciones de dispositivo
Solo se realizaron reinicio a recovery y pruebas de lectura/montaje read-only en directorios temporales de ramdisk. No se flasheó, borró, formateó, reparticionó ni modificó ninguna partición persistente.


## Source integration update — 2026-12-24
- The existing v8 recovery binary lacks the metadata-encryption routine and Keystore2 runtime files; it cannot create `dm-default-key` by fstab edits alone. Detailed binary inspection: `TWRP_V8_CRYPTO_BINARY_AUDIT_20261224.md`.
- The PR branch keeps `init.recovery.crypto.rc` unimported from `init.recovery.mt6768.rc`. Its service order is only an experimental draft: TEE on `on fs`, KeyMint/Gatekeeper after `vendor.soter.teei.init=INIT_OK`. The services remain disabled pending recovery SELinux policy/context integration and runtime validation.
- `twrp_dew.mk` conditionally inherits a local stock-OTA vendor package. The local extractor stages 56 required files and verifies all SHA-256 entries; proprietary blobs are excluded from the public repository.
- Static ELF64 AArch64 dependency closure: 36 objects, 0 unresolved `DT_NEEDED`; this does not prove runtime symbol, linker namespace, Binder, VINTF, SELinux or KeyMint compatibility.
- No native build, recovery boot with the new source, metadata mapping, FBE unlock or `/data` mount has been performed. No image was flashed.


## Actualización de integración — 2026-12-24 (rama crypto/dew-pbrp-metadata-20261224)

- La referencia local de miatoll es PBRP 4.0, no OrangeFox. Su ramdisk confirma el uso conjunto de `metadata_encryption=aes-256-xts`, `keydirectory`, fscrypt y Keystore2. Auditoría: `PBRP_MIATOLL_REFERENCE_AUDIT_20261224.md`.
- `recovery.fstab` ahora declara explícitamente `metadata_encryption=aes-256-xts` para /data. Se mantiene sin `wrappedkey_v0`, que no aparece en la entrada stock de dew examinada.
- El código TeamWin android-14.1 reconoce el flag metadata_encryption y, con `TW_INCLUDE_CRYPTO := true`, compila la ruta FBE metadata decrypt, fscrypt y Keystore2. Esto no demuestra build ni runtime en dew.
- Se detectó un bloqueo adicional: la propiedad `vendor.soter.teei.init`, los ejecutables Beanpod y los nodos Microtrust dependen de contextos SELinux específicos. Estos contextos todavía no forman una policy de recovery validada.
- Por seguridad, `init.recovery.crypto.rc` permanece en el árbol como experimento y se retiró su import desde `init.recovery.mt6768.rc`. No se activan TEE/KeyMint/Gatekeeper hasta integrar y compilar policy/contextos de recovery.
- Auditor estructural actualizado: ahora exige la declaración AES-XTS de metadata, rechaza wrapped-key no evidenciado y falla si el RC experimental vuelve a importarse prematuramente.
- Nuevos informes: `DEW_METADATA_ENCRYPTION_INTEGRATION_20261224.md` y `DEW_RECOVERY_SELINUX_BLOCKER_20261224.md`.
- No se ha compilado una imagen nueva, no se ha arrancado una recovery con estos cambios y no se ha probado la creación de dm-default-key ni el desbloqueo FBE. No se ha flasheado ni escrito ninguna partición persistente.


## Auditoría SELinux ampliada — 2026-12-24

- Se verificó que la OTA usa `plat_sepolicy_vers.txt=202404`.
- `vendor_property_contexts` etiqueta `vendor.soter.teei.` como `vendor_mtk_soter_teei_prop`; el CIL concede acceso a dominios concretos, no al dominio recovery por defecto.
- `vendor_file_contexts` diferencia `tee_exec`, `hal_keymint_default_exec`, `hal_gatekeeper_default_exec` y tipos dedicados para TEE client/config/VFS/RPMB/ut_keymaster.
- El CIL stock contiene `tee_202404`, `hal_keymint_default` y `hal_gatekeeper_default`, con permisos distintos para nodos TEE y propiedad Soter. Las transiciones stock parten del init vendor versionado; no se pueden asumir en recovery.
- TeamWin android-14.1 empaqueta contextos/servicios de plataforma y vendor hwservice, y añade Keystore2 bajo `TW_INCLUDE_CRYPTO`; esto no integra por sí mismo la policy vendor específica de dew.
- Se añadió `DEW_RECOVERY_SELINUX_EVIDENCE_MAP_20261224.md` con el mapa de evidencias y la secuencia de integración.
- No se escribieron reglas `.te`, no se importó `vendor_sepolicy.cil`, no se activó el RC y no se usó SELinux permissive. Se mantiene el bloqueo hasta fijar el manifest/base SELinux exacta de recovery y validar `neverallow`.
- El único workflow presente en esta rama es `.github/workflows/tree-audit.yml`; no existe un workflow TWRP build configurado en el árbol actual.
