# Auditoría del device tree dew y resultados de hardware
Fecha: 2026-12-24

## Resultado de hardware
- Recovery TWRP 3.7.1_12-0 arranca desde vendor_boot_b y ADB recovery funciona.
- Slot activo _b.
- Montaje manual EROFS read-only: PASS en las ocho particiones lógicas: system, system_ext, vendor, product, mi_ext, vendor_dlkm, odm_dlkm y system_dlkm.
- Montaje manual F2FS read-only de metadata: PASS; existe /metadata/vold/metadata_encryption.
- Montaje de /vendor read-only: PASS; vendor contiene teei_daemon, KeyMint beanpod v3, Gatekeeper beanpod y vibrator MediaTek.
- /data: FAIL. Recovery intenta F2FS sobre /dev/block/mmcblk0p59 y falla Invalid argument. No hay dm-default-key userdata mapping.
- El log de TWRP no encuentra vendor manifest y reporta versión Keymaster vacía porque /vendor no está montado.
- MTP, touch, vibrator, backup/restore y descifrado FBE no están certificados.

## Corrección de hallazgo previo
Los servicios vendor no faltan en el firmware. Faltan en el ramdisk y no están iniciados porque la partición lógica vendor no se monta automáticamente en v8. El problema es integración/montaje/ABI, no ausencia absoluta de los binarios en el dispositivo.

## Fuente
- recovery.fstab: activar las ocho particiones lógicas con filesystem EROFS y flags logical;slotselect. La prueba manual read-only confirma los mapper y filesystem, pero la ruta automática TWRP sigue pendiente.
- /data: declarar fileencryption, keydirectory e inlinecrypt. Esto describe la configuración pero no implementa dm-default-key.
- tools/audit_device_tree.py: CI valida que todas las entradas lógicas y las opciones de /data estén presentes.

## Compatibilidad
El recovery activo declara SDK 32; el vendor es Android 17/API 37. La compatibilidad de base/framework y las interfaces HAL deben verificarse mediante build nativo.

## Límites
No hay build nativo de TWRP en esta máquina. La auditoría CI no compila recovery. No se han modificado particiones persistentes.


## Revisión de consistencia adicional — 2026-12-24
- Corregidas dos expresiones regulares en `tools/audit_device_tree.py`: las comprobaciones de `PLATFORM_VERSION` y `PLATFORM_SECURITY_PATCH` ahora capturan el valor makefile sin una barra invertida literal adicional. Antes, el auditor podía rechazar valores correctos aunque estuvieran presentes.
- README reconciliado: las ocho particiones lógicas sí están activas en el `recovery.fstab` de esta rama. El montaje manual read-only documentado no demuestra todavía que el parser de TWRP las monte automáticamente.
- El workflow de GitHub Actions se ha disparado para la actualización y está en cola; todavía no hay resultado final de CI para estos dos commits.
- No se ha ejecutado compilación nativa. El host conectado sigue siendo Windows 11 con 12 GiB de RAM y 85.1 GiB libres en F:, sin distribución WSL instalada ni herramientas `repo/make/ninja/clang` disponibles.
- No se ha generado ni flasheado una nueva imagen; no se han modificado particiones persistentes ni datos de usuario.

## Auditoría de dependencias ELF de crypto — 2026-12-24
- Se inspeccionó de forma estática el firmware OTA extraído OS4.0.8.0.XBNMIXM en el host Windows conectado.
- Puntos de entrada: `vendor_fs/bin/teei_daemon`, `vendor_fs/bin/hw/android.hardware.security.keymint@3.0-service.beanpod` y `vendor_fs/bin/hw/android.hardware.gatekeeper-service.beanpod`.
- Se recorrieron las etiquetas ELF64 `DT_NEEDED` de forma transitiva y se resolvieron contra las bibliotecas de `vendor_fs`, `system_partition_audit/system_fs` y `system_partition_audit/system_ext_fs`.
- Resultado: 36 objetos ELF64 en el cierre estático y 0 dependencias `DT_NEEDED` sin resolver dentro del firmware extraído.
- El cierre incluye, entre otros, los servicios TEE/KeyMint/Gatekeeper; las bibliotecas KeyMint AIDL v3, RKP, secure clock y shared secret; `libkeymint.so`, `libkeymaster_portable.so`, `libTEECommon.so`, `libteei_daemon_vfs.so`, `libbinder.so`, `libbinder_ndk.so`, `libapexsupport.so`, `libvndksupport.so`, `libbase.so`, `libcutils.so`, `libutils.so`, `libcrypto.so` y las bibliotecas del runtime Android.
- Este resultado demuestra que las dependencias ELF declaradas existen en el firmware fuente; **no** demuestra que el linker de recovery pueda cargarlas, que sus símbolos/ABI sean compatibles, que Binder registre los servicios, ni que VINTF/SELinux permitan su uso.
- Revisión del árbol local: `recovery/root/init.recovery.crypto.rc` contiene declaraciones para los tres servicios, pero `init.recovery.mt6768.rc` indica expresamente que el bloque crypto no se importa. No se encontró una integración completa de blobs/dependencias en el producto de recovery. No se cambió el init para evitar habilitar servicios cuyos binarios o dependencias no están disponibles en el ramdisk.
- Próxima etapa verificable: construir un producto de recovery nativo con una base TWRP fijada, montar `/vendor` lógico en recovery, definir correctamente el linker namespace y las dependencias de Android 17, importar el RC solo cuando el conjunto esté integrado y comprobar el registro Binder de KeyMint/Gatekeeper/TEE. Después se prueba la creación del mapping `dm-default-key`, F2FS y finalmente FBE.
- Ningún material de clave fue leído ni copiado. No se modificó el teléfono, no se generó ni flasheó una imagen y no se tocaron datos de usuario.
