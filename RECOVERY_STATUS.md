# dew Recovery — estado del árbol de trabajo
Fecha: 2026-12-24
Repositorio: android_device_xiaomi_dew
Firmware observado: OS4.0.8.0.XBNMIXM / Android 17 (API 37)
Dispositivo: Redmi 15C 4G / dew / MT6768

## Estado real
- Prototipo experimental; no declarar estable.
- La imagen de prueba v8 está instalada en vendor_boot_b. SHA-256 verificado localmente: 2CC67EA28026DE2252F66F2DAA36461286F591ACF0C417B90FE0C49693A6D4B3.
- v8 es un repack y fue generada con las entradas de particiones lógicas deshabilitadas. No representa el estado actual del recovery.fstab local.
- /data no monta ni descifra en recovery. Android activo usa F2FS sobre dm-62; TWRP debe crear primero el mapeo de metadata encryption antes de montar F2FS y resolver después FBE v2.
- Firmware stock: F2FS + inlinecrypt + fileencryption=aes-256-xts:aes-256-cts:v2 + keydirectory=/metadata/vold/metadata_encryption. No se observó wrappedkey ni wrappedkey_v0 en la entrada stock examinada.

## Conciliación de configuración local
- README describe v8 y diferencia explícitamente la imagen instalada del árbol fuente.
- Los RC de crypto/vibración son experimentales y no se importan automáticamente desde init hasta integrar sus ejecutables, dependencias y contexto de ejecución.
- TW_INCLUDE_CRYPTO es una opción de compilación, no integración automática de HAL ni prueba de descifrado. Su comportamiento debe verificarse en la base TWRP exacta.
- recovery.fstab local declara ocho particiones lógicas; la sintaxis/resolución y el montaje real aún requieren validación con el framework y build elegidos.
- La fstab de /data conserva keydirectory e inlinecrypt, pero no crea por sí misma el mapping dm-default-key.

## Bloqueos
1. No integrar binarios KeyMint/Gatekeeper/TEE/vibrator de forma aislada. Requieren dependencias ELF, ABI, Binder, VINTF, init, permisos de nodos y SELinux coherentes.
2. Validar nombres y flags de particiones lógicas con la rama TWRP concreta; en particular vendor, vendor_dlkm y mi_ext.
3. Integrar la creación del mapping dm-default-key antes de montar F2FS y probar FBE v2 después.
4. Validar MTP/ConfigFS, touch y módulos Novatek en una compilación nativa.
5. Se necesita un host Linux de compilación y una base TWRP versionada. La imagen v8 no fue producida por un build reproducible de este árbol.
6. No se ha demostrado compatibilidad completa entre una rama TWRP disponible y el vendor Android 17 / API 37.

## Próxima secuencia
- Fijar manifest/branch TWRP y demostrar una compilación limpia sin parches dew.
- Validar macros BoardConfig, producto y vendor_boot v4.
- Validar particiones lógicas de forma escalonada, inicialmente solo lectura.
- Integrar vendor HAL completo con dependencias y contexto de ejecución.
- Crear y comprobar dm-default-key mapping; después validar FBE v2.
- Probar USB/ADB/sideload, MTP, touch, display, vibración, backups/restores y reinicios por separado.
- Generar una imagen solo desde un build reproducible, conservar v8 y comparar payloads.
- No flashear, borrar, formatear ni reparticionar sin autorización específica y plan de rollback.

## Seguridad y alcance
- No se ha hecho una compilación nativa ni se afirma que el recovery esté reparado.
- No se ha generado una imagen nueva ni escrito al dispositivo.
- No se han realizado flash, reboot, wipe, format, erase ni repartition.
- Este documento registra estado y bloqueos; no sustituye pruebas de hardware.
