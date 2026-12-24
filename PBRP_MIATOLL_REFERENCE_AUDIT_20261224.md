# Auditoría de referencia: PBRP miatoll 4.0

Fecha: 2026-12-24  
Artefacto inspeccionado: `PBRP-miatoll-4.0-20230403-0448-OFFICIAL.zip`  
Entrada: `TWRP/recovery.img`  
SHA-256 de `recovery.img`: `73c261cd1299bf24a50c25606db17f62f2de7add3086e016c254cc7623d9e8d6`

## Identificación

El paquete encontrado en Downloads es **PitchBlack Recovery Project (PBRP)** para miatoll, no OrangeFox. La imagen se inspeccionó estáticamente: cabecera Android boot, ramdisk gzip, CPIO y cadenas de los ejecutables. El ramdisk contiene 913 entradas. No se arrancó ni se flasheó.

## Hallazgos relevantes

La imagen incluye:

- `system/bin/recovery` con referencias a `fscrypt_mount_metadata_encrypted`, `metadata_encryption`, `Decrypt_DE` y `Decrypt_User`.
- `system/etc/recovery.fstab` con una entrada FBE v2 que declara `fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized`, `metadata_encryption=aes-256-xts` y `keydirectory=/metadata/vold/metadata_encryption`.
- `system/etc/recovery-fbev2-wrap0.fstab`, una variante separada que sí declara `wrappedkey_v0`.
- `system/bin/keystore2`, `system/etc/init/keystore2.rc`, `libfscrypt`, `fscryptpolicyget` y los componentes de TWRP para FBE.
- Un servicio Qualcomm Keymaster 4.0/QTI, `qseecomd` y su configuración de arranque. Esa cadena pertenece a la plataforma Qualcomm de miatoll.

## Qué se puede trasladar conceptualmente

1. Declarar el cifrado de archivos y el cifrado de metadatos por separado.
2. Incluir el código de descifrado FBE/metadata de TWRP, Keystore2 y fscrypt.
3. Crear el mapping de metadata antes de intentar montar F2FS; después gestionar el desbloqueo FBE.
4. Mantener separadas las configuraciones con y sin claves envueltas.

## Qué NO se debe copiar

- El servicio Qualcomm Keymaster 4.0, QSEE/QSEECom y sus bibliotecas.
- Los binarios, dominios SELinux, nodos de hardware o permisos de miatoll.
- La variante `wrappedkey_v0` a la configuración de dew: la entrada stock de dew que inspeccionamos no declara esa modalidad.
- La imagen completa ni su ramdisk como recovery de dew.

El Redmi 15C 4G es MediaTek MT6768 y utiliza Microtrust/Beanpod con KeyMint AIDL v3. PBRP sirve como referencia de flujo y formato de fstab, no como una implementación portable de HAL.

## Resultado

La referencia justificó añadir explícitamente `metadata_encryption=aes-256-xts` a la entrada de recovery de dew. No demuestra que el recovery de dew ya pueda descifrar /data ni que el arranque de KeyMint funcione.
