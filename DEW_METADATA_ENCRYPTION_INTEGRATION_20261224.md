# Integración FBE v2 y metadata encryption para dew

Fecha: 2026-12-24  
Dispositivo: Redmi 15C 4G / dew / MT6768  
Firmware examinado: OS4.0.8.0.XBNMIXM / Android 17 / API 37  
Primera API de producto: 35

## Datos confirmados del firmware

La entrada stock de `vendor_fs/etc/fstab.mt6768` declara F2FS, `inlinecrypt`, FBE v2 y:

```
fileencryption=aes-256-xts:aes-256-cts:v2
keydirectory=/metadata/vold/metadata_encryption
```

La entrada stock examinada **no** contiene un token explícito `metadata_encryption=` ni `wrappedkey_v0`. El firmware activo monta /data sobre un dispositivo dm (`/dev/block/dm-62`), y la partición raw userdata falla al montarse directamente como F2FS en recovery. /metadata se puede montar en lectura y contiene el directorio de claves.

En AOSP, cuando no se especifica otro cifrado de metadatos, el cifrado soportado por defecto es AES-256-XTS. Por eso la configuración específica de recovery declara explícitamente:

```
metadata_encryption=aes-256-xts
```

Esto hace explícita la opción que TWRP necesita interpretar para el descifrado; no significa que el fstab stock original tuviera ese token. No se incorpora `wrappedkey_v0`.

## Cambio en recovery.fstab

La entrada /data ahora declara por separado:

- `fileencryption=aes-256-xts:aes-256-cts:v2`: cifrado de archivos.
- `metadata_encryption=aes-256-xts`: cifrado del bloque de metadata.
- `keydirectory=/metadata/vold/metadata_encryption`: ubicación del material de metadata gestionado por Android.
- `fsflags=inlinecrypt`: opción inlinecrypt confirmada en el fstab stock.

El cambio es una declaración de configuración; no crea el mapping dm-default-key por sí solo.

## Ruta de código verificada en TeamWin android-14.1

La inspección de `TeamWin/android_bootable_recovery`, ref `android-14.1`, encontró:

- `partition.cpp` reconoce `metadata_encryption=` y expone el valor como propiedades de metadata para FBE v2.
- `Android.mk`: con `TW_INCLUDE_CRYPTO := true`, habilita `USE_FSCRYPT`, `TW_INCLUDE_FBE` y `TW_INCLUDE_FBE_METADATA_DECRYPT`.
- La misma configuración añade Keystore2, `keystore2.rc`, `android.system.keystore2-service.xml`, `plat_keystore2_key_contexts`, fscrypt y dependencias de KeyMint/Gatekeeper.
- `partitionmanager.cpp` llama a `fscrypt_mount_metadata_encrypted(...)` antes de volver a montar /data y luego intenta `Decrypt_FBE_DE()`.

La secuencia necesaria es:

1. Montar /metadata y disponer del KeyMint/Keystore2 funcional.
2. Leer la clave de metadata mediante Keystore2, sin exportarla a logs ni archivos.
3. Crear el mapping dm-default-key.
4. Montar el dispositivo mapeado como F2FS.
5. Gestionar FBE v2 y las credenciales de usuario según el estado de bloqueo.

## Preservaci?n de la entrada /data del recovery

Hay un segundo comportamiento importante de TeamWin que puede anular recovery.fstab: durante Process_Fstab() el recovery monta /vendor, busca el fstab adicional del proveedor y, si lo encuentra, vuelve a analizar solo /data y /metadata. Las entradas previas de esas dos particiones se eliminan y se reemplazan por las del fstab vendor.

En dew esto es problem?tico: el fstab stock del firmware declara FBE v2 y keydirectory, pero no declara expl?citamente metadata_encryption=aes-256-xts. Por tanto, la segunda lectura podr?a descartar el token que necesita el parser TWRP para preparar el cifrado de metadatos, aunque recovery.fstab lo contenga correctamente.

Se fija en BoardConfig.mk:

    TW_SKIP_ADDITIONAL_FSTAB := true

TeamWin android-14.1/Android.mk convierte esa variable en -DTW_SKIP_ADDITIONAL_FSTAB; partitionmanager.cpp omite entonces la segunda lectura/reemplazo del fstab vendor. El montaje de /vendor y la fase Process_Keymaster_Version() permanecen en el flujo; se desactiva la sustituci?n de las entradas, no el acceso inicial a vendor. Esta opci?n es adecuada porque el device tree ya declara las particiones relevantes que necesita el recovery.

El auditor estructural ahora exige esa variable y exactamente una entrada para /data y /metadata. La comprobaci?n valida la configuraci?n fuente; todav?a debe confirmarse en una compilaci?n y un arranque real que el recovery.fstab final es el que procesa TWRP.

## API y formato

`PRODUCT_SHIPPING_API_LEVEL=35` se conserva porque coincide con `ro.product.first_api_level=35` del dispositivo. No debe reemplazarse por el API actual 37: fs_mgr usa el nivel de envío para seleccionar el formato de opciones de dm-default-key. `PLATFORM_VERSION=17` y `PLATFORM_SECURITY_PATCH=2026-11-01` reflejan el Android actualmente instalado y son entradas distintas.

## Dependencias propias de dew

El recovery necesita el runtime real de MediaTek:

- Microtrust `teei_daemon`.
- KeyMint AIDL v3 Beanpod.
- Gatekeeper AIDL Beanpod.
- Las bibliotecas y declaraciones VINTF de la OTA coincidente.
- Contextos SELinux, etiquetas de nodos, propiedades y permisos Binder propios del recovery.

La presencia de los binarios en la partición vendor de Android no demuestra que estén disponibles o autorizados dentro de recovery.

## Estado

- [x] Entrada de recovery declara metadata AES-256-XTS y excluye wrapped-key no observado.
- [x] Se verificó que el código TeamWin android-14.1 contiene la ruta metadata/FBE y que `TW_INCLUDE_CRYPTO` activa los macros de compilación correspondientes.
- [x] `PRODUCT_SHIPPING_API_LEVEL=35` y la configuración del Android instalado están documentados.
- [ ] Integración SELinux de recovery para Microtrust/Beanpod.
- [ ] Compilación TWRP 14.1 reproducible con este device tree y vendor local.
- [ ] Arranque real de servicios en recovery y registro Binder/VINTF.
- [ ] Verificación de creación de dm-default-key en recovery.
- [ ] Montaje F2FS y desbloqueo FBE con credenciales en runtime.

No se han leído claves, escrito RPMB, formateado /data, ni flasheado una imagen nueva.
